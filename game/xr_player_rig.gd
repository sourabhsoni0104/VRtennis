class_name XRPlayerRig
extends XROrigin3D

signal tracking_origin_changed









@export var racket_hand: StringName = &"right_hand"





@export var racket_grip_rotation_degrees := Vector3(-40.0, 0.0, 0.0)
@export var standing_eye_height: float = 1.65

const MOVE_SPEED: float = 5.0
const MOVE_DEAD_ZONE: float = 0.18
const HEIGHT_SETTLE_SECONDS: float = 1.0
const HEIGHT_STABILITY_METRES: float = 0.08

@onready var xr_camera: XRCamera3D = $XRCamera3D
@onready var left_hand: XRController3D = $LeftHand
@onready var right_hand: XRController3D = $RightHand
@onready var left_tracked_hand: XRNode3D = $LeftTrackedHand
@onready var right_tracked_hand: XRNode3D = $RightTrackedHand

var _xr_active: bool = false
var _racket_hand: XRNode3D
var _racket: Node3D = null
var _prefers_right: bool = true
var _tracking_logged: bool = false
var _switch_was_pressed: bool = false
var _serve_was_pressed: bool = false
var _serve_queued: bool = false
var _session_focused: bool = false
var _height_ready: bool = false
var _height_stable_seconds: float = 0.0
var _height_reference: float = 0.0
var court_end_sign: float = 1.0
var _diagnostic_seconds: float = 0.0
var _diagnostic_next: float = 0.0


func _ready() -> void:
	_prefers_right = racket_hand == &"right_hand"
	_racket_hand = right_hand if _prefers_right else left_hand

	var xr_interface: XRInterface = XRServer.find_interface("OpenXR")
	if xr_interface == null:
		visible = false
		xr_camera.current = false
		return

	
	
	if not xr_interface.is_initialized():
		if not xr_interface.initialize():
			visible = false
			xr_camera.current = false
			return

	_xr_active = true
	if xr_interface is OpenXRInterface:
		xr_interface.session_focussed.connect(_on_session_focused)
		xr_interface.session_visible.connect(_on_session_unfocused)
		xr_interface.session_stopping.connect(_on_session_unfocused)
		xr_interface.pose_recentered.connect(recalibrate_height)
	current = true
	xr_camera.current = true
	get_viewport().use_xr = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)

	
	if RenderingServer.get_rendering_device() != null:
		get_viewport().vrs_mode = Viewport.VRS_XR

	
	XRServer.tracker_added.connect(_on_tracker_event)
	XRServer.tracker_updated.connect(_on_tracker_event)
	_ensure_valid_pose(left_hand)
	_ensure_valid_pose(right_hand)

	print("OpenXR initialized: headset view is active")


func _on_tracker_event(tracker_name: StringName, _type: int) -> void:
	if left_hand != null and tracker_name == left_hand.tracker:
		_ensure_valid_pose(left_hand)
	elif right_hand != null and tracker_name == right_hand.tracker:
		_ensure_valid_pose(right_hand)


func _ensure_valid_pose(controller: XRController3D) -> void:
	if controller == null:
		return
	var tracker: XRPositionalTracker = XRServer.get_tracker(controller.tracker)
	if tracker == null:
		return
	if not tracker.has_pose(controller.pose):
		for candidate in [&"grip_pose", &"grip", &"aim_pose", &"aim", &"default"]:
			if tracker.has_pose(candidate):
				print("XR Player Rig: switched %s pose from %s to %s" % [controller.name, controller.pose, candidate])
				controller.pose = candidate
				break


func is_xr_active() -> bool:
	return _xr_active


func _process(_delta: float) -> void:
	if not _xr_active or _racket == null:
		return

	
	var switch_pressed: bool = (
		right_hand.is_button_pressed(&"switch_hand")
		or left_hand.is_button_pressed(&"switch_hand")
	)
	if switch_pressed and not _switch_was_pressed:
		_toggle_racket_hand()
	_switch_was_pressed = switch_pressed
	var serve_down: bool = (
		right_hand.is_button_pressed(&"serve")
		or left_hand.is_button_pressed(&"serve")
		or _hand_pinched(&"/user/hand_tracker/right")
	)
	if serve_down and not _serve_was_pressed:
		_serve_queued = true
	_serve_was_pressed = serve_down

	
	
	var is_tracking: bool = false
	
	
	var candidates: Array[XRNode3D] = [right_hand, right_tracked_hand, left_hand, left_tracked_hand]
	if not _prefers_right:
		candidates = [left_hand, left_tracked_hand, right_hand, right_tracked_hand]
	for candidate: XRNode3D in candidates:
		if candidate.get_has_tracking_data():
			_set_racket_hand(candidate)
			is_tracking = true
			break
	_racket.visible = is_tracking

	if is_tracking and not _tracking_logged:
		_tracking_logged = true
		tracking_origin_changed.emit()
		print("XR Player Rig: tracking acquired for %s at %s" % [_racket_hand.name, str(_racket_hand.position)])
	elif not is_tracking and _tracking_logged:
		_tracking_logged = false
		tracking_origin_changed.emit()
		print("XR Player Rig: tracking lost for %s" % _racket_hand.name)


func _physics_process(delta: float) -> void:
	if not _xr_active:
		return
	_update_height(delta)
	_diagnostic_seconds += delta
	if OS.is_debug_build() and _diagnostic_seconds >= _diagnostic_next and _diagnostic_seconds < 90.0:
		_diagnostic_next += 3.0
		_log_tracking()
	var stick: Vector2 = left_hand.get_vector2(&"move")
	if stick.length() < MOVE_DEAD_ZONE and _hand_pinched(&"/user/hand_tracker/left"):
		stick = Vector2(0.0, 1.0)
	if stick.length() < MOVE_DEAD_ZONE:
		return
	var forward: Vector3 = -xr_camera.global_transform.basis.z
	forward.y = 0.0
	var movement: Vector3 = movement_direction(stick, forward)
	position += movement * MOVE_SPEED * delta
	position.x = clampf(position.x, -CourtVisualConstants.APRON_HALF_WIDTH, CourtVisualConstants.APRON_HALF_WIDTH)
	if court_end_sign >= 0.0:
		position.z = clampf(position.z, 0.2, CourtVisualConstants.APRON_HALF_LENGTH)
	else:
		position.z = clampf(position.z, -CourtVisualConstants.APRON_HALF_LENGTH, -0.2)


func _on_session_focused() -> void:
	_session_focused = true
	recalibrate_height()


func _on_session_unfocused() -> void:
	_session_focused = false
	_height_stable_seconds = 0.0


func recalibrate_height() -> void:
	_height_ready = false
	_height_stable_seconds = 0.0


func _update_height(delta: float) -> void:
	if _height_ready:
		return
	var head: XRPositionalTracker = XRServer.get_tracker(&"head") as XRPositionalTracker
	var pose: XRPose = head.get_pose(&"default") if head != null else null
	
	
	var valid: bool = (
		_session_focused and pose != null and pose.has_tracking_data
		and pose.tracking_confidence == XRPose.XR_TRACKING_CONFIDENCE_HIGH
		and has_racket_tracking()
	)
	var height: float = pose.get_adjusted_transform().origin.y if valid else 0.0
	_sample_height(height, valid, delta)




func _sample_height(height: float, valid: bool, delta: float) -> void:
	if _height_ready:
		return
	if not valid or not is_finite(height):
		_height_stable_seconds = 0.0
		return
	if _height_stable_seconds == 0.0 or absf(height - _height_reference) > HEIGHT_STABILITY_METRES:
		_height_reference = height
		_height_stable_seconds = 0.0
	_height_stable_seconds += delta
	if _height_stable_seconds < HEIGHT_SETTLE_SECONDS:
		return
	position.y = standing_eye_height - height
	_height_ready = true
	tracking_origin_changed.emit()
	print("XR height calibrated: tracked=%.3f offset=%.3f eye=%.3f" % [height, position.y, height + position.y])


func _log_tracking() -> void:
	if _racket == null:
		return
	print("XR_DIAG focused=%s calibrated=%s eye_y=%.3f offset=%.3f hand=%s tracked=%s wrist_rotation=%s racket_rotation=%s" % [
		_session_focused, _height_ready, xr_camera.global_position.y, position.y,
		_racket_hand.name, _racket_hand.get_has_tracking_data(),
		_racket_hand.global_rotation_degrees, _racket.global_rotation_degrees
	])




static func movement_direction(stick: Vector2, view_forward: Vector3) -> Vector3:
	var forward: Vector3 = Vector3(view_forward.x, 0.0, view_forward.z).normalized()
	var right: Vector3 = forward.cross(Vector3.UP).normalized()
	return (right * stick.x + forward * stick.y).limit_length(1.0)




func attach_racket(racket: Node3D) -> void:
	_racket = racket
	_mount_racket()


func _mount_racket() -> void:
	if _racket == null or _racket_hand == null:
		return
	if _racket.get_parent() != null:
		_racket.get_parent().remove_child(_racket)
	_racket_hand.add_child(_racket)
	_racket.position = Vector3.ZERO
	_racket.rotation_degrees = (
		racket_grip_rotation_degrees
		if _racket_hand is XRController3D else Vector3.ZERO
	)


func _set_racket_hand(hand: XRNode3D) -> void:
	if _racket_hand == hand:
		return
	print("XR Player Rig: switching racket hand to %s" % hand.name)
	_racket_hand = hand
	_mount_racket()
	tracking_origin_changed.emit()


func _toggle_racket_hand() -> void:
	_prefers_right = not _prefers_right
	var controller: XRController3D = right_hand if _prefers_right else left_hand
	var tracked: XRNode3D = right_tracked_hand if _prefers_right else left_tracked_hand
	var next_hand: XRNode3D = controller if controller.get_has_tracking_data() else tracked
	_set_racket_hand(next_hand)


func _hand_pinched(tracker_name: StringName) -> bool:
	var hand: XRHandTracker = XRServer.get_tracker(tracker_name) as XRHandTracker
	if hand == null or not hand.has_tracking_data:
		return false
	var valid: int = XRHandTracker.HAND_JOINT_FLAG_POSITION_VALID
	if (
		(hand.get_hand_joint_flags(XRHandTracker.HAND_JOINT_THUMB_TIP) & valid) == 0
		or (hand.get_hand_joint_flags(XRHandTracker.HAND_JOINT_INDEX_FINGER_TIP) & valid) == 0
	):
		return false
	var thumb: Vector3 = hand.get_hand_joint_transform(XRHandTracker.HAND_JOINT_THUMB_TIP).origin
	var index: Vector3 = hand.get_hand_joint_transform(XRHandTracker.HAND_JOINT_INDEX_FINGER_TIP).origin
	return thumb.distance_to(index) < 0.035



func serve_pressed() -> bool:
	if not _xr_active:
		return false
	var pressed: bool = _serve_queued
	_serve_queued = false
	return pressed




func serve_placement() -> float:
	if not _xr_active or not right_hand.get_has_tracking_data():
		return 0.0
	var lateral: float = right_hand.get_vector2(&"move").x
	return lateral if absf(lateral) >= MOVE_DEAD_ZONE else 0.0


func clear_serve_press() -> void:
	_serve_queued = false


func racket_controller() -> XRNode3D:
	return _racket_hand


func has_racket_tracking() -> bool:
	return _racket_hand != null and _racket_hand.get_has_tracking_data()

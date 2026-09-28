class_name TestXRPlayerRig
extends GdUnitTestSuite

var _test_trackers: Array[XRPositionalTracker] = []


func after_test() -> void:
	for tracker in _test_trackers:
		XRServer.remove_tracker(tracker)
	_test_trackers.clear()


func _rig() -> XRPlayerRig:
	
	var main: Node3D = load("res://game/main.tscn").instantiate()
	var rig: XRPlayerRig = main.get_node("XRPlayerRig")
	main.remove_child(rig)
	main.free()
	add_child(auto_free(rig))
	rig.set_process(false)
	rig.set_physics_process(false)
	rig.attach_racket(Node3D.new())
	return rig


func _optical_hand(name: StringName) -> XRHandTracker:
	var tracker := XRHandTracker.new()
	tracker.name = name
	tracker.set_pose(&"default", Transform3D.IDENTITY, Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	XRServer.add_tracker(tracker)
	_test_trackers.append(tracker)
	return tracker


func test_thumbstick_forward_moves_toward_the_net() -> void:
	var movement: Vector3 = XRPlayerRig.movement_direction(
		Vector2(0.0, 1.0), Vector3.FORWARD
	)
	assert_vector(movement).is_equal(Vector3.FORWARD)


func test_thumbstick_right_moves_right() -> void:
	var movement: Vector3 = XRPlayerRig.movement_direction(
		Vector2(1.0, 0.0), Vector3.FORWARD
	)
	assert_vector(movement).is_equal(Vector3.RIGHT)


func test_optical_racket_follows_wrist_translation_and_rotation() -> void:
	var hand := _optical_hand(&"/user/hand_tracker/right")
	var rig := _rig()
	rig.set("_xr_active", true)
	rig._process(0.016)
	assert_object(rig.racket_controller()).is_same(rig.right_tracked_hand)
	var racket: Node3D = rig.get("_racket")
	var bent := Transform3D(Basis.from_euler(Vector3(0.7, -0.4, 0.9)), Vector3(0.3, 1.1, -0.4))
	hand.set_pose(&"default", bent, Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	rig._process(0.016)
	assert_vector(racket.global_position).is_equal_approx(rig.global_transform * bent.origin, Vector3.ONE * 0.0001)
	assert_bool(racket.global_basis.is_equal_approx(rig.global_basis * bent.basis)).is_true()
	
	_optical_hand(&"/user/hand_tracker/left")
	rig._toggle_racket_hand()
	rig._process(0.016)
	assert_object(rig.racket_controller()).is_same(rig.left_tracked_hand)


func test_controller_racket_inherits_wrist_rotation_with_grip_offset() -> void:
	var hand := XRControllerTracker.new()
	hand.name = &"right_hand"
	hand.set_pose(&"grip_pose", Transform3D.IDENTITY, Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	XRServer.add_tracker(hand)
	_test_trackers.append(hand)
	var rig := _rig()
	rig.set("_xr_active", true)
	var bent := Transform3D(Basis.from_euler(Vector3(-0.5, 0.6, -0.8)), Vector3(0.2, 1.2, -0.5))
	hand.set_pose(&"grip_pose", bent, Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	rig._process(0.016)
	var racket: Node3D = rig.get("_racket")
	var mount := Basis.from_euler(rig.racket_grip_rotation_degrees * PI / 180.0)
	assert_bool(racket.global_basis.is_equal_approx(rig.global_basis * bent.basis * mount)).is_true()


func test_height_ignores_untracked_startup_then_calibrates_measured_pose() -> void:
	var rig := _rig()
	for tick in range(600):
		rig._sample_height(0.0, false, 0.01)
	assert_float(rig.position.y).is_equal(0.0)
	for tick in range(110):
		rig._sample_height(0.77, true, 0.01)
	assert_float(rig.position.y + 0.77).is_equal_approx(1.65, 0.001)
	
	var offset: float = rig.position.y
	rig._sample_height(0.40, true, 2.0)
	assert_float(rig.position.y).is_equal(offset)


func test_recalibration_replaces_offset_instead_of_stacking_height() -> void:
	var rig := _rig()
	rig._sample_height(0.77, true, 1.1)
	rig.recalibrate_height()
	rig._sample_height(1.7, true, 1.1)
	assert_float(rig.position.y + 1.7).is_equal_approx(1.65, 0.001)


func test_moving_or_lost_head_pose_restarts_height_sampling() -> void:
	var rig := _rig()
	rig._sample_height(0.0, true, 0.6)
	rig._sample_height(0.77, true, 0.6)
	assert_float(rig.position.y).is_equal(0.0)
	rig._sample_height(0.77, false, 1.0)
	rig._sample_height(0.77, true, 0.6)
	assert_float(rig.position.y).is_equal(0.0)
	rig._sample_height(0.78, true, 0.6)
	assert_float(rig.position.y + 0.78).is_equal_approx(1.65, 0.001)

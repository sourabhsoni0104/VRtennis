class_name DesktopPlayer
extends Node3D

signal pause_requested
















const MOUSE_SENSITIVITY: float = 0.0042
const REACH_HALF_WIDTH: float = 1.05
const REACH_MINIMUM_HEIGHT: float = 0.10
const REACH_MAXIMUM_HEIGHT: float = 2.35
const REACH_FORWARD: float = 0.62
const RESTING_HEIGHT: float = 0.95
const HAND_FROM_BED := Vector3(0.0, -0.20, 0.38)




const MOVE_MAX_SPEED: float = 7.0
const JOG_MAX_SPEED: float = 5.2
const MOVE_ACCELERATION: float = 26.0
const MOVE_DAMPING: float = 12.0




const STAMINA_DRAIN_PER_SECOND: float = 0.25
const STAMINA_RECOVERY_PER_SECOND: float = 0.05
const SPRINT_RESUME_THRESHOLD: float = 0.35



const SPLIT_STEP_WINDOW: float = 0.25
const SPLIT_STEP_DURATION: float = 0.4
const SPLIT_STEP_ACCELERATION_BONUS: float = 1.15
const SPLIT_STEP_FLASH_SECONDS: float = 0.6


const FACE_TILT_AT_FULL_SPEED: float = 42.0
const FULL_SWING_SPEED: float = 9.0



const RECENTRE_RATE: float = 1.6
const SWING_WINDOW_SECONDS: float = 0.28
const SERVE_CHARGE_SECONDS: float = 0.95

@export var toward_net: Vector3 = Vector3.BACK

var _racket_holder: Node3D
var _avatar: BotAvatar
var _offset := Vector2(0.0, RESTING_HEIGHT)
var _previous_offset := Vector2(0.0, RESTING_HEIGHT)
var _velocity := Vector3.ZERO
var _mouse_motion := Vector2.ZERO
var _swing_window: float = 0.0
var serve_charge: float = -1.0
var _swing_type: SwingParams.ShotType = SwingParams.ShotType.TOPSPIN


var stamina: float = 1.0
var _sprint_exhausted: bool = false
var _sprinting: bool = false



var _clock: float = 0.0
var _last_contact_time: float = -INF
var _last_ready_time: float = -INF
var _split_step_timer: float = 0.0
var _split_step_flash: float = 0.0

var _hud: CanvasLayer
var _stamina_fill: ColorRect
var _split_step_label: Label





const KEY_BINDINGS := {
	"player_forward": [KEY_W, KEY_UP],
	"player_back": [KEY_S, KEY_DOWN],
	"player_left": [KEY_A, KEY_LEFT],
	"player_right": [KEY_D, KEY_RIGHT],
	"player_serve": [KEY_SPACE],
	"player_sprint": [KEY_SHIFT],
	"player_ready": [KEY_Q],
	"player_slice": [KEY_E],
	"player_lob": [KEY_F],
	"player_drop": [KEY_C],
}

const SHOT_KEYS := {
	&"player_slice": SwingParams.ShotType.SLICE,
	&"player_lob": SwingParams.ShotType.LOB,
	&"player_drop": SwingParams.ShotType.DROP,
}

const MOUSE_BINDINGS := {
	"player_ready": [MOUSE_BUTTON_RIGHT],
}


func _ready() -> void:
	_register_input_actions()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_build_hud()


func _register_input_actions() -> void:
	for action_name in KEY_BINDINGS:
		var action := StringName(action_name)
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for keycode in KEY_BINDINGS[action_name]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			InputMap.action_add_event(action, event)
		for button in MOUSE_BINDINGS.get(action_name, []):
			var mouse_event := InputEventMouseButton.new()
			mouse_event.button_index = button
			InputMap.action_add_event(action, mouse_event)


func set_racket_holder(holder: Node3D) -> void:
	_racket_holder = holder


func set_avatar(avatar: BotAvatar) -> void:
	_avatar = avatar


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"player_ready") and not event.is_echo():
		if not (event is InputEventMouseButton) or Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			press_ready()
	for action: StringName in SHOT_KEYS:
		if event.is_action_pressed(action) and not event.is_echo():
			start_swing(SHOT_KEYS[action])
	if event is InputEventMouseMotion:
		_mouse_motion += (event as InputEventMouseMotion).relative
	elif event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed:
			if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			elif mouse_event.button_index == MOUSE_BUTTON_LEFT:
				start_swing(SwingParams.ShotType.TOPSPIN)
	elif event is InputEventKey and (event as InputEventKey).keycode == KEY_ESCAPE and event.is_pressed():
		if not pause_requested.get_connections().is_empty():
			get_viewport().set_input_as_handled()
			pause_requested.emit()
			return
		Input.set_mouse_mode(
			Input.MOUSE_MODE_VISIBLE
			if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED
			else Input.MOUSE_MODE_CAPTURED
		)


func _physics_process(delta: float) -> void:
	_clock += delta
	_swing_window = maxf(0.0, _swing_window - delta)
	_split_step_timer = maxf(0.0, _split_step_timer - delta)
	_split_step_flash = maxf(0.0, _split_step_flash - delta)
	_move_player(delta)
	_move_racket(delta)


func _process(_delta: float) -> void:
	_update_hud()



func recover_stamina() -> void:
	stamina = 1.0
	_sprint_exhausted = false


func is_sprinting() -> bool:
	return _sprinting




func notify_opponent_contact() -> void:
	_last_contact_time = _clock
	if _clock - _last_ready_time <= SPLIT_STEP_WINDOW:
		_trigger_split_step()



func press_ready() -> void:
	_last_ready_time = _clock
	if _clock - _last_contact_time <= SPLIT_STEP_WINDOW:
		_trigger_split_step()


func split_step_active() -> bool:
	return _split_step_timer > 0.0


func _trigger_split_step() -> void:
	
	_last_contact_time = -INF
	_last_ready_time = -INF
	_split_step_timer = SPLIT_STEP_DURATION
	_split_step_flash = SPLIT_STEP_FLASH_SECONDS


## Hold the serve key to build pace, let go to serve. Returns -1 until the serve is struck.
func update_serve_charge(delta: float) -> float:
	if serve_charge < 0.0:
		if Input.is_action_just_pressed("player_serve"):
			serve_charge = 0.0
		return -1.0
	serve_charge = minf(1.0, serve_charge + delta / SERVE_CHARGE_SECONDS)
	if Input.is_action_pressed("player_serve") and serve_charge < 1.0:
		return -1.0
	var struck: float = serve_charge
	serve_charge = -1.0
	return struck


func start_swing(type: SwingParams.ShotType) -> void:
	_swing_type = type
	_swing_window = SWING_WINDOW_SECONDS


func swing_type() -> SwingParams.ShotType:
	return _swing_type


func wants_swing() -> bool:
	return _swing_window > 0.0


func consume_swing() -> void:
	_swing_window = 0.0


func shot_aim() -> Vector2:
	return Vector2(
		-_offset.x / REACH_HALF_WIDTH,
		clampf((_offset.y - RESTING_HEIGHT) / (REACH_MAXIMUM_HEIGHT - RESTING_HEIGHT), -1.0, 1.0)
	)


func _move_player(delta: float) -> void:
	var input := Input.get_vector(
		"player_left", "player_right", "player_back", "player_forward"
	)
	var facing: Vector3 = (toward_net * Vector3(1.0, 0.0, 1.0)).normalized()
	var right: Vector3 = facing.cross(Vector3.UP).normalized()
	var wish: Vector3 = (right * input.x + facing * input.y)
	if wish.length_squared() > 1.0:
		wish = wish.normalized()

	var moving: bool = wish.length_squared() > 0.0
	_update_stamina(moving and Input.is_action_pressed(&"player_sprint"), delta)
	var top_speed: float = MOVE_MAX_SPEED if _sprinting else JOG_MAX_SPEED
	var acceleration: float = MOVE_ACCELERATION
	if split_step_active():
		acceleration *= SPLIT_STEP_ACCELERATION_BONUS

	if moving:
		_velocity = _velocity.move_toward(wish * top_speed, acceleration * delta)
	else:
		_velocity = _velocity.move_toward(Vector3.ZERO, MOVE_DAMPING * delta)
	position += _velocity * delta
	position = _clamp_to_own_end(position)


func _update_stamina(wants_sprint: bool, delta: float) -> void:
	_sprinting = wants_sprint and not _sprint_exhausted and stamina > 0.0
	if _sprinting:
		stamina = maxf(0.0, stamina - STAMINA_DRAIN_PER_SECOND * delta)
		if stamina <= 0.0:
			_sprint_exhausted = true
	else:
		stamina = minf(1.0, stamina + STAMINA_RECOVERY_PER_SECOND * delta)
		if _sprint_exhausted and stamina >= SPRINT_RESUME_THRESHOLD:
			_sprint_exhausted = false




func _clamp_to_own_end(candidate: Vector3) -> Vector3:
	var limit: float = CourtConstants.BALL_RADIUS * 2.0
	var own_side: float = signf(-toward_net.z)
	if own_side == 0.0:
		own_side = 1.0
	var clamped := candidate
	clamped.x = clampf(candidate.x, -CourtVisualConstants.APRON_HALF_WIDTH, CourtVisualConstants.APRON_HALF_WIDTH)
	if own_side > 0.0:
		clamped.z = clampf(candidate.z, limit, CourtVisualConstants.APRON_HALF_LENGTH)
	else:
		clamped.z = clampf(candidate.z, -CourtVisualConstants.APRON_HALF_LENGTH, -limit)
	clamped.y = 0.0
	return clamped


func _move_racket(delta: float) -> void:
	if _racket_holder == null:
		return
	_previous_offset = _offset
	_offset.x = clampf(
		_offset.x + _mouse_motion.x * MOUSE_SENSITIVITY, -REACH_HALF_WIDTH, REACH_HALF_WIDTH
	)
	
	_offset.y = clampf(
		_offset.y - _mouse_motion.y * MOUSE_SENSITIVITY,
		REACH_MINIMUM_HEIGHT,
		REACH_MAXIMUM_HEIGHT
	)
	if _mouse_motion.length_squared() == 0.0:
		_offset = _offset.lerp(Vector2(0.0, RESTING_HEIGHT), RECENTRE_RATE * delta)
	_mouse_motion = Vector2.ZERO

	var facing: Vector3 = (toward_net * Vector3(1.0, 0.0, 1.0)).normalized()
	var right: Vector3 = facing.cross(Vector3.UP).normalized()
	_racket_holder.position = (
		right * _offset.x + Vector3.UP * _offset.y + facing * REACH_FORWARD
	)
	_racket_holder.basis = _face_basis(facing, right, delta)
	if _avatar != null and is_instance_valid(_avatar):
		_avatar.track_ball(_racket_holder.global_position, delta)
		_avatar.reach_to(_racket_holder.to_global(HAND_FROM_BED))






func _face_basis(facing: Vector3, right: Vector3, delta: float) -> Basis:
	var swing_speed: float = 0.0
	if delta > 0.0:
		swing_speed = (_offset.y - _previous_offset.y) / delta
	var tilt: float = -deg_to_rad(
		clampf(swing_speed / FULL_SWING_SPEED, -1.0, 1.0) * FACE_TILT_AT_FULL_SPEED
	)
	var lateral: float = 0.0
	if delta > 0.0:
		lateral = clampf((_offset.x - _previous_offset.x) / delta / FULL_SWING_SPEED, -1.0, 1.0)
	
	
	var aimed: Vector3 = facing.rotated(Vector3.UP, -lateral * deg_to_rad(FACE_TILT_AT_FULL_SPEED * 0.5))
	var basis := Basis(right, Vector3.UP, -aimed)
	return basis.rotated(right, tilt).orthonormalized()


const HUD_BAR_SIZE := Vector2(180.0, 12.0)
const HUD_MARGIN: float = 20.0
const STAMINA_COLOUR := Color(0.863, 0.929, 0.196)
const STAMINA_EXHAUSTED_COLOUR := Color(0.9, 0.3, 0.25)




func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.name = "DesktopHud"
	add_child(_hud)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(root)

	var caption := UiKit.text("Stamina", 21)
	_anchor_bottom_left(caption, Vector2(HUD_MARGIN, -HUD_MARGIN - HUD_BAR_SIZE.y - 28.0), Vector2(120.0, 26.0))
	root.add_child(caption)

	var back := ColorRect.new()
	back.color = Color(0.0, 0.0, 0.0, 0.55)
	_anchor_bottom_left(back, Vector2(HUD_MARGIN, -HUD_MARGIN - HUD_BAR_SIZE.y), HUD_BAR_SIZE)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(back)

	_stamina_fill = ColorRect.new()
	_stamina_fill.color = STAMINA_COLOUR
	_stamina_fill.position = Vector2(2.0, 2.0)
	_stamina_fill.size = HUD_BAR_SIZE - Vector2(4.0, 4.0)
	_stamina_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(_stamina_fill)

	_split_step_label = UiKit.text("Split step!", 30, UiKit.BALL, true)
	_split_step_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_split_step_label.add_theme_constant_override("outline_size", 4)
	_anchor_bottom_left(_split_step_label, Vector2(HUD_MARGIN, -HUD_MARGIN - HUD_BAR_SIZE.y - 68.0), Vector2(200.0, 36.0))
	_split_step_label.visible = false
	root.add_child(_split_step_label)


func _anchor_bottom_left(control: Control, top_left: Vector2, size: Vector2) -> void:
	control.anchor_left = 0.0
	control.anchor_right = 0.0
	control.anchor_top = 1.0
	control.anchor_bottom = 1.0
	control.offset_left = top_left.x
	control.offset_top = top_left.y
	control.offset_right = top_left.x + size.x
	control.offset_bottom = top_left.y + size.y


func _update_hud() -> void:
	if _stamina_fill == null:
		return
	_stamina_fill.size.x = (HUD_BAR_SIZE.x - 4.0) * stamina
	_stamina_fill.color = STAMINA_EXHAUSTED_COLOUR if _sprint_exhausted else STAMINA_COLOUR
	_split_step_label.visible = _split_step_flash > 0.0
	_split_step_label.modulate.a = clampf(_split_step_flash / (SPLIT_STEP_FLASH_SECONDS * 0.5), 0.0, 1.0)

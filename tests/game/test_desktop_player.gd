class_name TestDesktopPlayer
extends GdUnitTestSuite




const TICK := CourtConstants.FIXED_DT


func _player() -> DesktopPlayer:
	var player: DesktopPlayer = auto_free(DesktopPlayer.new())
	player.toward_net = Vector3.FORWARD
	player.position = Vector3(0.0, 0.0, 12.0)
	add_child(player)
	
	player.set_physics_process(false)
	return player


func _step(player: DesktopPlayer, seconds: float) -> void:
	for i in range(int(round(seconds / TICK))):
		player._physics_process(TICK)


func after_test() -> void:
	for action in [&"player_sprint", &"player_forward", &"player_left"]:
		if InputMap.has_action(action):
			Input.action_release(action)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func test_jog_is_slower_than_sprint_which_is_capped_at_seven() -> void:
	var player := _player()
	Input.action_press(&"player_left")
	_step(player, 1.5)
	var jog: float = (player.get("_velocity") as Vector3).length()
	assert_float(jog).is_equal_approx(DesktopPlayer.JOG_MAX_SPEED, 0.01)
	assert_float(player.stamina).is_equal(1.0)
	Input.action_press(&"player_sprint")
	_step(player, 1.0)
	var sprint: float = (player.get("_velocity") as Vector3).length()
	assert_float(sprint).is_equal_approx(DesktopPlayer.MOVE_MAX_SPEED, 0.01)
	assert_bool(player.is_sprinting()).is_true()


func test_sprint_drains_stamina_only_while_moving() -> void:
	var player := _player()
	Input.action_press(&"player_sprint")
	_step(player, 1.0)
	assert_float(player.stamina).is_equal(1.0)
	Input.action_press(&"player_left")
	_step(player, 1.0)
	assert_float(player.stamina).is_equal_approx(1.0 - DesktopPlayer.STAMINA_DRAIN_PER_SECOND, 0.01)


func test_empty_bar_locks_sprint_until_past_threshold() -> void:
	var player := _player()
	Input.action_press(&"player_left")
	Input.action_press(&"player_sprint")
	_step(player, 1.0 / DesktopPlayer.STAMINA_DRAIN_PER_SECOND + 0.1)
	assert_bool(player.get("_sprint_exhausted")).is_true()
	assert_float(player.stamina).is_less(0.01)
	_step(player, 0.5)
	assert_bool(player.is_sprinting()).is_false()
	assert_float((player.get("_velocity") as Vector3).length()).is_less_equal(DesktopPlayer.JOG_MAX_SPEED + 0.01)
	
	assert_float(player.stamina).is_greater(0.0)
	var to_threshold: float = DesktopPlayer.SPRINT_RESUME_THRESHOLD / DesktopPlayer.STAMINA_RECOVERY_PER_SECOND
	_step(player, to_threshold * 0.8)
	assert_bool(player.is_sprinting()).is_false()
	_step(player, to_threshold * 0.3)
	assert_bool(player.is_sprinting()).is_true()


func test_recover_stamina_refills_between_points() -> void:
	var player := _player()
	Input.action_press(&"player_left")
	Input.action_press(&"player_sprint")
	_step(player, 5.0)
	assert_float(player.stamina).is_less(DesktopPlayer.SPRINT_RESUME_THRESHOLD)
	player.recover_stamina()
	assert_float(player.stamina).is_equal(1.0)
	_step(player, TICK)
	assert_bool(player.is_sprinting()).is_true()


func test_ready_just_before_contact_triggers_split_step() -> void:
	var player := _player()
	player.press_ready()
	_step(player, 0.2)
	player.notify_opponent_contact()
	assert_bool(player.split_step_active()).is_true()
	_step(player, 0.35)
	assert_bool(player.split_step_active()).is_true()
	_step(player, 0.1)
	assert_bool(player.split_step_active()).is_false()


func test_ready_just_after_contact_triggers_split_step() -> void:
	var player := _player()
	player.notify_opponent_contact()
	_step(player, 0.2)
	player.press_ready()
	assert_bool(player.split_step_active()).is_true()


func test_ready_outside_window_does_nothing() -> void:
	var player := _player()
	player.press_ready()
	_step(player, 0.3)
	player.notify_opponent_contact()
	assert_bool(player.split_step_active()).is_false()
	_step(player, 0.3)
	player.press_ready()
	assert_bool(player.split_step_active()).is_false()


func test_one_tap_earns_one_split_step() -> void:
	var player := _player()
	player.press_ready()
	player.notify_opponent_contact()
	_step(player, 0.45)
	assert_bool(player.split_step_active()).is_false()
	player.notify_opponent_contact()
	assert_bool(player.split_step_active()).is_false()


func test_split_step_raises_acceleration_by_fifteen_percent() -> void:
	var plain := _player()
	var split := _player()
	split.press_ready()
	split.notify_opponent_contact()
	Input.action_press(&"player_left")
	_step(plain, 0.1)
	_step(split, 0.1)
	var ratio: float = (split.get("_velocity") as Vector3).length() / (plain.get("_velocity") as Vector3).length()
	assert_float(ratio).is_equal_approx(DesktopPlayer.SPLIT_STEP_ACCELERATION_BONUS, 0.01)


func test_q_and_right_mouse_are_bound_to_ready() -> void:
	_player()
	var q := InputEventKey.new()
	q.physical_keycode = KEY_Q
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	assert_bool(InputMap.action_has_event(&"player_ready", q)).is_true()
	assert_bool(InputMap.action_has_event(&"player_ready", right)).is_true()
	var shift := InputEventKey.new()
	shift.physical_keycode = KEY_SHIFT
	assert_bool(InputMap.action_has_event(&"player_sprint", shift)).is_true()


func test_q_key_event_triggers_ready() -> void:
	var player := _player()
	player.notify_opponent_contact()
	var q := InputEventKey.new()
	q.physical_keycode = KEY_Q
	q.pressed = true
	player._input(q)
	assert_bool(player.split_step_active()).is_true()


func test_hud_shows_stamina_and_flash() -> void:
	var player := _player()
	var hud := player.get_node("DesktopHud") as CanvasLayer
	assert_object(hud).is_not_null()
	player.stamina = 0.5
	player.press_ready()
	player.notify_opponent_contact()
	player._process(0.0)
	var fill: ColorRect = player.get("_stamina_fill")
	assert_float(fill.size.x).is_equal_approx((DesktopPlayer.HUD_BAR_SIZE.x - 4.0) * 0.5, 0.01)
	assert_bool((player.get("_split_step_label") as Label).visible).is_true()

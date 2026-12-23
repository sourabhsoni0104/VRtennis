class_name TestMatchSetup
extends GdUnitTestSuite

const SCENE := "res://game/main.tscn"


func after_test() -> void:
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func test_stats_count_an_ace_only_when_nobody_touched_the_serve() -> void:
	var stats := MatchStats.new()
	stats.record_serve(0, 50.0)
	stats.record_point(0)
	stats.record_serve(0, 40.0)
	stats.record_hit()
	stats.record_point(0)
	stats.record_serve(0, 40.0)
	stats.record_point(1)
	assert_array(stats.aces).is_equal([1, 0])
	assert_array(stats.points).is_equal([2, 1])
	assert_int(stats.longest_rally).is_equal(2)
	assert_str(stats.rows()[3][1]).is_equal("180 km/h")
	assert_str(stats.rows()[3][2]).is_equal("None")


func test_starting_a_match_applies_level_surface_and_length() -> void:
	var main: Node = scene_runner(SCENE).scene()
	main.call("start_match", 5, CourtGeometry.Surface.CLAY, 1)
	assert_int(main.get("bot").difficulty.level).is_equal(5)
	assert_int(main.get("court").surface).is_equal(CourtGeometry.Surface.CLAY)
	assert_int(main.get("umpire").engine.config.sets_to_win()).is_equal(1)
	assert_int(main.get("_surface_visual").surface).is_equal(CourtGeometry.Surface.CLAY)


func test_new_match_after_changing_ends_puts_everyone_back() -> void:
	var runner := scene_runner(SCENE)
	var main: Node = runner.scene()
	await runner.simulate_frames(4)
	main.call("_change_ends")
	main.call("start_match", 2, CourtGeometry.Surface.HARD, 1)
	assert_bool(main.get("_desktop_player").position.z > 0.0).is_true()
	assert_bool(main.get("_bot_avatar").position.z < 0.0).is_true()
	assert_int(main.get("bot").end_sign).is_equal(-1)


func test_scene_run_by_a_tool_or_test_starts_without_the_menu() -> void:
	var main: Node = scene_runner(SCENE).scene()
	assert_bool(main.get("_menu").visible).is_false()
	assert_bool(get_tree().paused).is_false()


func test_pause_stops_play_and_resume_carries_on() -> void:
	var main: Node = scene_runner(SCENE).scene()
	main.call("_pause")
	assert_bool(get_tree().paused).is_true()
	assert_bool(main.get("_menu").visible).is_true()
	main.get("_menu").call("_resume")
	assert_bool(get_tree().paused).is_false()
	assert_bool(main.get("_menu").visible).is_false()


func test_landing_marker_agrees_with_the_simulation() -> void:
	var court := CourtGeometry.new()
	var ball := BallState.new(Vector3(0.5, 1.4, -10.0), Vector3(0.6, 5.0, 24.0), Vector3.ZERO, 3)
	var spot: Vector3 = LandingMarker.predict(ball, court, 1.0)
	assert_bool(spot.is_finite()).is_true()
	assert_vector(ball.pos).is_equal(Vector3(0.5, 1.4, -10.0))
	while true:
		var event: BallEvent = BallSim.step(ball, CourtConstants.FIXED_DT, court)
		if event.type == BallEvent.Type.BOUNCE:
			assert_vector(event.pos).is_equal_approx(spot, Vector3.ONE * 0.0001)
			break
	assert_bool(LandingMarker.predict(BallState.new(Vector3(0, 1, 5), Vector3(0, 0, -30)), court, 1.0).is_finite()).is_false()


func test_each_shot_key_starts_its_own_swing() -> void:
	var player: DesktopPlayer = auto_free(DesktopPlayer.new())
	add_child(player)
	for action: StringName in DesktopPlayer.SHOT_KEYS:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = true
		player._input(event)
		assert_bool(player.wants_swing()).is_true()
		assert_int(player.swing_type()).is_equal(DesktopPlayer.SHOT_KEYS[action])


## Plays by the marker, the way a person would: run to the ball, let it bounce, then swing.
func test_a_player_who_follows_the_marker_can_rally() -> void:
	var runner := scene_runner(SCENE)
	runner.set_time_factor(8)
	var main: Node = runner.scene()
	main.call("start_match", 2, CourtGeometry.Surface.HARD, 1)
	var stats: MatchStats = main.get("stats")
	var player: DesktopPlayer = main.get("_desktop_player")
	var marker: LandingMarker = main.get("_marker")
	for frame in range(6000):
		await get_tree().physics_frame
		if main.get("phase") == 0:
			main.call("request_serve")
		if not marker.visible:
			continue
		var end: float = main.get("_human_end_sign")
		var ball: BallState = main.get("ball")
		var wanted := Vector3(marker.position.x, 0.0, end * minf(absf(marker.position.z) + 3.0, 13.5))
		player.position = player.position.move_toward(wanted, DesktopPlayer.JOG_MAX_SPEED * CourtConstants.FIXED_DT)
		if main.call("_ball_in_desktop_reach") and ball.pos.z * end > marker.position.z * end + 0.8:
			player.start_swing(SwingParams.ShotType.TOPSPIN)
	assert_int(stats.longest_rally).is_greater(3)
	assert_int(stats.points[0] + stats.points[1]).is_greater(4)
	assert_int(stats.aces[0]).is_less(stats.points[0] + stats.points[1])


func test_receivers_stand_across_from_the_server() -> void:
	var court := CourtGeometry.new()
	for end in [-1, 1]:
		var receiver := BotPlayer.new(1, end, 3, court)
		var server := BotPlayer.new(0, -end, 3, court)
		for deuce in [true, false]:
			var spot: Vector3 = receiver.receive_position(deuce)
			assert_float(signf(spot.x)).is_equal(signf(server.serve_target(deuce).x))
			assert_float(signf(spot.z)).is_equal(float(end))


func test_holding_the_serve_longer_serves_faster() -> void:
	var court := CourtGeometry.new()
	var server := BotPlayer.new(0, 1, 5, court)
	var toss: BallState = server.serve_toss(10, true)
	var speeds: Array[float] = []
	for pace in [0.0, 0.5, 1.0]:
		speeds.append(RacketContact.hit(toss, server.choose_serve(toss, true, false, 0.0, pace)).vel.length())
	assert_float(speeds[1]).is_greater(speeds[0] + 2.0)
	assert_float(speeds[2]).is_greater(speeds[1] + 2.0)

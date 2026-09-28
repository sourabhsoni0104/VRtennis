class_name TestMatchFlow
extends GdUnitTestSuite





const SCENE := "res://game/main.tscn"


const POINT_FRAMES: int = 420


func _force_server(main: Node, player_id: int) -> void:
	var state: MatchState = main.get("umpire").engine.state
	state.serve_index = state.serve_order.find(player_id)


func test_match_starts_with_the_scoreboard_at_love_all() -> void:
	var runner := scene_runner(SCENE)
	await runner.simulate_frames(4)
	var state: MatchState = runner.invoke("get", "umpire").engine.state
	assert_array(state.points).is_equal([0, 0])
	assert_array(state.games).is_equal([0, 0])
	assert_bool(state.match_over).is_false()




func test_waits_for_the_human_to_serve() -> void:
	var runner := scene_runner(SCENE)
	var main: Node = runner.scene()
	_force_server(main, 0)
	await runner.simulate_frames(600)
	assert_int(main.get("phase")).is_equal(0)
	var state: MatchState = main.get("umpire").engine.state
	assert_array(state.points).is_equal([0, 0])



func test_requesting_a_serve_puts_the_ball_in_play() -> void:
	var runner := scene_runner(SCENE)
	var main: Node = runner.scene()
	_force_server(main, 0)
	await runner.simulate_frames(10)
	main.call("request_serve")
	await runner.simulate_frames(12)
	assert_int(main.get("phase")).is_equal(2)
	var ball: BallState = main.get("ball")
	assert_bool(ball.vel.length() > 5.0).is_true()


func test_human_auto_serve_reaches_the_required_box() -> void:
	var runner := scene_runner(SCENE)
	var main: Node = runner.scene()
	_force_server(main, 0)
	await runner.simulate_frames(4)
	main.call("request_serve")
	await runner.simulate_frames(1)
	var sim: BallState = (main.get("ball") as BallState).duplicate_state()
	var required: StringName = main.get("umpire").engine.required_service_zone()
	for tick in range(600):
		var event: BallEvent = BallSim.step(sim, CourtConstants.FIXED_DT, main.get("court"))
		if event.type == BallEvent.Type.BOUNCE:
			assert_bool(event.in_bounds).is_true()
			assert_str(String(event.zone)).is_equal(String(required))
			return
	fail("human serve never bounced")



func test_repeated_serve_request_does_not_restart_a_rally() -> void:
	var runner := scene_runner(SCENE)
	var main: Node = runner.scene()
	_force_server(main, 0)
	await runner.simulate_frames(10)
	main.call("request_serve")
	await runner.simulate_frames(3)
	main.call("request_serve")
	await runner.simulate_frames(3)
	assert_int(main.get("phase")).is_equal(2)
	var state: MatchState = main.get("umpire").engine.state
	assert_int(state.serve_number).is_equal(1)


func test_change_ends_moves_the_players_with_the_rules() -> void:
	var runner := scene_runner(SCENE)
	var main: Node = runner.scene()
	await runner.simulate_frames(4)
	var state: MatchState = main.get("umpire").engine.state
	state.ends_swapped = true
	main.call("_change_ends")
	assert_float(main.get("_human_end_sign")).is_equal(-1.0)
	assert_int(main.get("bot").end_sign).is_equal(1)
	assert_bool(main.get("_desktop_player").position.z < 0.0).is_true()
	assert_bool(main.get("_bot_avatar").position.z > 0.0).is_true()


func test_desktop_swing_returns_a_ball_in_reach() -> void:
	var runner := scene_runner(SCENE)
	var main: Node = runner.scene()
	await runner.simulate_frames(4)
	var state: MatchState = main.get("umpire").engine.state
	state.rally_active = true
	state.serve_in_flight = false
	state.last_hitter = 1
	main.set("phase", 2)
	main.set("ball", BallState.new(
		Vector3(0.0, 1.0, 11.5), Vector3(0.0, 0.0, 10.0), Vector3.ZERO, 100
	))
	main.get("_desktop_player").set("_swing_window", 0.2)
	await runner.simulate_frames(1)
	assert_bool((main.get("ball") as BallState).vel.z < 0.0).is_true()
	assert_int(state.last_hitter).is_equal(0)


func test_bot_keeps_second_serve_after_point_reset() -> void:
	var runner := scene_runner(SCENE)
	var main: Node = runner.scene()
	await runner.simulate_frames(4)
	var state: MatchState = main.get("umpire").engine.state
	state.serve_number = 2
	main.call("_begin_point")
	assert_bool(main.get("bot").second_serve).is_true()




func test_bot_serve_puts_the_ball_in_play() -> void:
	var runner := scene_runner(SCENE)
	var main: Node = runner.scene()
	_force_server(main, 1)
	await runner.simulate_frames(200)
	var ball: BallState = main.get("ball")
	assert_bool(ball.vel.length() > 5.0).is_true()





func test_unreturned_serves_are_scored() -> void:
	var runner := scene_runner(SCENE)
	var main: Node = runner.scene()
	_force_server(main, 1)
	await runner.simulate_frames(POINT_FRAMES * 4)
	var state: MatchState = main.get("umpire").engine.state
	var decided: int = state.points[0] + state.points[1] + state.games[0] + state.games[1]
	assert_bool(decided > 0).is_true()




func test_match_loop_keeps_making_progress() -> void:
	var runner := scene_runner(SCENE)
	var main: Node = runner.scene()
	_force_server(main, 1)
	var seen := {}
	for batch in range(24):
		await runner.simulate_frames(60)
		seen[main.get("phase")] = true
	assert_bool(seen.size() > 1).is_true()


func test_ball_never_leaves_the_world_or_goes_non_finite() -> void:
	var runner := scene_runner(SCENE)
	var main: Node = runner.scene()
	_force_server(main, 1)
	for batch in range(20):
		await runner.simulate_frames(60)
		var ball: BallState = main.get("ball")
		assert_bool(
			is_finite(ball.pos.x) and is_finite(ball.pos.y) and is_finite(ball.pos.z)
		).is_true()
		assert_bool(ball.pos.length() < 100.0).is_true()





func test_bot_returns_a_ball_hit_at_it() -> void:
	var runner := scene_runner(SCENE)
	var main: Node = runner.scene()
	_force_server(main, 1)
	await runner.simulate_frames(200)

	
	
	main.set("ball", BallState.new(
		Vector3(0.0, 1.10, 10.0), Vector3(0.0, 2.0, -26.0), Vector3.ZERO, 0
	))
	main.get("bot").reset_point()
	main.set("phase", 2)

	var returned := false
	for tick in range(360):
		await runner.simulate_frames(1)
		var ball: BallState = main.get("ball")
		if ball.vel.z > 2.0:
			returned = true
			break
	assert_bool(returned).is_true()

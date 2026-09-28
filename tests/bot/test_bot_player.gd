class_name TestBotPlayer
extends GdUnitTestSuite




const HOST_END: int = 1
const GUEST_END: int = -1
const BEGINNER: int = 1
const EXPERT: int = 5
const RETURN_TRIALS: int = 12
const RALLY_TICK_BUDGET: int = 900


func _court() -> CourtGeometry:
	return CourtGeometry.new()



func _flat_drive(end_sign: int, tick: int = 0) -> BallState:
	var contact := BallState.new(
		Vector3(0.0, 1.0, float(end_sign) * CourtConstants.HALF_COURT_LENGTH),
		Vector3.ZERO,
		Vector3.ZERO,
		tick
	)
	return RacketContact.hit(
		contact,
		SwingParams.new(
			SwingParams.ShotType.FLAT,
			0.0,
			Vector2.ZERO,
			1.0,
			Vector3(0.0, 0.0, -float(end_sign)),
			1.0
		)
	)



func _first_bounce(ball: BallState) -> BallEvent:
	var court := _court()
	var sim: BallState = ball.duplicate_state()
	for i in RALLY_TICK_BUDGET:
		var event: BallEvent = BallSim.step(sim, CourtConstants.FIXED_DT, court)
		if event.type == BallEvent.Type.BOUNCE:
			return event
		if event.type != BallEvent.Type.NONE:
			return event
	return BallEvent.none()





func test_predictor_calls_a_flat_drive_landing_point() -> void:
	var ball := _flat_drive(HOST_END)
	var bot := BotPlayer.new(1, GUEST_END, EXPERT, _court())
	var prediction := bot.predict_strike(ball)
	var truth := _first_bounce(ball)
	assert_int(truth.type).is_equal(BallEvent.Type.BOUNCE)
	assert_bool(bool(prediction["bounced"])).is_true()
	assert_bool(bool(prediction["in_bounds"])).is_true()
	assert_float(prediction["bounce_pos"].z).is_equal_approx(truth.pos.z, 0.05)
	assert_float(prediction["bounce_pos"].x).is_equal_approx(truth.pos.x, 0.05)


func test_predictor_returns_a_strike_point_on_the_bots_own_half() -> void:
	var bot := BotPlayer.new(1, GUEST_END, EXPERT, _court())
	var prediction := bot.predict_strike(_flat_drive(HOST_END))
	assert_bool(bool(prediction["valid"])).is_true()
	assert_bool(prediction["pos"].z < 0.0).is_true()
	assert_bool(int(prediction["tick"]) > 0).is_true()


func test_predictor_does_not_mutate_the_caller_state() -> void:
	var ball := _flat_drive(HOST_END, 17)
	var pos := ball.pos
	var vel := ball.vel
	var spin := ball.spin
	var bot := BotPlayer.new(1, GUEST_END, EXPERT, _court())
	bot.predict_strike(ball)
	assert_vector(ball.pos).is_equal(pos)
	assert_vector(ball.vel).is_equal(vel)
	assert_vector(ball.spin).is_equal(spin)
	assert_int(ball.tick).is_equal(17)


func test_lookahead_terminates_on_a_ball_that_never_comes_down() -> void:
	var ball := BallState.new(Vector3(0.0, 2.0, -5.0), Vector3(0.0, 400.0, 0.0))
	var bot := BotPlayer.new(1, GUEST_END, EXPERT, _court())
	var prediction := bot.predict_strike(ball)
	assert_bool(bool(prediction["valid"])).is_false()


func test_predictor_ignores_a_ball_that_lands_on_the_far_side() -> void:
	
	var bot := BotPlayer.new(1, GUEST_END, EXPERT, _court())
	var prediction := bot.predict_strike(_flat_drive(GUEST_END))
	assert_bool(bool(prediction["valid"])).is_false()


func test_bot_gives_up_on_a_ball_that_has_run_out_of_chase_range() -> void:
	
	var ball := BallState.new(
		Vector3(0.0, 6.0, -8.0), Vector3(0.0, -2.0, -14.0), Vector3.ZERO, 0
	)
	var bot := BotPlayer.new(1, GUEST_END, EXPERT, _court())
	var prediction := bot.predict_strike(ball)
	if bool(prediction["valid"]):
		var depth: float = absf(prediction["pos"].z) - CourtConstants.HALF_COURT_LENGTH
		assert_bool(depth <= BotPlayer.MAX_CHASE_DEPTH).is_true()


func test_predictor_lets_a_ball_that_is_going_out_go() -> void:
	var ball := BallState.new(
		Vector3(0.0, 1.0, -2.0), Vector3(0.0, 1.0, -30.0), Vector3.ZERO, 0
	)
	var bot := BotPlayer.new(1, GUEST_END, EXPERT, _court())
	var prediction := bot.predict_strike(ball)
	assert_bool(bool(prediction["bounced"])).is_true()
	assert_bool(bool(prediction["in_bounds"])).is_false()
	assert_bool(bool(prediction["valid"])).is_false()





func test_bot_does_not_move_on_the_tick_of_the_opponents_contact() -> void:
	var ball := _flat_drive(HOST_END, 100)
	var bot := BotPlayer.new(1, GUEST_END, EXPERT, _court())
	bot.notify_opponent_contact(100)
	var start := Vector3(2.0, 0.0, -12.0)
	assert_vector(bot.desired_position(ball, start, 100)).is_equal(start)


func test_bot_starts_moving_once_the_reaction_delay_has_passed() -> void:
	var ball := _flat_drive(HOST_END, 100)
	var bot := BotPlayer.new(1, GUEST_END, EXPERT, _court())
	bot.notify_opponent_contact(100)
	var start := Vector3(3.5, 0.0, -12.0)
	var ready: int = 100 + bot.difficulty.reaction_ticks
	assert_bool(bot.desired_position(ball, start, ready) != start).is_true()


func test_movement_respects_the_difficulty_scaled_speed_cap() -> void:
	var ball := _flat_drive(HOST_END, 0)
	for level in [1, 3, 5]:
		var bot := BotPlayer.new(1, GUEST_END, level, _court())
		var start := Vector3(4.0, 0.0, -12.0)
		var moved := bot.desired_position(ball, start, 0)
		var step: float = Vector2(moved.x - start.x, moved.z - start.z).length()
		var cap: float = bot.difficulty.max_speed * CourtConstants.FIXED_DT
		assert_bool(step <= cap + 0.000001).is_true()


func test_level_one_is_slower_than_level_five() -> void:
	assert_bool(
		BotDifficulty.for_level(1).max_speed < BotDifficulty.for_level(5).max_speed
	).is_true()
	assert_bool(
		BotDifficulty.for_level(1).reaction_ticks > BotDifficulty.for_level(5).reaction_ticks
	).is_true()


func test_bot_recovers_toward_the_centre_after_hitting() -> void:
	
	var ball := _flat_drive(GUEST_END, 0)
	var bot := BotPlayer.new(1, GUEST_END, EXPERT, _court())
	var position := Vector3(4.0, 0.0, -13.5)
	for i in 120:
		position = bot.desired_position(ball, position, i)
	assert_bool(absf(position.x) < 4.0).is_true()
	assert_float(position.x).is_equal_approx(bot.recovery_position().x, 0.5)
	assert_float(position.z).is_equal_approx(bot.recovery_position().z, 0.5)


func test_recovery_position_is_behind_the_bots_own_baseline() -> void:
	for end_sign in [HOST_END, GUEST_END]:
		var bot := BotPlayer.new(1, end_sign, EXPERT, _court())
		var recovery := bot.recovery_position()
		assert_float(recovery.x).is_equal_approx(0.0, 0.000001)
		assert_bool(absf(recovery.z) > CourtConstants.HALF_COURT_LENGTH).is_true()
		assert_float(signf(recovery.z)).is_equal(float(end_sign))





func test_bot_returns_a_drive_back_over_the_net() -> void:
	for end_sign in [HOST_END, GUEST_END]:
		var landing := _rally_once(EXPERT, end_sign, 0)
		assert_int(landing.type).is_equal(BallEvent.Type.BOUNCE)
		assert_bool(landing.in_bounds).is_true()
		assert_float(signf(landing.pos.z)).is_equal(-float(end_sign))


func test_expert_returns_more_reliably_than_a_beginner() -> void:
	var beginner: int = _return_count(BEGINNER)
	var expert: int = _return_count(EXPERT)
	assert_bool(expert > beginner).override_failure_message(
		"expert returned %d/%d, beginner %d/%d" % [
			expert, RETURN_TRIALS, beginner, RETURN_TRIALS
		]
	).is_true()


func test_expert_return_rate_is_high_enough_to_rally() -> void:
	assert_bool(_return_count(EXPERT) >= RETURN_TRIALS / 2).is_true()


func test_shot_aims_across_the_net_from_either_end() -> void:
	for end_sign in [HOST_END, GUEST_END]:
		var bot := BotPlayer.new(4, end_sign, EXPERT, _court())
		var contact := BallState.new(
			Vector3(1.0, 1.0, float(end_sign) * 10.0), Vector3.ZERO, Vector3.ZERO, 500
		)
		bot.notify_bounce(Vector3(1.0, 0.03, float(end_sign) * 6.0))
		var swing := bot.choose_shot(contact, Vector3(1.0, 0.0, float(end_sign) * 10.4))
		assert_float(signf(swing.player_facing.z)).is_equal(-float(end_sign))


func test_short_ball_is_attacked_harder_than_a_deep_ball() -> void:
	var court := _court()
	var short_bot := BotPlayer.new(9, GUEST_END, EXPERT, court)
	var deep_bot := BotPlayer.new(9, GUEST_END, EXPERT, court)
	var short_contact := BallState.new(Vector3(0.0, 1.0, -3.0), Vector3.ZERO, Vector3.ZERO, 640)
	var deep_contact := BallState.new(Vector3(0.0, 1.0, -11.0), Vector3.ZERO, Vector3.ZERO, 640)
	short_bot.notify_bounce(Vector3(0.0, 0.03, -2.0))
	deep_bot.notify_bounce(Vector3(0.0, 0.03, -9.0))
	var short_swing := short_bot.choose_shot(short_contact, Vector3(0.0, 0.0, -3.4))
	var deep_swing := deep_bot.choose_shot(deep_contact, Vector3(0.0, 0.0, -11.4))
	
	assert_int(short_swing.type).is_equal(SwingParams.ShotType.FLAT)
	assert_bool(deep_swing.type != SwingParams.ShotType.FLAT).is_true()


func test_stretched_bot_plays_a_defensive_shot() -> void:
	var bot := BotPlayer.new(2, GUEST_END, EXPERT, _court())
	var contact := BallState.new(Vector3(-4.8, 0.9, -11.0), Vector3.ZERO, Vector3.ZERO, 640)
	bot.notify_bounce(Vector3(-4.0, 0.03, -9.0))
	var swing := bot.choose_shot(contact, Vector3(-4.8, 0.0, -11.4))
	assert_bool(
		swing.type == SwingParams.ShotType.LOB or swing.type == SwingParams.ShotType.SLICE
	).is_true()


func test_shot_reports_its_contact_height_honestly() -> void:
	var bot := BotPlayer.new(2, GUEST_END, EXPERT, _court())
	var ball := _flat_drive(HOST_END, 0)
	var prediction := bot.predict_strike(ball)
	var swing := bot.choose_shot(ball, Vector3(0.0, 0.0, -12.0))
	assert_float(swing.contact_height).is_equal_approx(prediction["pos"].y, 0.000001)





func test_serve_lands_in_the_correct_service_box_from_both_ends() -> void:
	for end_sign in [HOST_END, GUEST_END]:
		for deuce in [true, false]:
			var bot := BotPlayer.new(3, end_sign, EXPERT, _court())
			var toss := bot.serve_toss(1000, deuce)
			var served := RacketContact.hit(toss, bot.choose_serve(toss, deuce))
			var landing := _first_bounce(served)
			assert_int(landing.type).is_equal(BallEvent.Type.BOUNCE)
			assert_str(String(landing.zone)).is_equal(String(bot.serve_target_zone(deuce)))


func test_player_can_place_a_serve_left_or_right_without_missing_the_box() -> void:
	for deuce in [true, false]:
		var server := BotPlayer.new(0, HOST_END, EXPERT, _court())
		var toss := server.serve_toss(1000, deuce)
		var left := _first_bounce(RacketContact.hit(
			toss, server.choose_serve(toss, deuce, false, -1.0)
		))
		var right := _first_bounce(RacketContact.hit(
			toss, server.choose_serve(toss, deuce, false, 1.0)
		))
		assert_str(String(left.zone)).is_equal(String(server.serve_target_zone(deuce)))
		assert_str(String(right.zone)).is_equal(String(server.serve_target_zone(deuce)))
		assert_bool(right.pos.x > left.pos.x).is_true()


func test_serve_target_is_the_diagonally_opposite_box() -> void:
	for end_sign in [HOST_END, GUEST_END]:
		var bot := BotPlayer.new(3, end_sign, EXPERT, _court())
		var toss := bot.serve_toss(1000, true)
		var target := bot.serve_target(true)
		assert_float(signf(target.z)).is_equal(-float(end_sign))
		assert_float(signf(target.x)).is_equal(-signf(toss.pos.x))
		assert_bool(absf(target.z) < CourtConstants.SERVICE_LINE_DISTANCE).is_true()


func test_fault_leads_to_a_lower_power_second_serve() -> void:
	var bot := BotPlayer.new(3, HOST_END, EXPERT, _court())
	var toss := bot.serve_toss(1000, true)
	var first := bot.choose_serve(toss, true)
	bot.register_fault()
	var second := bot.choose_serve(toss, true)
	assert_bool(bot.second_serve).is_true()
	assert_bool(second.second_serve).is_true()
	assert_bool(second.power < first.power).is_true()
	assert_bool(second.power <= BotPlayer.SECOND_SERVE_MAX_POWER).is_true()
	var first_speed: float = RacketContact.hit(toss, first).vel.length()
	var second_speed: float = RacketContact.hit(toss, second).vel.length()
	assert_bool(second_speed < first_speed).is_true()


func test_second_serve_still_finds_the_box() -> void:
	for end_sign in [HOST_END, GUEST_END]:
		for deuce in [true, false]:
			var bot := BotPlayer.new(3, end_sign, EXPERT, _court())
			bot.register_fault()
			var toss := bot.serve_toss(1000, deuce)
			var served := RacketContact.hit(toss, bot.choose_serve(toss, deuce))
			var landing := _first_bounce(served)
			assert_str(String(landing.zone)).is_equal(String(bot.serve_target_zone(deuce)))


func test_reset_point_clears_the_second_serve_flag() -> void:
	var bot := BotPlayer.new(3, HOST_END, EXPERT, _court())
	bot.register_fault()
	bot.reset_point()
	assert_bool(bot.second_serve).is_false()





func test_difficulty_levels_are_a_monotonic_skill_gradient() -> void:
	for level in range(BotDifficulty.LEVEL_MIN, BotDifficulty.LEVEL_MAX):
		var lower := BotDifficulty.for_level(level)
		var higher := BotDifficulty.for_level(level + 1)
		assert_bool(higher.max_speed > lower.max_speed).is_true()
		assert_bool(higher.reaction_ticks < lower.reaction_ticks).is_true()
		assert_bool(higher.aim_error < lower.aim_error).is_true()
		assert_bool(higher.timing_error_ms < lower.timing_error_ms).is_true()
		assert_bool(higher.shot_quality > lower.shot_quality).is_true()
		assert_bool(higher.low_margin_chance > lower.low_margin_chance).is_true()


func test_difficulty_clamps_out_of_range_levels() -> void:
	assert_int(BotDifficulty.for_level(0).level).is_equal(BotDifficulty.LEVEL_MIN)
	assert_int(BotDifficulty.for_level(99).level).is_equal(BotDifficulty.LEVEL_MAX)


func test_speed_never_exceeds_the_section_four_four_cap() -> void:
	assert_bool(BotDifficulty.for_level(BotDifficulty.LEVEL_MAX).max_speed <= 7.0).is_true()





func test_identical_inputs_produce_an_identical_shot_twice() -> void:
	var ball := _flat_drive(HOST_END, 300)
	var position := Vector3(0.5, 0.0, -12.0)
	var first := BotPlayer.new(5, GUEST_END, 3, _court())
	var second := BotPlayer.new(5, GUEST_END, 3, _court())
	var first_swing := first.choose_shot(ball, position)
	var second_swing := second.choose_shot(ball, position)
	assert_int(first_swing.type).is_equal(second_swing.type)
	assert_float(first_swing.power).is_equal(second_swing.power)
	assert_float(first_swing.timing_error_ms).is_equal(second_swing.timing_error_ms)
	assert_vector(first_swing.aim).is_equal(second_swing.aim)
	assert_vector(
		RacketContact.hit(ball, first_swing).vel
	).is_equal(RacketContact.hit(ball, second_swing).vel)


func test_repeated_calls_on_one_bot_return_the_same_shot() -> void:
	var ball := _flat_drive(HOST_END, 301)
	var bot := BotPlayer.new(5, GUEST_END, 3, _court())
	var first := bot.choose_shot(ball, Vector3(0.5, 0.0, -12.0))
	var second := bot.choose_shot(ball, Vector3(0.5, 0.0, -12.0))
	assert_float(first.timing_error_ms).is_equal(second.timing_error_ms)
	assert_vector(first.aim).is_equal(second.aim)


func test_two_bot_identities_do_not_share_one_shot() -> void:
	var ball := _flat_drive(HOST_END, 302)
	var one := BotPlayer.new(11, GUEST_END, BEGINNER, _court())
	var two := BotPlayer.new(12, GUEST_END, BEGINNER, _court())
	var one_swing := one.choose_shot(ball, Vector3.ZERO)
	var two_swing := two.choose_shot(ball, Vector3.ZERO)
	assert_bool(
		one_swing.timing_error_ms != two_swing.timing_error_ms
		or one_swing.aim != two_swing.aim
	).is_true()


func test_serve_is_deterministic() -> void:
	var one := BotPlayer.new(6, HOST_END, 2, _court())
	var two := BotPlayer.new(6, HOST_END, 2, _court())
	var toss := one.serve_toss(750, false)
	var first := RacketContact.hit(toss, one.choose_serve(toss, false))
	var second := RacketContact.hit(toss, two.choose_serve(toss, false))
	assert_vector(first.vel).is_equal(second.vel)
	assert_vector(first.spin).is_equal(second.spin)








func _rally_once(level: int, end_sign: int, seed_tick: int) -> BallEvent:
	var court := _court()
	var bot := BotPlayer.new(21, end_sign, level, court)
	var ball := _flat_drive(-end_sign, seed_tick)
	bot.reset_point()
	bot.notify_opponent_contact(ball.tick)
	var position: Vector3 = bot.recovery_position()
	for i in RALLY_TICK_BUDGET:
		var event: BallEvent = BallSim.step(ball, CourtConstants.FIXED_DT, court)
		if event.type == BallEvent.Type.BOUNCE:
			bot.notify_bounce(event.pos)
			if not event.in_bounds:
				return event
		elif event.type != BallEvent.Type.NONE:
			return event
		position = bot.desired_position(ball, position, ball.tick)
		if bot.can_strike(ball, position):
			var contact := BallState.new(ball.pos, ball.vel, ball.spin, ball.tick)
			return _first_bounce(
				RacketContact.hit(contact, bot.choose_shot(ball, position))
			)
	return BallEvent.none()



func _return_count(level: int) -> int:
	var made: int = 0
	for trial in RETURN_TRIALS:
		var landing := _rally_once(level, GUEST_END, trial * 137)
		if landing.type == BallEvent.Type.BOUNCE and landing.in_bounds and landing.pos.z > 0.0:
			made += 1
	return made

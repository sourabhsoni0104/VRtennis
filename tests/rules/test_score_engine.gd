class_name TestScoreEngine
extends GdUnitTestSuite

const HOST: int = CourtConstants.TEAM_HOST
const GUEST: int = CourtConstants.TEAM_GUEST
const MAX_POINTS_PER_GAME: int = 32





func _types(outcomes: Array[RuleOutcome]) -> Array:
	var result: Array = []
	for outcome: RuleOutcome in outcomes:
		result.append(outcome.type)
	return result


func _winners(outcomes: Array[RuleOutcome], wanted: RuleOutcome.Type) -> Array:
	var result: Array = []
	for outcome: RuleOutcome in outcomes:
		if outcome.type == wanted:
			result.append(outcome.player)
	return result


func _has(outcomes: Array[RuleOutcome], wanted: RuleOutcome.Type) -> bool:
	return _types(outcomes).has(wanted)


func _backcourt_zone(engine: ScoreEngine, side: int) -> StringName:
	var end: int = engine.state.end_of_side(side)
	return &"host_backcourt" if end == HOST else &"guest_backcourt"


func _serve_in(engine: ScoreEngine) -> void:
	engine.apply(PointEvent.ball_hit(engine.state.current_server()))
	engine.apply(PointEvent.ball_bounced(engine.required_service_zone(), true))




func _play_point(engine: ScoreEngine, winning_side: int) -> Array[RuleOutcome]:
	var server_side: int = engine.state.serving_side_index()
	_serve_in(engine)
	if winning_side != server_side:
		engine.apply(PointEvent.ball_hit(winning_side))
	return engine.apply(PointEvent.ball_dead(PointEvent.CAUSE_NOT_RETURNED))


func _play_game(engine: ScoreEngine, winning_side: int) -> Array[RuleOutcome]:
	var outcomes: Array[RuleOutcome] = []
	for point: int in range(MAX_POINTS_PER_GAME):
		outcomes = _play_point(engine, winning_side)
		if _has(outcomes, RuleOutcome.Type.GAME):
			return outcomes
	fail("a game did not finish within %d points" % MAX_POINTS_PER_GAME)
	return outcomes





func test_love_game_runs_love_fifteen_thirty_forty_game() -> void:
	var engine := ScoreEngine.new()
	assert_str(String(engine.state.point_name(HOST))).is_equal("love")
	_play_point(engine, HOST)
	assert_str(String(engine.state.point_name(HOST))).is_equal("15")
	_play_point(engine, HOST)
	assert_str(String(engine.state.point_name(HOST))).is_equal("30")
	_play_point(engine, HOST)
	assert_str(String(engine.state.point_name(HOST))).is_equal("40")
	var outcomes := _play_point(engine, HOST)
	assert_array(_types(outcomes)).is_equal(
		[RuleOutcome.Type.POINT_TO, RuleOutcome.Type.GAME, RuleOutcome.Type.CHANGE_ENDS]
	)
	assert_int(engine.state.games[HOST]).is_equal(1)
	assert_int(engine.state.points[HOST]).is_equal(0)


func test_deuce_advantage_back_to_deuce_advantage_then_game() -> void:
	var engine := ScoreEngine.new()
	for i: int in range(CourtConstants.DEUCE_POINT_COUNT):
		_play_point(engine, HOST)
		_play_point(engine, GUEST)
	assert_str(String(engine.state.point_name(HOST))).is_equal("deuce")

	_play_point(engine, HOST)
	assert_str(String(engine.state.point_name(HOST))).is_equal("advantage")
	assert_str(String(engine.state.point_name(GUEST))).is_equal("40")

	_play_point(engine, GUEST)
	assert_str(String(engine.state.point_name(HOST))).is_equal("deuce")

	_play_point(engine, HOST)
	assert_str(String(engine.state.point_name(HOST))).is_equal("advantage")

	var outcomes := _play_point(engine, HOST)
	assert_bool(_has(outcomes, RuleOutcome.Type.GAME)).is_true()
	assert_array(_winners(outcomes, RuleOutcome.Type.GAME)).is_equal([HOST])


func test_advantage_does_not_end_a_game_on_a_single_point_lead() -> void:
	var engine := ScoreEngine.new()
	for i: int in range(CourtConstants.DEUCE_POINT_COUNT):
		_play_point(engine, HOST)
		_play_point(engine, GUEST)
	var outcomes := _play_point(engine, HOST)
	assert_bool(_has(outcomes, RuleOutcome.Type.GAME)).is_false()
	assert_int(engine.state.games[HOST]).is_equal(0)


func test_no_ad_sudden_death_point_wins_the_game_at_deuce() -> void:
	var config := MatchConfig.new(CourtConstants.BEST_OF_ONE_SET, true)
	var engine := ScoreEngine.new(config)
	for i: int in range(CourtConstants.DEUCE_POINT_COUNT):
		_play_point(engine, HOST)
		_play_point(engine, GUEST)
	assert_str(String(engine.state.point_name(HOST))).is_equal("deuce")
	var outcomes := _play_point(engine, GUEST)
	assert_bool(_has(outcomes, RuleOutcome.Type.GAME)).is_true()
	assert_array(_winners(outcomes, RuleOutcome.Type.GAME)).is_equal([GUEST])


func test_no_ad_sudden_death_is_served_to_the_side_the_receiver_chose() -> void:
	var config := MatchConfig.new(CourtConstants.BEST_OF_ONE_SET, true)
	var engine := ScoreEngine.new(config)
	engine.state.no_ad_receiver_side = MatchState.Side.AD
	for i: int in range(CourtConstants.DEUCE_POINT_COUNT):
		_play_point(engine, HOST)
		_play_point(engine, GUEST)
	assert_int(engine.state.serving_side).is_equal(MatchState.Side.AD)
	assert_str(String(engine.required_service_zone())).is_equal("guest_service_right")


func test_serving_side_alternates_deuce_and_ad_each_point() -> void:
	var engine := ScoreEngine.new()
	assert_int(engine.state.serving_side).is_equal(MatchState.Side.DEUCE)
	_play_point(engine, HOST)
	assert_int(engine.state.serving_side).is_equal(MatchState.Side.AD)
	_play_point(engine, GUEST)
	assert_int(engine.state.serving_side).is_equal(MatchState.Side.DEUCE)





func test_first_serve_targets_the_receivers_deuce_box() -> void:
	var engine := ScoreEngine.new()
	assert_str(String(engine.required_service_zone())).is_equal("guest_service_left")
	_play_point(engine, HOST)
	assert_str(String(engine.required_service_zone())).is_equal("guest_service_right")


func test_server_changes_every_game() -> void:
	var engine := ScoreEngine.new()
	assert_int(engine.state.current_server()).is_equal(HOST)
	_play_game(engine, HOST)
	assert_int(engine.state.current_server()).is_equal(GUEST)
	_play_game(engine, HOST)
	assert_int(engine.state.current_server()).is_equal(HOST)


func test_first_fault_does_not_lose_the_point() -> void:
	var engine := ScoreEngine.new()
	var outcomes := engine.apply(PointEvent.serve_fault())
	assert_array(_types(outcomes)).is_equal([RuleOutcome.Type.FAULT])
	assert_int(engine.state.serve_number).is_equal(2)
	assert_int(engine.state.points[GUEST]).is_equal(0)


func test_double_fault_gives_the_point_to_the_receiver() -> void:
	var engine := ScoreEngine.new()
	engine.apply(PointEvent.serve_fault())
	var outcomes := engine.apply(PointEvent.serve_fault())
	assert_array(_types(outcomes)).is_equal(
		[RuleOutcome.Type.DOUBLE_FAULT, RuleOutcome.Type.POINT_TO]
	)
	assert_array(_winners(outcomes, RuleOutcome.Type.POINT_TO)).is_equal([GUEST])
	assert_int(engine.state.serve_number).is_equal(1)


func test_serve_into_the_wrong_box_is_a_fault() -> void:
	var engine := ScoreEngine.new()
	engine.apply(PointEvent.ball_hit(engine.state.current_server()))
	var outcomes := engine.apply(PointEvent.ball_bounced(&"guest_service_right", true))
	assert_array(_types(outcomes)).is_equal([RuleOutcome.Type.FAULT])
	assert_int(engine.state.serve_number).is_equal(2)


func test_serve_into_the_net_is_a_fault_not_a_lost_point() -> void:
	var engine := ScoreEngine.new()
	engine.apply(PointEvent.ball_hit(engine.state.current_server()))
	var outcomes := engine.apply(PointEvent.ball_dead(PointEvent.CAUSE_NET_STOP))
	assert_array(_types(outcomes)).is_equal([RuleOutcome.Type.FAULT])


func test_let_replays_without_consuming_a_serve() -> void:
	var engine := ScoreEngine.new()
	for i: int in range(3):
		var outcomes := engine.apply(PointEvent.let_call())
		assert_array(_types(outcomes)).is_equal([RuleOutcome.Type.LET_REPLAY])
		assert_int(engine.state.serve_number).is_equal(1)
	assert_int(engine.state.points[HOST]).is_equal(0)
	assert_int(engine.state.points[GUEST]).is_equal(0)


func test_let_after_a_fault_keeps_the_second_serve_then_faults_out() -> void:
	var engine := ScoreEngine.new()
	engine.apply(PointEvent.serve_fault())
	assert_int(engine.state.serve_number).is_equal(2)
	engine.apply(PointEvent.let_call())
	assert_int(engine.state.serve_number).is_equal(2)
	var outcomes := engine.apply(PointEvent.serve_fault())
	assert_array(_types(outcomes)).is_equal(
		[RuleOutcome.Type.DOUBLE_FAULT, RuleOutcome.Type.POINT_TO]
	)





func test_second_bounce_on_one_side_ends_the_rally() -> void:
	var engine := ScoreEngine.new()
	_serve_in(engine)
	var outcomes := engine.apply(
		PointEvent.ball_bounced(_backcourt_zone(engine, GUEST), true)
	)
	assert_array(_winners(outcomes, RuleOutcome.Type.POINT_TO)).is_equal([HOST])


func test_a_single_bounce_per_side_keeps_the_rally_alive() -> void:
	var engine := ScoreEngine.new()
	_serve_in(engine)
	engine.apply(PointEvent.ball_hit(GUEST))
	var outcomes := engine.apply(
		PointEvent.ball_bounced(_backcourt_zone(engine, HOST), true)
	)
	assert_array(_types(outcomes)).is_empty()
	assert_bool(engine.state.rally_active).is_true()


func test_volleying_the_serve_return_loses_the_point() -> void:
	var engine := ScoreEngine.new()
	engine.apply(PointEvent.ball_hit(engine.state.current_server()))
	var outcomes := engine.apply(PointEvent.ball_hit(GUEST))
	assert_array(_winners(outcomes, RuleOutcome.Type.POINT_TO)).is_equal([HOST])


func test_volleying_a_rally_ball_is_legal() -> void:
	var engine := ScoreEngine.new()
	_serve_in(engine)
	engine.apply(PointEvent.ball_hit(GUEST))
	var outcomes := engine.apply(PointEvent.ball_hit(HOST))
	assert_array(_types(outcomes)).is_empty()
	assert_bool(engine.state.rally_active).is_true()


func test_ball_landing_out_loses_the_point_for_the_hitter() -> void:
	var engine := ScoreEngine.new()
	_serve_in(engine)
	engine.apply(PointEvent.ball_hit(GUEST))
	var outcomes := engine.apply(PointEvent.ball_bounced(&"out", false))
	assert_array(_winners(outcomes, RuleOutcome.Type.POINT_TO)).is_equal([HOST])


func test_ball_that_never_crosses_the_net_loses_the_point() -> void:
	var engine := ScoreEngine.new()
	_serve_in(engine)
	engine.apply(PointEvent.ball_hit(GUEST))
	var outcomes := engine.apply(
		PointEvent.ball_bounced(_backcourt_zone(engine, GUEST), true)
	)
	assert_array(_winners(outcomes, RuleOutcome.Type.POINT_TO)).is_equal([HOST])


func test_double_hit_by_one_side_loses_the_point() -> void:
	var engine := ScoreEngine.new()
	_serve_in(engine)
	var outcomes := engine.apply(PointEvent.ball_hit(GUEST, 2))
	assert_array(_winners(outcomes, RuleOutcome.Type.POINT_TO)).is_equal([HOST])


func test_touching_the_net_loses_the_point() -> void:
	var engine := ScoreEngine.new()
	_serve_in(engine)
	var outcomes := engine.apply(
		PointEvent.ball_dead(PointEvent.CAUSE_NET_TOUCH, HOST)
	)
	assert_array(_winners(outcomes, RuleOutcome.Type.POINT_TO)).is_equal([GUEST])


func test_ball_touching_a_players_body_loses_the_point() -> void:
	var engine := ScoreEngine.new()
	_serve_in(engine)
	var outcomes := engine.apply(
		PointEvent.ball_dead(PointEvent.CAUSE_BODY_TOUCH, GUEST)
	)
	assert_array(_winners(outcomes, RuleOutcome.Type.POINT_TO)).is_equal([HOST])





func test_six_love_wins_a_set() -> void:
	var engine := ScoreEngine.new()
	for i: int in range(CourtConstants.GAMES_TO_WIN_SET - 1):
		_play_game(engine, HOST)
	var outcomes := _play_game(engine, HOST)
	assert_bool(_has(outcomes, RuleOutcome.Type.SET)).is_true()
	assert_array(_winners(outcomes, RuleOutcome.Type.SET)).is_equal([HOST])
	assert_int(engine.state.sets[HOST]).is_equal(1)
	assert_that(engine.state.completed_sets[0]).is_equal(Vector2i(6, 0))


func test_five_all_does_not_end_the_set_until_seven_five() -> void:
	var engine := ScoreEngine.new()
	for i: int in range(5):
		_play_game(engine, HOST)
	for i: int in range(5):
		_play_game(engine, GUEST)
	assert_array(engine.state.games).is_equal([5, 5])

	var six_five := _play_game(engine, HOST)
	assert_bool(_has(six_five, RuleOutcome.Type.SET)).is_false()

	var outcomes := _play_game(engine, HOST)
	assert_bool(_has(outcomes, RuleOutcome.Type.SET)).is_true()
	assert_that(engine.state.completed_sets[0]).is_equal(Vector2i(7, 5))


func test_change_ends_after_odd_games_only() -> void:
	var engine := ScoreEngine.new()
	assert_bool(_has(_play_game(engine, HOST), RuleOutcome.Type.CHANGE_ENDS)).is_true()
	assert_bool(engine.state.ends_swapped).is_true()
	assert_bool(_has(_play_game(engine, HOST), RuleOutcome.Type.CHANGE_ENDS)).is_false()
	assert_bool(engine.state.ends_swapped).is_true()
	assert_bool(_has(_play_game(engine, HOST), RuleOutcome.Type.CHANGE_ENDS)).is_true()
	assert_bool(engine.state.ends_swapped).is_false()
	assert_bool(_has(_play_game(engine, GUEST), RuleOutcome.Type.CHANGE_ENDS)).is_false()
	assert_bool(_has(_play_game(engine, GUEST), RuleOutcome.Type.CHANGE_ENDS)).is_true()


func test_serve_target_follows_the_players_after_a_change_of_ends() -> void:
	var engine := ScoreEngine.new()
	assert_int(engine.state.end_of_side(GUEST)).is_equal(GUEST)
	assert_str(String(engine.required_service_zone())).is_equal("guest_service_left")

	_play_game(engine, HOST)
	assert_bool(engine.state.ends_swapped).is_true()
	assert_int(engine.state.current_server()).is_equal(GUEST)
	
	
	assert_int(engine.state.end_of_side(GUEST)).is_equal(HOST)
	assert_str(String(engine.required_service_zone())).is_equal("guest_service_left")
	_play_point(engine, GUEST)
	assert_str(String(engine.required_service_zone())).is_equal("guest_service_right")

	
	assert_int(engine.state.side_at_end(GUEST)).is_equal(HOST)





func _play_to_six_all(engine: ScoreEngine) -> Array[RuleOutcome]:
	var outcomes: Array[RuleOutcome] = []
	for i: int in range(CourtConstants.TIEBREAK_TRIGGER_GAMES):
		_play_game(engine, HOST)
		outcomes = _play_game(engine, GUEST)
	return outcomes


func test_six_all_starts_a_seven_point_tiebreak() -> void:
	var engine := ScoreEngine.new()
	var outcomes := _play_to_six_all(engine)
	assert_array(engine.state.games).is_equal([6, 6])
	assert_bool(_has(outcomes, RuleOutcome.Type.TIEBREAK_START)).is_true()
	assert_bool(engine.state.in_tiebreak).is_true()
	assert_bool(engine.state.is_super_tiebreak).is_false()
	assert_int(engine.tiebreak_target()).is_equal(CourtConstants.TIEBREAK_POINTS_TO_WIN)
	assert_int(engine.state.serving_side).is_equal(MatchState.Side.DEUCE)


func test_tiebreak_serves_run_one_two_two_and_ends_change_every_six_points() -> void:
	var engine := ScoreEngine.new()
	_play_to_six_all(engine)

	var servers: Array = []
	var end_changes: Array = []
	for i: int in range(12):
		servers.append(engine.state.current_server())
		var winner: int = HOST if i % 2 == 0 else GUEST
		var outcomes := _play_point(engine, winner)
		if _has(outcomes, RuleOutcome.Type.CHANGE_ENDS):
			end_changes.append(i + 1)

	assert_array(servers).is_equal([0, 1, 1, 0, 0, 1, 1, 0, 0, 1, 1, 0])
	assert_array(end_changes).is_equal([6, 12])
	assert_array(engine.state.points).is_equal([6, 6])
	assert_bool(engine.state.in_tiebreak).is_true()


func test_tiebreak_must_be_won_by_two_points() -> void:
	var engine := ScoreEngine.new()
	_play_to_six_all(engine)
	for i: int in range(12):
		_play_point(engine, HOST if i % 2 == 0 else GUEST)
	assert_array(engine.state.points).is_equal([6, 6])

	var seven_six := _play_point(engine, HOST)
	assert_bool(_has(seven_six, RuleOutcome.Type.GAME)).is_false()

	var outcomes := _play_point(engine, HOST)
	assert_array(_types(outcomes)).is_equal(
		[
			RuleOutcome.Type.POINT_TO,
			RuleOutcome.Type.GAME,
			RuleOutcome.Type.SET,
			RuleOutcome.Type.CHANGE_ENDS,
		]
	)
	assert_that(engine.state.completed_sets[0]).is_equal(Vector2i(7, 6))
	assert_bool(engine.state.in_tiebreak).is_false()


func test_tiebreak_counts_as_one_game_for_the_serve_rotation() -> void:
	var engine := ScoreEngine.new()
	_play_to_six_all(engine)
	
	assert_int(engine.state.current_server()).is_equal(HOST)
	for i: int in range(CourtConstants.TIEBREAK_POINTS_TO_WIN):
		_play_point(engine, HOST)
	assert_bool(engine.state.in_tiebreak).is_false()
	assert_int(engine.state.current_server()).is_equal(GUEST)





func test_best_of_three_ends_after_two_sets() -> void:
	var engine := ScoreEngine.new(MatchConfig.new(CourtConstants.BEST_OF_THREE_SETS))
	for i: int in range(CourtConstants.GAMES_TO_WIN_SET):
		_play_game(engine, HOST)
	assert_bool(engine.state.match_over).is_false()

	var outcomes: Array[RuleOutcome] = []
	for i: int in range(CourtConstants.GAMES_TO_WIN_SET):
		outcomes = _play_game(engine, HOST)
	assert_array(_types(outcomes)).is_equal(
		[
			RuleOutcome.Type.POINT_TO,
			RuleOutcome.Type.GAME,
			RuleOutcome.Type.SET,
			RuleOutcome.Type.MATCH,
		]
	)
	assert_bool(engine.state.match_over).is_true()
	assert_int(engine.state.winner).is_equal(HOST)


func test_events_after_the_match_are_ignored() -> void:
	var engine := ScoreEngine.new(MatchConfig.new(CourtConstants.BEST_OF_ONE_SET))
	for i: int in range(CourtConstants.GAMES_TO_WIN_SET):
		_play_game(engine, HOST)
	assert_bool(engine.state.match_over).is_true()
	assert_array(_types(engine.apply(PointEvent.serve_fault()))).is_empty()


func test_super_tiebreak_replaces_the_final_set() -> void:
	var config := MatchConfig.new(CourtConstants.BEST_OF_THREE_SETS, false, true)
	var engine := ScoreEngine.new(config)
	for i: int in range(CourtConstants.GAMES_TO_WIN_SET):
		_play_game(engine, HOST)
	var outcomes: Array[RuleOutcome] = []
	for i: int in range(CourtConstants.GAMES_TO_WIN_SET):
		outcomes = _play_game(engine, GUEST)

	assert_bool(_has(outcomes, RuleOutcome.Type.TIEBREAK_START)).is_true()
	assert_bool(engine.state.in_tiebreak).is_true()
	assert_bool(engine.state.is_super_tiebreak).is_true()
	assert_int(engine.tiebreak_target()).is_equal(
		CourtConstants.SUPER_TIEBREAK_POINTS_TO_WIN
	)

	for i: int in range(CourtConstants.SUPER_TIEBREAK_POINTS_TO_WIN - 1):
		_play_point(engine, GUEST)
	assert_bool(engine.state.match_over).is_false()

	var final_outcomes := _play_point(engine, GUEST)
	assert_bool(_has(final_outcomes, RuleOutcome.Type.MATCH)).is_true()
	assert_int(engine.state.winner).is_equal(GUEST)
	assert_array(engine.state.sets).is_equal([1, 2])





func test_doubles_serving_order_cycles_through_four_players() -> void:
	var config := MatchConfig.new(CourtConstants.BEST_OF_ONE_SET, false, false, true)
	var engine := ScoreEngine.new(config)
	var servers: Array = []
	for i: int in range(5):
		servers.append(engine.state.current_server())
		_play_game(engine, HOST)
	assert_array(servers).is_equal([0, 1, 2, 3, 0])


func test_doubles_either_partner_may_hit() -> void:
	var config := MatchConfig.new(CourtConstants.BEST_OF_ONE_SET, false, false, true)
	var engine := ScoreEngine.new(config)
	_serve_in(engine)
	engine.apply(PointEvent.ball_hit(3))
	var outcomes := engine.apply(PointEvent.ball_hit(2))
	assert_array(_types(outcomes)).is_empty()
	assert_bool(engine.state.rally_active).is_true()


func test_doubles_both_partners_hitting_the_same_ball_loses_the_point() -> void:
	var config := MatchConfig.new(CourtConstants.BEST_OF_ONE_SET, false, false, true)
	var engine := ScoreEngine.new(config)
	_serve_in(engine)
	engine.apply(PointEvent.ball_hit(1))
	var outcomes := engine.apply(PointEvent.ball_hit(3))
	assert_array(_winners(outcomes, RuleOutcome.Type.POINT_TO)).is_equal([HOST])





func test_identical_event_streams_produce_identical_state() -> void:
	var first := ScoreEngine.new()
	var second := ScoreEngine.new()
	for i: int in range(20):
		var winner: int = HOST if i % 3 == 0 else GUEST
		_play_point(first, winner)
		_play_point(second, winner)
	assert_dict(first.state.to_dict()).is_equal(second.state.to_dict())


func test_ball_going_out_after_bouncing_in_is_a_winner_for_the_hitter() -> void:
	var engine := ScoreEngine.new()
	_serve_in(engine)
	engine.apply(PointEvent.ball_hit(GUEST))
	engine.apply(PointEvent.ball_bounced(_backcourt_zone(engine, HOST), true))
	var outcomes := engine.apply(PointEvent.ball_bounced(&"out", false))
	assert_array(_winners(outcomes, RuleOutcome.Type.POINT_TO)).is_equal([GUEST])


func test_unreturned_serve_going_out_after_landing_in_is_an_ace() -> void:
	var engine := ScoreEngine.new()
	_serve_in(engine)
	var outcomes := engine.apply(PointEvent.ball_bounced(&"out", false))
	assert_array(_winners(outcomes, RuleOutcome.Type.POINT_TO)).is_equal([HOST])

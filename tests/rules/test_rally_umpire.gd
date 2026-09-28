class_name TestRallyUmpire
extends GdUnitTestSuite






func _umpire() -> RallyUmpire:
	return RallyUmpire.new(ScoreEngine.new(MatchConfig.new()))



func _serve(umpire: RallyUmpire) -> void:
	umpire.observe_hit(umpire.engine.state.current_server())


func _legal_service_bounce(umpire: RallyUmpire) -> BallEvent:
	return BallEvent.new(
		BallEvent.Type.BOUNCE, Vector3(1.0, 0.0, 3.0), true, umpire.engine.required_service_zone()
	)


func _types(outcomes: Array[RuleOutcome]) -> Array[int]:
	var found: Array[int] = []
	for outcome in outcomes:
		found.append(outcome.type)
	return found




func test_cord_touch_alone_produces_no_call() -> void:
	var umpire := _umpire()
	_serve(umpire)
	var outcomes := umpire.observe_ball(
		BallEvent.new(BallEvent.Type.NET_CORD, Vector3(0.0, 0.95, 0.0))
	)
	assert_int(outcomes.size()).is_equal(0)


func test_serve_clipping_the_cord_into_the_box_is_a_let() -> void:
	var umpire := _umpire()
	_serve(umpire)
	umpire.observe_ball(BallEvent.new(BallEvent.Type.NET_CORD, Vector3(0.0, 0.95, 0.0)))
	var outcomes := umpire.observe_ball(_legal_service_bounce(umpire))
	assert_array(_types(outcomes)).contains([RuleOutcome.Type.LET_REPLAY])




func test_let_does_not_consume_a_serve() -> void:
	var umpire := _umpire()
	for repeat in range(4):
		_serve(umpire)
		umpire.observe_ball(BallEvent.new(BallEvent.Type.NET_CORD, Vector3(0.0, 0.95, 0.0)))
		umpire.observe_ball(_legal_service_bounce(umpire))
		assert_int(umpire.engine.state.serve_number).is_equal(1)


func test_serve_clipping_the_cord_but_missing_the_box_is_a_fault() -> void:
	var umpire := _umpire()
	_serve(umpire)
	umpire.observe_ball(BallEvent.new(BallEvent.Type.NET_CORD, Vector3(0.0, 0.95, 0.0)))
	var outcomes := umpire.observe_ball(
		BallEvent.new(BallEvent.Type.BOUNCE, Vector3(1.0, 0.0, 9.0), true, &"guest_backcourt")
	)
	assert_array(_types(outcomes)).contains([RuleOutcome.Type.FAULT])
	assert_int(umpire.engine.state.serve_number).is_equal(2)




func test_cord_memory_does_not_leak_into_the_next_serve() -> void:
	var umpire := _umpire()
	_serve(umpire)
	umpire.observe_ball(BallEvent.new(BallEvent.Type.NET_CORD, Vector3(0.0, 0.95, 0.0)))
	umpire.observe_ball(_legal_service_bounce(umpire))
	_serve(umpire)
	var outcomes := umpire.observe_ball(_legal_service_bounce(umpire))
	assert_array(_types(outcomes)).not_contains([RuleOutcome.Type.LET_REPLAY])



func test_cord_touch_during_a_rally_is_not_a_let() -> void:
	var umpire := _umpire()
	_serve(umpire)
	umpire.observe_ball(_legal_service_bounce(umpire))
	umpire.observe_hit(umpire.engine.state.current_receiver())
	var outcomes := umpire.observe_ball(
		BallEvent.new(BallEvent.Type.NET_CORD, Vector3(0.0, 0.95, 0.0))
	)
	assert_int(outcomes.size()).is_equal(0)


func test_serve_into_the_net_is_a_fault() -> void:
	var umpire := _umpire()
	_serve(umpire)
	var outcomes := umpire.observe_ball(
		BallEvent.new(BallEvent.Type.NET_STOP, Vector3(0.0, 0.4, 0.0))
	)
	assert_array(_types(outcomes)).contains([RuleOutcome.Type.FAULT])


func test_ball_leaving_play_is_judged_out() -> void:
	var umpire := _umpire()
	_serve(umpire)
	umpire.observe_ball(_legal_service_bounce(umpire))
	umpire.observe_hit(umpire.engine.state.current_receiver())
	var outcomes := umpire.observe_ball(
		BallEvent.new(BallEvent.Type.OUT_OF_PLAY, Vector3(30.0, 1.0, 30.0), false, &"out")
	)
	assert_array(_types(outcomes)).contains([RuleOutcome.Type.POINT_TO])




func test_clean_serve_is_not_a_let() -> void:
	var umpire := _umpire()
	_serve(umpire)
	var outcomes := umpire.observe_ball(_legal_service_bounce(umpire))
	assert_array(_types(outcomes)).not_contains([RuleOutcome.Type.LET_REPLAY])
	assert_bool(umpire.engine.state.rally_active).is_true()





func _winners(outcomes: Array[RuleOutcome]) -> Array[int]:
	var found: Array[int] = []
	for outcome in outcomes:
		if outcome.type == RuleOutcome.Type.POINT_TO:
			found.append(outcome.player)
	return found


func _fixture_event(type: BallEvent.Type) -> BallEvent:
	return BallEvent.new(type, Vector3(0.0, 1.0, 18.0), false, &"out")


func _bounce_on_side(umpire: RallyUmpire, side: int) -> BallEvent:
	var end: int = umpire.engine.state.end_of_side(side)
	var zone: StringName = &"host_backcourt" if end == CourtConstants.TEAM_HOST else &"guest_backcourt"
	return BallEvent.new(BallEvent.Type.BOUNCE, Vector3(1.0, 0.0, 9.0), true, zone)



func _receiver_shot_in_flight(umpire: RallyUmpire) -> int:
	_serve(umpire)
	umpire.observe_ball(_legal_service_bounce(umpire))
	var receiver: int = umpire.engine.state.current_receiver()
	umpire.observe_hit(receiver)
	return receiver


func test_fence_on_the_full_loses_the_point_for_the_hitter() -> void:
	var umpire := _umpire()
	var receiver := _receiver_shot_in_flight(umpire)
	var outcomes := umpire.observe_ball(_fixture_event(BallEvent.Type.FENCE))
	assert_array(_winners(outcomes)).is_equal([MatchState.opponent_of(MatchState.side_of(receiver))])


func test_net_post_on_the_full_loses_the_point_for_the_hitter() -> void:
	var umpire := _umpire()
	var receiver := _receiver_shot_in_flight(umpire)
	var outcomes := umpire.observe_ball(_fixture_event(BallEvent.Type.NET_POST))
	assert_array(_winners(outcomes)).is_equal([MatchState.opponent_of(MatchState.side_of(receiver))])


func test_serve_into_the_fence_on_the_full_is_a_fault() -> void:
	var umpire := _umpire()
	_serve(umpire)
	var outcomes := umpire.observe_ball(_fixture_event(BallEvent.Type.FENCE))
	assert_array(_types(outcomes)).is_equal([RuleOutcome.Type.FAULT])


func test_serve_into_the_net_post_is_a_fault() -> void:
	var umpire := _umpire()
	_serve(umpire)
	var outcomes := umpire.observe_ball(_fixture_event(BallEvent.Type.NET_POST))
	assert_array(_types(outcomes)).is_equal([RuleOutcome.Type.FAULT])


func test_winner_that_bounces_in_then_hits_fence_goes_to_hitter() -> void:
	var umpire := _umpire()
	var receiver := _receiver_shot_in_flight(umpire)
	var server_side: int = MatchState.opponent_of(MatchState.side_of(receiver))
	assert_int(umpire.observe_ball(_bounce_on_side(umpire, server_side)).size()).is_equal(0)
	var outcomes := umpire.observe_ball(_fixture_event(BallEvent.Type.FENCE))
	assert_array(_winners(outcomes)).is_equal([MatchState.side_of(receiver)])


func test_winner_that_bounces_in_then_hits_net_post_goes_to_hitter() -> void:
	var umpire := _umpire()
	var receiver := _receiver_shot_in_flight(umpire)
	var server_side: int = MatchState.opponent_of(MatchState.side_of(receiver))
	umpire.observe_ball(_bounce_on_side(umpire, server_side))
	var outcomes := umpire.observe_ball(_fixture_event(BallEvent.Type.NET_POST))
	assert_array(_winners(outcomes)).is_equal([MatchState.side_of(receiver)])


func test_winner_that_bounces_in_then_leaves_play_goes_to_hitter() -> void:
	var umpire := _umpire()
	var receiver := _receiver_shot_in_flight(umpire)
	var server_side: int = MatchState.opponent_of(MatchState.side_of(receiver))
	umpire.observe_ball(_bounce_on_side(umpire, server_side))
	var outcomes := umpire.observe_ball(_fixture_event(BallEvent.Type.OUT_OF_PLAY))
	assert_array(_winners(outcomes)).is_equal([MatchState.side_of(receiver)])


func test_ace_that_then_hits_the_fence_goes_to_the_server() -> void:
	var umpire := _umpire()
	var server: int = umpire.engine.state.current_server()
	_serve(umpire)
	umpire.observe_ball(_legal_service_bounce(umpire))
	var outcomes := umpire.observe_ball(_fixture_event(BallEvent.Type.FENCE))
	assert_array(_winners(outcomes)).is_equal([MatchState.side_of(server)])




func test_only_the_first_terminal_event_scores() -> void:
	var umpire := _umpire()
	var receiver := _receiver_shot_in_flight(umpire)
	var server_side: int = MatchState.opponent_of(MatchState.side_of(receiver))
	umpire.observe_ball(_bounce_on_side(umpire, server_side))
	var first := umpire.observe_ball(_fixture_event(BallEvent.Type.FENCE))
	assert_int(_winners(first).size()).is_equal(1)
	var points_after: Array[int] = umpire.engine.state.points.duplicate()
	for type: BallEvent.Type in [
		BallEvent.Type.FENCE,
		BallEvent.Type.NET_POST,
		BallEvent.Type.OUT_OF_PLAY,
		BallEvent.Type.NET_STOP,
		BallEvent.Type.NET_CORD,
	]:
		assert_int(umpire.observe_ball(_fixture_event(type)).size()).is_equal(0)
	assert_int(umpire.observe_ball(_bounce_on_side(umpire, server_side)).size()).is_equal(0)
	assert_int(umpire.observe_ball(_legal_service_bounce(umpire)).size()).is_equal(0)
	assert_int(umpire.observe_unreturned().size()).is_equal(0)
	assert_array(umpire.engine.state.points).is_equal(points_after)


func test_events_after_a_fault_do_not_score_before_the_next_serve() -> void:
	var umpire := _umpire()
	_serve(umpire)
	umpire.observe_ball(_fixture_event(BallEvent.Type.FENCE))
	assert_int(umpire.engine.state.serve_number).is_equal(2)
	assert_int(umpire.observe_ball(_fixture_event(BallEvent.Type.FENCE)).size()).is_equal(0)
	assert_int(umpire.observe_ball(_legal_service_bounce(umpire)).size()).is_equal(0)
	assert_int(umpire.engine.state.serve_number).is_equal(2)
	assert_array(umpire.engine.state.points).is_equal([0, 0])

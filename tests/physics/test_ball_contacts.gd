class_name TestBallContacts
extends GdUnitTestSuite




const R: float = CourtConstants.BALL_RADIUS
const DT: float = CourtConstants.FIXED_DT


func _step_until(ball: BallState, wanted: BallEvent.Type, max_ticks: int, court := CourtGeometry.new()) -> BallEvent:
	for ignored_tick in range(max_ticks):
		var event := BallSim.step(ball, DT, court)
		if event.type == wanted:
			return event
	return BallEvent.none()


func _horizontal_speed(ball: BallState) -> float:
	return Vector2(ball.vel.x, ball.vel.z).length()





func test_dropped_ball_comes_to_rest_without_bounce_spam() -> void:
	var ball := BallState.new(Vector3(0.0, 1.0, -5.0), Vector3(1.0, 0.0, 0.0))
	var court := CourtGeometry.new()
	var bounces := 0
	var last_event_tick := 0
	for ignored_tick in range(1800):
		var event := BallSim.step(ball, DT, court)
		if event.type != BallEvent.Type.NONE:
			last_event_tick = ball.tick
		if event.type == BallEvent.Type.BOUNCE:
			bounces += 1
	assert_int(bounces).is_between(2, 30)
	
	assert_int(last_event_tick).is_less(600)
	assert_bool(ball.is_grounded()).is_true()
	assert_float(ball.pos.y).is_equal_approx(R, 0.00001)
	assert_vector(ball.vel).is_equal(Vector3.ZERO)
	assert_vector(ball.spin).is_equal(Vector3.ZERO)


func test_bounce_below_rest_speed_grounds_the_ball_with_one_event() -> void:
	var ball := BallState.new(Vector3(0.0, R + 0.001, -5.0), Vector3(2.0, -0.2, 0.0))
	var event := BallSim.step(ball, DT, CourtGeometry.new())
	assert_int(event.type).is_equal(BallEvent.Type.BOUNCE)
	assert_bool(ball.is_grounded()).is_true()
	for ignored_tick in range(120):
		assert_int(BallSim.step(ball, DT, CourtGeometry.new()).type).is_equal(BallEvent.Type.NONE)


func test_rolling_ball_decelerates_and_keeps_rolling_contact() -> void:
	var ball := BallState.new(Vector3(0.0, R, -5.0), Vector3(0.0, 0.0, -3.0))
	var court := CourtGeometry.new()
	for ignored_tick in range(60):
		assert_int(BallSim.step(ball, DT, court).type).is_equal(BallEvent.Type.NONE)
	var drag := 0.5 * CourtConstants.AIR_DENSITY * CourtConstants.BALL_AREA * CourtConstants.DRAG_COEFFICIENT * 9.0 / CourtConstants.BALL_MASS
	var lost := 3.0 - _horizontal_speed(ball)
	assert_float(lost).is_between(
		CourtConstants.HARD_ROLLING_DECELERATION * 0.5 - 0.01,
		(CourtConstants.HARD_ROLLING_DECELERATION + drag) * 0.5 + 0.01
	)
	assert_float(ball.pos.y).is_equal_approx(R, 0.00001)
	assert_float(ball.vel.y).is_equal(0.0)
	
	assert_float(ball.vel.z - R * ball.spin.x).is_equal_approx(0.0, 0.0001)
	assert_float(ball.vel.x + R * ball.spin.z).is_equal_approx(0.0, 0.0001)


func test_rolling_ball_stops_in_finite_distance() -> void:
	var ball := BallState.new(Vector3(0.0, R, -5.0), Vector3(0.0, 0.0, -3.0))
	var event := _step_until(ball, BallEvent.Type.FENCE, 1200)
	assert_int(event.type).is_equal(BallEvent.Type.NONE)
	assert_vector(ball.vel).is_equal(Vector3.ZERO)
	assert_float(absf(ball.pos.z + 5.0)).is_between(6.0, 10.0)


func test_clay_slows_a_rolling_ball_more_than_hard_court() -> void:
	var hard := BallState.new(Vector3(0.0, R, -5.0), Vector3(0.0, 0.0, -3.0))
	var clay := hard.duplicate_state()
	for ignored_tick in range(120):
		BallSim.step(hard, DT, CourtGeometry.new())
		BallSim.step(clay, DT, CourtGeometry.new(CourtGeometry.Surface.CLAY))
	assert_bool(_horizontal_speed(clay) < _horizontal_speed(hard)).is_true()


func test_rolling_ball_is_stopped_by_the_net() -> void:
	var ball := BallState.new(Vector3(0.0, R, -1.0), Vector3(0.0, 0.0, 4.0))
	var event := _step_until(ball, BallEvent.Type.NET_STOP, 120)
	assert_int(event.type).is_equal(BallEvent.Type.NET_STOP)
	assert_bool(ball.pos.z < 0.0).is_true()
	assert_bool(ball.is_grounded()).is_true()


func test_rest_and_roll_are_deterministic() -> void:
	var first := BallState.new(Vector3(0.3, 1.2, -9.0), Vector3(2.0, 3.0, 14.0), Vector3(150.0, 20.0, 0.0))
	var second := first.duplicate_state()
	for ignored_tick in range(1500):
		BallSim.step(first, DT, CourtGeometry.new())
		BallSim.step(second, DT, CourtGeometry.new())
	assert_vector(first.pos).is_equal(second.pos)
	assert_vector(first.vel).is_equal(second.vel)





func _assert_fence_rebound(start: Vector3, velocity: Vector3) -> void:
	var ball := BallState.new(start, velocity)
	var event := _step_until(ball, BallEvent.Type.FENCE, 30)
	assert_int(event.type).is_equal(BallEvent.Type.FENCE)
	assert_str(String(event.zone)).is_equal("out")
	var incoming := velocity.normalized()
	var normal_after := ball.vel.dot(incoming)
	assert_bool(normal_after < 0.0).is_true()
	assert_float(-normal_after).is_less(velocity.length() * (CourtConstants.FENCE_COR + 0.01))
	assert_bool(absf(ball.pos.x) < CourtConstants.FENCE_HALF_WIDTH).is_true()
	assert_bool(absf(ball.pos.z) < CourtConstants.FENCE_HALF_LENGTH).is_true()


func test_fence_rebounds_off_positive_x_wall() -> void:
	_assert_fence_rebound(Vector3(CourtConstants.FENCE_HALF_WIDTH - 1.0, 1.5, 3.0), Vector3(15.0, 0.0, 0.0))


func test_fence_rebounds_off_negative_x_wall() -> void:
	_assert_fence_rebound(Vector3(-CourtConstants.FENCE_HALF_WIDTH + 1.0, 1.5, -3.0), Vector3(-15.0, 0.0, 0.0))


func test_fence_rebounds_off_positive_z_wall() -> void:
	_assert_fence_rebound(Vector3(2.0, 1.5, CourtConstants.FENCE_HALF_LENGTH - 1.0), Vector3(0.0, 0.0, 15.0))


func test_fence_rebounds_off_negative_z_wall() -> void:
	_assert_fence_rebound(Vector3(-2.0, 1.5, -CourtConstants.FENCE_HALF_LENGTH + 1.0), Vector3(0.0, 0.0, -15.0))


func test_rolling_ball_rebounds_off_fence_and_stays_grounded() -> void:
	var ball := BallState.new(Vector3(0.0, R, CourtConstants.FENCE_HALF_LENGTH - 0.5), Vector3(0.0, 0.0, 4.0))
	var event := _step_until(ball, BallEvent.Type.FENCE, 60)
	assert_int(event.type).is_equal(BallEvent.Type.FENCE)
	assert_bool(ball.vel.z < 0.0).is_true()
	assert_bool(ball.is_grounded()).is_true()


func test_ball_above_fence_height_flies_over_and_leaves_play_once() -> void:
	var ball := BallState.new(
		Vector3(0.0, CourtConstants.FENCE_HEIGHT + 1.5, CourtConstants.FENCE_HALF_LENGTH - 1.0),
		Vector3(0.0, 0.0, 20.0)
	)
	var fence_hits := 0
	var out_events := 0
	for ignored_tick in range(600):
		var event := BallSim.step(ball, DT, CourtGeometry.new())
		if event.type == BallEvent.Type.FENCE:
			fence_hits += 1
		if event.type == BallEvent.Type.OUT_OF_PLAY:
			out_events += 1
	assert_int(fence_hits).is_equal(0)
	assert_int(out_events).is_equal(1)
	assert_bool(ball.pos.z > CourtConstants.FENCE_HALF_LENGTH).is_true()


func test_out_of_play_boundary_lies_beyond_the_fence() -> void:
	assert_bool(
		CourtConstants.DOUBLES_HALF_WIDTH + CourtConstants.OUT_OF_PLAY_MARGIN > CourtConstants.FENCE_HALF_WIDTH
	).is_true()
	assert_bool(
		CourtConstants.HALF_COURT_LENGTH + CourtConstants.OUT_OF_PLAY_MARGIN > CourtConstants.FENCE_HALF_LENGTH
	).is_true()


func test_out_of_play_is_reported_once_until_the_ball_returns() -> void:
	var far := CourtConstants.DOUBLES_HALF_WIDTH + CourtConstants.OUT_OF_PLAY_MARGIN + 1.0
	var ball := BallState.new(Vector3(far, 2.0, 0.0), Vector3(5.0, 0.0, 0.0))
	var out_events := 0
	for ignored_tick in range(30):
		if BallSim.step(ball, DT, CourtGeometry.new()).type == BallEvent.Type.OUT_OF_PLAY:
			out_events += 1
	assert_int(out_events).is_equal(1)
	
	ball.pos = Vector3(0.0, 2.0, 0.0)
	ball.vel = Vector3.ZERO
	BallSim.step(ball, DT, CourtGeometry.new())
	ball.pos = Vector3(far, 2.0, 0.0)
	assert_int(BallSim.step(ball, DT, CourtGeometry.new()).type).is_equal(BallEvent.Type.OUT_OF_PLAY)





func test_ball_rebounds_off_net_post() -> void:
	var ball := BallState.new(Vector3(CourtConstants.NET_POST_X, 0.6, -1.0), Vector3(0.0, 0.0, 20.0))
	var event := _step_until(ball, BallEvent.Type.NET_POST, 20)
	assert_int(event.type).is_equal(BallEvent.Type.NET_POST)
	assert_bool(event.pos.z < 0.0).is_true()
	assert_bool(ball.vel.z < 0.0).is_true()
	assert_float(-ball.vel.z).is_less(20.0 * (CourtConstants.NET_POST_COR + 0.01))
	assert_float(-ball.vel.z).is_greater(20.0 * (CourtConstants.NET_POST_COR - 0.1))


func test_ball_rebounds_off_negative_net_post() -> void:
	var ball := BallState.new(Vector3(-CourtConstants.NET_POST_X, 0.6, 1.0), Vector3(0.0, 0.0, -20.0))
	var event := _step_until(ball, BallEvent.Type.NET_POST, 20)
	assert_int(event.type).is_equal(BallEvent.Type.NET_POST)
	assert_bool(ball.vel.z > 0.0).is_true()


func test_glancing_post_hit_deflects_sideways() -> void:
	var offset := CourtConstants.NET_POST_RADIUS + R * 0.5
	var ball := BallState.new(Vector3(CourtConstants.NET_POST_X + offset, 0.6, -1.0), Vector3(0.0, 0.0, 20.0))
	var event := _step_until(ball, BallEvent.Type.NET_POST, 20)
	assert_int(event.type).is_equal(BallEvent.Type.NET_POST)
	assert_bool(ball.vel.x > 0.0).is_true()


func test_ball_passing_outside_the_post_is_untouched() -> void:
	var clear := CourtConstants.NET_POST_X + CourtConstants.NET_POST_RADIUS + R + 0.01
	var ball := BallState.new(Vector3(clear, 0.6, -1.0), Vector3(0.0, 0.0, 20.0))
	for ignored_tick in range(20):
		assert_int(BallSim.step(ball, DT, CourtGeometry.new()).type).is_equal(BallEvent.Type.NONE)
	assert_bool(ball.pos.z > 1.0).is_true()


func test_ball_dropping_on_post_top_bounces_up() -> void:
	var ball := BallState.new(Vector3(CourtConstants.NET_POST_X, 1.4, 0.0), Vector3(0.0, -3.0, 0.0))
	var event := _step_until(ball, BallEvent.Type.NET_POST, 30)
	assert_int(event.type).is_equal(BallEvent.Type.NET_POST)
	assert_float(event.pos.y).is_equal_approx(CourtConstants.NET_POST_HEIGHT + R, 0.002)
	assert_bool(ball.vel.y > 0.0).is_true()





func test_ball_dropping_on_tape_bounces_back_on_its_own_side() -> void:
	var ball := BallState.new(Vector3(0.0, CourtConstants.NET_CENTRE_HEIGHT + 0.2, -0.012), Vector3(0.0, -3.0, 0.0))
	var event := _step_until(ball, BallEvent.Type.NET_CORD, 30)
	assert_int(event.type).is_equal(BallEvent.Type.NET_CORD)
	assert_bool(ball.vel.y > 0.0).is_true()
	assert_bool(ball.vel.z < 0.0).is_true()


func test_ball_dropping_on_tape_on_far_side_falls_that_way() -> void:
	var ball := BallState.new(Vector3(1.0, CourtConstants.NET_CENTRE_HEIGHT + 0.2, 0.012), Vector3(0.0, -3.0, 0.0))
	var event := _step_until(ball, BallEvent.Type.NET_CORD, 30)
	assert_int(event.type).is_equal(BallEvent.Type.NET_CORD)
	assert_bool(ball.vel.z > 0.0).is_true()


func test_ball_dropping_dead_centre_on_tape_is_deterministic_and_never_balances() -> void:
	var first := BallState.new(Vector3(0.0, CourtConstants.NET_CENTRE_HEIGHT + 0.2, 0.0), Vector3(0.0, -3.0, 0.0))
	var second := first.duplicate_state()
	var event := _step_until(first, BallEvent.Type.NET_CORD, 30)
	_step_until(second, BallEvent.Type.NET_CORD, 30)
	assert_int(event.type).is_equal(BallEvent.Type.NET_CORD)
	assert_float(absf(first.vel.z)).is_greater_equal(CourtConstants.NET_TAPE_ROLL_OFF_SPEED)
	assert_vector(first.vel).is_equal(second.vel)
	assert_vector(first.pos).is_equal(second.pos)
	
	var bounce := _step_until(first, BallEvent.Type.BOUNCE, 120)
	assert_int(bounce.type).is_equal(BallEvent.Type.BOUNCE)

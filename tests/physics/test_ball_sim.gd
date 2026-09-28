class_name TestBallSim
extends GdUnitTestSuite


func test_step_advances_tick() -> void:
	var ball := BallState.new(Vector3(0.0, 2.0, 0.0))
	BallSim.step(ball, CourtConstants.FIXED_DT, CourtGeometry.new())
	assert_int(ball.tick).is_equal(1)


func test_gravity_reduces_vertical_velocity() -> void:
	var ball := BallState.new(Vector3(0.0, 2.0, 0.0))
	BallSim.step(ball, CourtConstants.FIXED_DT, CourtGeometry.new())
	assert_bool(ball.vel.y < 0.0).is_true()


func test_drag_reduces_forward_velocity() -> void:
	var ball := BallState.new(Vector3(0.0, 2.0, 0.0), Vector3(0.0, 0.0, 30.0))
	BallSim.step(ball, CourtConstants.FIXED_DT, CourtGeometry.new())
	assert_bool(ball.vel.z < 30.0).is_true()


func test_spin_decays_in_flight() -> void:
	var ball := BallState.new(Vector3(0.0, 2.0, 0.0), Vector3.ZERO, Vector3(100.0, 0.0, 0.0))
	BallSim.step(ball, CourtConstants.FIXED_DT, CourtGeometry.new())
	assert_bool(ball.spin.length() < 100.0).is_true()


func test_bounce_reports_position_on_ball_radius() -> void:
	var ball := BallState.new(Vector3(0.0, 0.04, 0.0), Vector3(0.0, -2.0, 0.0))
	var event := BallSim.step(ball, CourtConstants.FIXED_DT, CourtGeometry.new())
	assert_int(event.type).is_equal(BallEvent.Type.BOUNCE)
	assert_float(event.pos.y).is_equal_approx(CourtConstants.BALL_RADIUS, 0.00001)


func test_hard_court_bounce_uses_vertical_cor() -> void:
	var airborne_reference := BallState.new(Vector3(0.0, 2.0, 0.0), Vector3(0.0, -2.0, 0.0))
	BallSim.step(airborne_reference, CourtConstants.FIXED_DT, CourtGeometry.new())
	var ball := BallState.new(Vector3(0.0, 0.04, 0.0), Vector3(0.0, -2.0, 0.0))
	BallSim.step(ball, CourtConstants.FIXED_DT, CourtGeometry.new())
	
	var expected := absf(airborne_reference.vel.y) * CourtConstants.HARD_VERTICAL_COR
	assert_float(ball.vel.y).is_equal_approx(expected, 0.0001)


func test_clay_bounces_higher_than_grass() -> void:
	var clay_ball := BallState.new(Vector3(0.0, 0.04, 0.0), Vector3(0.0, -2.0, 0.0))
	var grass_ball := clay_ball.duplicate_state()
	BallSim.step(clay_ball, CourtConstants.FIXED_DT, CourtGeometry.new(CourtGeometry.Surface.CLAY))
	BallSim.step(grass_ball, CourtConstants.FIXED_DT, CourtGeometry.new(CourtGeometry.Surface.GRASS))
	assert_bool(clay_ball.vel.y > grass_ball.vel.y).is_true()


func test_topspin_shoots_forward_more_than_slice_after_bounce() -> void:
	var spin_speed := 2500.0 * TAU / 60.0
	var topspin_ball := BallState.new(
		Vector3(0.0, 0.04, 0.0), Vector3(0.0, -4.0, 20.0), Vector3(spin_speed, 0.0, 0.0)
	)
	var slice_ball := BallState.new(
		Vector3(0.0, 0.04, 0.0), Vector3(0.0, -4.0, 20.0), Vector3(-spin_speed, 0.0, 0.0)
	)
	BallSim.step(topspin_ball, CourtConstants.FIXED_DT, CourtGeometry.new())
	BallSim.step(slice_ball, CourtConstants.FIXED_DT, CourtGeometry.new())
	assert_bool(topspin_ball.vel.z > slice_ball.vel.z).is_true()


func test_net_stops_ball_below_cord() -> void:
	var ball := BallState.new(Vector3(0.0, 0.5, -0.1), Vector3(0.0, 0.0, 20.0))
	var event := BallSim.step(ball, 0.01, CourtGeometry.new())
	assert_int(event.type).is_equal(BallEvent.Type.NET_STOP)
	assert_float(ball.vel.z).is_equal(0.0)


func test_ball_above_net_crosses_without_event() -> void:
	var ball := BallState.new(Vector3(0.0, 2.0, -0.1), Vector3(0.0, 0.0, 20.0))
	var event := BallSim.step(ball, 0.01, CourtGeometry.new())
	assert_int(event.type).is_equal(BallEvent.Type.NONE)
	assert_bool(ball.pos.z > 0.0).is_true()


func test_net_cord_roll_is_deterministic_and_can_dribble_over() -> void:
	var ball := BallState.new(Vector3(0.0, 0.93, -0.1), Vector3(0.0, 0.0, 20.0), Vector3.ZERO, 1)
	var event := BallSim.step(ball, 0.01, CourtGeometry.new())
	assert_int(event.type).is_equal(BallEvent.Type.NET_CORD)
	assert_bool(ball.vel.z > 0.0).is_true()


func test_net_cord_roll_can_fall_back() -> void:
	var ball := BallState.new(Vector3(0.0, 0.93, -0.1), Vector3(0.0, 0.0, 20.0), Vector3.ZERO, 0)
	var event := BallSim.step(ball, 0.01, CourtGeometry.new())
	assert_int(event.type).is_equal(BallEvent.Type.NET_CORD)
	assert_bool(ball.vel.z < 0.0).is_true()


func test_out_of_play_event_beyond_margin() -> void:
	var start_x := CourtConstants.DOUBLES_HALF_WIDTH + CourtConstants.OUT_OF_PLAY_MARGIN + 0.1
	var ball := BallState.new(Vector3(start_x, 2.0, 0.0))
	var event := BallSim.step(ball, CourtConstants.FIXED_DT, CourtGeometry.new())
	assert_int(event.type).is_equal(BallEvent.Type.OUT_OF_PLAY)


func test_flat_reference_trajectory() -> void:
	var landing := _first_landing(40.0, 4.0, 300.0, 1.0)
	assert_float(landing.z).is_equal_approx(11.5, 0.25)


func test_topspin_reference_trajectory_uses_specified_force_model() -> void:
	var landing := _first_landing(34.0, 9.0, 3200.0, 1.0)
	assert_float(landing.z).is_equal_approx(11.7, 0.25)


func test_serve_reference_trajectory_lands_in_service_box() -> void:
	var landing := _first_landing(45.0, -6.0, 300.0, 2.8)
	assert_bool(landing.z > 0.0).is_true()
	assert_bool(landing.z < CourtConstants.SERVICE_LINE_DISTANCE).is_true()


func _first_landing(speed: float, launch_degrees: float, spin_rpm: float, height: float) -> Vector3:
	var radians := deg_to_rad(launch_degrees)
	var ball := BallState.new(
		Vector3(0.0, height, -CourtConstants.HALF_COURT_LENGTH),
		Vector3(0.0, sin(radians), cos(radians)) * speed,
		Vector3(spin_rpm * TAU / 60.0, 0.0, 0.0)
	)
	var court := CourtGeometry.new()
	for ignored_tick in range(1200):
		var event := BallSim.step(ball, CourtConstants.FIXED_DT, court)
		if event.type == BallEvent.Type.BOUNCE:
			return event.pos
	return Vector3.INF

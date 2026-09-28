class_name TestSpinPhysics
extends GdUnitTestSuite

const FLIGHT_START := Vector3(0.0, 100.0, 0.0)
const FORWARD_VELOCITY := Vector3(0.0, 0.0, 30.0)


func test_topspin_curves_down_more_than_backspin() -> void:
	var spin_speed := CourtConstants.TOPSPIN_RPM * TAU / CourtConstants.SECONDS_PER_MINUTE
	var topspin := BallState.new(FLIGHT_START, FORWARD_VELOCITY, Vector3(spin_speed, 0.0, 0.0))
	var backspin := BallState.new(FLIGHT_START, FORWARD_VELOCITY, Vector3(-spin_speed, 0.0, 0.0))
	_simulate_ticks(topspin, 60)
	_simulate_ticks(backspin, 60)
	assert_bool(topspin.pos.y < backspin.pos.y).is_true()


func test_sidespin_curves_ball_laterally() -> void:
	var spin_speed := CourtConstants.TOPSPIN_RPM * TAU / CourtConstants.SECONDS_PER_MINUTE
	var ball := BallState.new(FLIGHT_START, FORWARD_VELOCITY, Vector3(0.0, spin_speed, 0.0))
	_simulate_ticks(ball, 60)
	assert_bool(ball.pos.x > 0.0).is_true()


func test_spin_retains_95_percent_after_one_second_of_flight() -> void:
	var initial_spin := Vector3(300.0, 100.0, -50.0)
	var ball := BallState.new(FLIGHT_START, FORWARD_VELOCITY, initial_spin)
	_simulate_ticks(ball, 120)
	var expected := initial_spin.length() * CourtConstants.SPIN_FLIGHT_RETAINED_PER_SECOND
	assert_float(ball.spin.length()).is_equal_approx(expected, 0.001)


func test_drag_coefficient_increases_above_4000_rpm() -> void:
	var low_spin_speed := 3999.0 * TAU / CourtConstants.SECONDS_PER_MINUTE
	var high_spin_speed := 4001.0 * TAU / CourtConstants.SECONDS_PER_MINUTE
	var low_spin := BallState.new(FLIGHT_START, FORWARD_VELOCITY, Vector3(low_spin_speed, 0.0, 0.0))
	var high_spin := BallState.new(FLIGHT_START, FORWARD_VELOCITY, Vector3(high_spin_speed, 0.0, 0.0))
	BallSim.step(low_spin, CourtConstants.FIXED_DT, CourtGeometry.new())
	BallSim.step(high_spin, CourtConstants.FIXED_DT, CourtGeometry.new())
	assert_bool(high_spin.vel.z < low_spin.vel.z).is_true()


func test_topspin_preserves_more_forward_speed_on_bounce() -> void:
	var spin_speed := CourtConstants.TOPSPIN_RPM * TAU / CourtConstants.SECONDS_PER_MINUTE
	var topspin := _bouncing_ball(Vector3(spin_speed, 0.0, 0.0))
	var neutral := _bouncing_ball(Vector3.ZERO)
	BallSim.step(topspin, CourtConstants.FIXED_DT, CourtGeometry.new())
	BallSim.step(neutral, CourtConstants.FIXED_DT, CourtGeometry.new())
	assert_bool(topspin.vel.z > neutral.vel.z).is_true()


func test_slice_checks_more_than_neutral_ball_on_bounce() -> void:
	var spin_speed := absf(CourtConstants.SLICE_SPIN_RPM) * TAU / CourtConstants.SECONDS_PER_MINUTE
	var slice := _bouncing_ball(Vector3(-spin_speed, 0.0, 0.0))
	var neutral := _bouncing_ball(Vector3.ZERO)
	BallSim.step(slice, CourtConstants.FIXED_DT, CourtGeometry.new())
	BallSim.step(neutral, CourtConstants.FIXED_DT, CourtGeometry.new())
	assert_bool(slice.vel.z < neutral.vel.z).is_true()


func test_clay_makes_slice_check_more_than_grass() -> void:
	var spin_speed := absf(CourtConstants.SLICE_SPIN_RPM) * TAU / CourtConstants.SECONDS_PER_MINUTE
	var clay_slice := _bouncing_ball(Vector3(-spin_speed, 0.0, 0.0))
	var grass_slice := clay_slice.duplicate_state()
	BallSim.step(clay_slice, CourtConstants.FIXED_DT, CourtGeometry.new(CourtGeometry.Surface.CLAY))
	BallSim.step(grass_slice, CourtConstants.FIXED_DT, CourtGeometry.new(CourtGeometry.Surface.GRASS))
	assert_bool(clay_slice.vel.z < grass_slice.vel.z).is_true()


func _simulate_ticks(ball: BallState, ticks: int) -> void:
	var court := CourtGeometry.new()
	for _tick in range(ticks):
		BallSim.step(ball, CourtConstants.FIXED_DT, court)


func _bouncing_ball(spin: Vector3) -> BallState:
	return BallState.new(
		Vector3(0.0, 0.04, 0.0),
		Vector3(0.0, -4.0, 8.0),
		spin
	)

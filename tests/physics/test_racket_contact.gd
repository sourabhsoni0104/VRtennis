class_name TestRacketContact
extends GdUnitTestSuite


func test_flat_clean_contact_reaches_specified_speed() -> void:
	var result := RacketContact.hit(BallState.new(), SwingParams.new())
	assert_float(result.vel.length()).is_equal_approx(40.0, 0.001)


func test_topspin_has_positive_right_axis_spin_toward_positive_z() -> void:
	var swing := SwingParams.new(
		SwingParams.ShotType.TOPSPIN, 0.0, Vector2.ZERO, 1.0, Vector3.BACK
	)
	var result := RacketContact.hit(BallState.new(), swing)
	assert_bool(result.spin.x > 0.0).is_true()


func test_slice_has_backspin() -> void:
	var swing := SwingParams.new(
		SwingParams.ShotType.SLICE, 0.0, Vector2.ZERO, 1.0, Vector3.BACK
	)
	var result := RacketContact.hit(BallState.new(), swing)
	assert_bool(result.spin.x < 0.0).is_true()


func test_mishit_is_deterministic_for_same_tick_and_swing() -> void:
	var ball := BallState.new(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, 42)
	var swing := SwingParams.new(SwingParams.ShotType.FLAT, 50.0, Vector2(0.2, -0.1))
	var first := RacketContact.hit(ball, swing)
	var second := RacketContact.hit(ball, swing)
	assert_vector(first.vel).is_equal(second.vel)


func test_contact_does_not_mutate_input_state() -> void:
	var ball := BallState.new(Vector3.ONE, Vector3(2.0, 3.0, 4.0), Vector3.ZERO, 8)
	RacketContact.hit(ball, SwingParams.new())
	assert_vector(ball.vel).is_equal(Vector3(2.0, 3.0, 4.0))


func test_late_contact_reduces_pace() -> void:
	var clean := RacketContact.hit(BallState.new(), SwingParams.new())
	var late_swing := SwingParams.new(SwingParams.ShotType.FLAT, 60.0)
	var late := RacketContact.hit(BallState.new(), late_swing)
	assert_bool(late.vel.length() < clean.vel.length()).is_true()


func test_mishit_randomizes_spin_deterministically() -> void:
	var clean := RacketContact.hit(BallState.new(), SwingParams.new())
	var mishit_swing := SwingParams.new(SwingParams.ShotType.FLAT, 60.0)
	var mishit := RacketContact.hit(BallState.new(), mishit_swing)
	assert_bool(not mishit.spin.normalized().is_equal_approx(clean.spin.normalized())).is_true()


func test_low_contact_reduces_pace() -> void:
	var normal := RacketContact.hit(BallState.new(), SwingParams.new())
	var low_swing := SwingParams.new(
		SwingParams.ShotType.FLAT, 0.0, Vector2.ZERO, 1.0, Vector3.FORWARD, 0.3
	)
	var low := RacketContact.hit(BallState.new(), low_swing)
	assert_float(low.vel.length()).is_equal_approx(normal.vel.length() * 0.85, 0.001)


func test_high_non_serve_contact_becomes_overhead() -> void:
	var normal := RacketContact.hit(BallState.new(), SwingParams.new())
	var high_swing := SwingParams.new(
		SwingParams.ShotType.FLAT, 0.0, Vector2.ZERO, 1.0, Vector3.FORWARD, 1.8
	)
	var high := RacketContact.hit(BallState.new(), high_swing)
	assert_float(high.vel.length()).is_equal_approx(normal.vel.length() * 1.2, 0.001)


func test_flat_serve_reaches_45_metres_per_second() -> void:
	var swing := SwingParams.new(SwingParams.ShotType.SERVE_FLAT)
	var result := RacketContact.hit(BallState.new(), swing)
	assert_float(result.vel.length()).is_equal_approx(45.0, 0.001)


func test_second_serve_power_is_capped_at_point_eight() -> void:
	var swing := SwingParams.new(
		SwingParams.ShotType.SERVE_KICK,
		0.0,
		Vector2.ZERO,
		1.0,
		Vector3.FORWARD,
		1.0,
		true
	)
	var result := RacketContact.hit(BallState.new(), swing)
	assert_float(result.vel.length()).is_equal_approx(36.0 * 0.8, 0.001)

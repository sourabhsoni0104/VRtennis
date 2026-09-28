class_name TestBodyContact
extends GdUnitTestSuite

const R: float = CourtConstants.BALL_RADIUS
const HEIGHT: float = CourtConstants.PLAYER_BODY_HEIGHT
const RADIUS: float = CourtConstants.PLAYER_BODY_RADIUS
const BASE := Vector3(0.0, 0.0, 0.0)


func test_sweep_hits_capsule_side_at_ball_radius() -> void:
	var fraction := BodyContact.sweep_capsule(Vector3(0.0, 1.0, -1.0), Vector3(0.0, 1.0, 1.0), BASE, HEIGHT, RADIUS)
	assert_float(fraction).is_equal_approx((1.0 - RADIUS - R) / 2.0, 0.00001)


func test_sweep_misses_beside_capsule() -> void:
	var fraction := BodyContact.sweep_capsule(Vector3(1.0, 1.0, -1.0), Vector3(1.0, 1.0, 1.0), BASE, HEIGHT, RADIUS)
	assert_float(fraction).is_equal(-1.0)


func test_sweep_misses_over_the_head() -> void:
	var fraction := BodyContact.sweep_capsule(Vector3(0.0, 2.5, -1.0), Vector3(0.0, 2.5, 1.0), BASE, HEIGHT, RADIUS)
	assert_float(fraction).is_equal(-1.0)


func test_sweep_misses_when_path_stops_short() -> void:
	var fraction := BodyContact.sweep_capsule(Vector3(0.0, 1.0, -1.0), Vector3(0.0, 1.0, -0.5), BASE, HEIGHT, RADIUS)
	assert_float(fraction).is_equal(-1.0)


func test_sweep_hits_rounded_top_from_above() -> void:
	var fraction := BodyContact.sweep_capsule(Vector3(0.0, 3.0, 0.0), Vector3(0.0, 1.5, 0.0), BASE, HEIGHT, RADIUS)
	var contact_y := HEIGHT + R
	assert_float(fraction).is_equal_approx((3.0 - contact_y) / 1.5, 0.00001)


func test_sweep_uses_base_offset() -> void:
	var base := Vector3(3.0, 0.0, -10.0)
	var fraction := BodyContact.sweep_capsule(Vector3(3.0, 1.0, -12.0), Vector3(3.0, 1.0, -8.0), base, HEIGHT, RADIUS)
	assert_float(fraction).is_equal_approx((2.0 - RADIUS - R) / 4.0, 0.00001)


func test_sweep_starting_inside_returns_zero() -> void:
	var fraction := BodyContact.sweep_capsule(Vector3(0.1, 1.0, 0.0), Vector3(0.1, 1.0, 1.0), BASE, HEIGHT, RADIUS)
	assert_float(fraction).is_equal(0.0)


func test_deflect_reflects_with_soft_body_losses() -> void:
	var ball := BallState.new(Vector3(0.0, 1.0, -(RADIUS + R)), Vector3(0.0, 2.0, 10.0), Vector3(100.0, 0.0, 0.0))
	BodyContact.deflect(ball, BASE, HEIGHT, RADIUS)
	assert_float(ball.vel.z).is_equal_approx(-10.0 * CourtConstants.BODY_COR, 0.00001)
	assert_float(ball.vel.y).is_equal_approx(2.0 * CourtConstants.BODY_TANGENTIAL_RETENTION, 0.00001)
	assert_float(ball.spin.x).is_equal_approx(100.0 * CourtConstants.BODY_SPIN_RETENTION, 0.00001)


func test_deflect_pushes_overlapping_ball_to_surface() -> void:
	var ball := BallState.new(Vector3(0.0, 1.0, -0.1), Vector3(0.0, 0.0, 10.0))
	BodyContact.deflect(ball, BASE, HEIGHT, RADIUS)
	assert_float(ball.pos.z).is_equal_approx(-(RADIUS + R), 0.001)
	assert_bool(ball.vel.z < 0.0).is_true()
	
	var fraction := BodyContact.sweep_capsule(ball.pos, ball.pos + ball.vel * CourtConstants.FIXED_DT, BASE, HEIGHT, RADIUS)
	assert_float(fraction).is_equal(-1.0)

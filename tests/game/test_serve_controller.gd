class_name TestServeController
extends GdUnitTestSuite



const TOWARD_NET := Vector3.FORWARD
const BASELINE := -CourtConstants.HALF_COURT_LENGTH


func _controller() -> ServeController:
	return ServeController.new(-1.0)


func test_toss_starts_above_the_hand_and_rises() -> void:
	var serve := _controller()
	var ball := serve.toss(Vector3(0.0, 1.2, BASELINE), Vector3.BACK)
	assert_bool(ball.vel.y > 0.0).is_true()
	assert_bool(ball.pos.y >= ServeController.TOSS_RELEASE_HEIGHT).is_true()
	assert_int(serve.phase).is_equal(ServeController.Phase.TOSSED)




func test_toss_hangs_long_enough_to_be_struck() -> void:
	var serve := _controller()
	var ball := serve.toss(Vector3(0.0, 1.2, BASELINE), Vector3.BACK)
	var court := CourtGeometry.new()
	var airborne_ticks: int = 0
	var peak: float = ball.pos.y
	while airborne_ticks < 600 and not serve.toss_was_missed(ball):
		BallSim.step(ball, CourtConstants.FIXED_DT, court)
		peak = maxf(peak, ball.pos.y)
		airborne_ticks += 1
	var hang_time: float = float(airborne_ticks) * CourtConstants.FIXED_DT
	assert_bool(hang_time > 0.6).is_true()
	assert_bool(peak > 2.4).is_true()


func test_unstruck_toss_is_eventually_abandoned() -> void:
	var serve := _controller()
	var ball := serve.toss(Vector3(0.0, 1.2, BASELINE), Vector3.BACK)
	var court := CourtGeometry.new()
	for tick in range(600):
		BallSim.step(ball, CourtConstants.FIXED_DT, court)
		if serve.toss_was_missed(ball):
			return
	fail("a tossed ball that is never struck must come back down and be abandoned")


func test_serving_from_behind_the_baseline_is_legal() -> void:
	var serve := _controller()
	serve.register_strike(Vector3(0.0, 0.0, BASELINE - 0.5))
	assert_bool(serve.foot_faulted).is_false()


func test_stepping_over_the_baseline_before_contact_is_a_foot_fault() -> void:
	var serve := _controller()
	serve.register_strike(Vector3(0.0, 0.0, BASELINE + 0.5))
	assert_bool(serve.foot_faulted).is_true()




func test_standing_on_the_line_is_not_a_foot_fault() -> void:
	var serve := _controller()
	serve.register_strike(Vector3(0.0, 0.0, BASELINE - 0.01))
	assert_bool(serve.foot_faulted).is_false()




func test_foot_fault_is_judged_correctly_from_the_far_end() -> void:
	var serve := ServeController.new(1.0)
	var far_baseline: float = CourtConstants.HALF_COURT_LENGTH
	serve.register_strike(Vector3(0.0, 0.0, far_baseline + 0.5))
	assert_bool(serve.foot_faulted).is_false()
	serve.register_strike(Vector3(0.0, 0.0, far_baseline - 0.5))
	assert_bool(serve.foot_faulted).is_true()


func test_reset_clears_a_previous_foot_fault() -> void:
	var serve := _controller()
	serve.register_strike(Vector3(0.0, 0.0, BASELINE + 0.5))
	serve.reset()
	assert_bool(serve.foot_faulted).is_false()
	assert_int(serve.phase).is_equal(ServeController.Phase.READY)

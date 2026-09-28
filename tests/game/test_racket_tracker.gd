class_name TestRacketTracker
extends GdUnitTestSuite




const TICK := CourtConstants.FIXED_DT





func _racket_in_tree() -> Node3D:
	var racket: Node3D = auto_free(Node3D.new())
	add_child(racket)
	return racket


func _tracker_on(racket: Node3D) -> RacketTracker:
	var tracker: RacketTracker = auto_free(RacketTracker.new())
	add_child(tracker)
	tracker.set_racket(racket)
	return tracker


func test_steady_motion_reports_the_true_speed() -> void:
	var racket := _racket_in_tree()
	var tracker := _tracker_on(racket)
	var speed := 12.0
	for tick in range(24):
		racket.position = Vector3(0.0, 0.0, -speed * TICK * float(tick))
		tracker.sample(tick)
	assert_float(tracker.current_pose().linear_velocity.length()).is_equal_approx(speed, 0.5)






func test_velocity_survives_repeated_tracking_frames() -> void:
	var racket := _racket_in_tree()
	var tracker := _tracker_on(racket)
	var speed := 14.0
	var tracked_position := Vector3.ZERO
	for tick in range(30):
		
		
		if tick % 2 == 0:
			tracked_position = Vector3(0.0, 0.0, -speed * TICK * float(tick))
		racket.position = tracked_position
		tracker.sample(tick)
	assert_float(tracker.current_pose().linear_velocity.length()).is_equal_approx(speed, 1.5)


func test_stale_tick_does_not_report_a_dead_racket() -> void:
	var racket := _racket_in_tree()
	var tracker := _tracker_on(racket)
	var speed := 14.0
	var tracked_position := Vector3.ZERO
	var slowest := INF
	for tick in range(30):
		if tick % 3 != 0:
			tracked_position = Vector3(0.0, 0.0, -speed * TICK * float(tick))
		racket.position = tracked_position
		tracker.sample(tick)
		if tick > 8:
			slowest = minf(slowest, tracker.current_pose().linear_velocity.length())
	assert_bool(slowest > speed * 0.5).is_true()


func test_stationary_racket_has_no_velocity() -> void:
	var racket := _racket_in_tree()
	var tracker := _tracker_on(racket)
	for tick in range(20):
		tracker.sample(tick)
	assert_float(tracker.current_pose().linear_velocity.length()).is_equal_approx(0.0, 0.001)


func test_first_tick_is_usable_and_at_rest() -> void:
	var racket := _racket_in_tree()
	var tracker := _tracker_on(racket)
	tracker.sample(0)
	assert_bool(tracker.has_pose()).is_true()
	assert_float(tracker.current_pose().linear_velocity.length()).is_equal_approx(0.0, 0.001)




func test_reported_pose_basis_is_orthonormal() -> void:
	var racket := _racket_in_tree()
	racket.rotation = Vector3(0.6, -1.2, 0.35)
	var tracker := _tracker_on(racket)
	tracker.sample(0)
	var pose := tracker.current_pose()
	assert_float(pose.bed_normal.length()).is_equal_approx(1.0, 0.0001)
	assert_float(pose.bed_up.length()).is_equal_approx(1.0, 0.0001)
	assert_float(pose.bed_normal.dot(pose.bed_up)).is_equal_approx(0.0, 0.0001)
	assert_float(pose.bed_right().dot(pose.bed_normal)).is_equal_approx(0.0, 0.0001)





func test_swinging_racket_can_actually_strike_a_ball() -> void:
	var racket := _racket_in_tree()
	
	racket.rotation = Vector3(0.0, PI, 0.0)
	var tracker := _tracker_on(racket)
	for tick in range(12):
		racket.position = Vector3(0.0, 1.0, -10.0 + 14.0 * TICK * float(tick))
		tracker.sample(tick)
	var strike_z: float = racket.position.z
	var contact := RacketSwing.solve_contact(
		Vector3(0.0, 1.0, strike_z + 0.08),
		Vector3(0.0, 1.0, strike_z - 0.08),
		tracker.previous_pose(),
		tracker.current_pose()
	)
	assert_bool(contact.occurred()).is_true()
	var swing := RacketSwing.to_swing_params(contact, Vector3.BACK)
	assert_bool(swing.power > 0.5).is_true()




func test_velocity_decays_to_zero_when_tracking_stops() -> void:
	var racket := _racket_in_tree()
	var tracker := _tracker_on(racket)
	for tick in range(12):
		racket.position = Vector3(0.0, 0.0, -14.0 * TICK * float(tick))
		tracker.sample(tick)
	assert_bool(tracker.current_pose().linear_velocity.length() > 10.0).is_true()
	for tick in range(12, 40):
		tracker.sample(tick)
	assert_float(tracker.current_pose().linear_velocity.length()).is_equal_approx(0.0, 0.001)

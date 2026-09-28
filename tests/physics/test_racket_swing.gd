class_name TestRacketSwing
extends GdUnitTestSuite




const TOWARD_NET := Vector3.BACK




func _swing_through(
	centre: Vector3, normal: Vector3, velocity: Vector3, up: Vector3 = Vector3.UP
) -> Array[RacketPose]:
	var half_step: Vector3 = velocity * CourtConstants.FIXED_DT * 0.5
	var poses: Array[RacketPose] = [
		RacketPose.new(centre - half_step, normal, up, velocity, 0),
		RacketPose.new(centre + half_step, normal, up, velocity, 1),
	]
	return poses


func test_ball_through_the_middle_of_the_bed_is_a_sweet_spot_hit() -> void:
	var poses := _swing_through(Vector3(0.0, 1.0, -10.0), TOWARD_NET, Vector3(0.0, 0.0, -14.0))
	var contact := RacketSwing.solve_contact(
		Vector3(0.0, 1.0, -9.90), Vector3(0.0, 1.0, -10.10), poses[0], poses[1]
	)
	assert_int(contact.region).is_equal(SwingContact.Region.SWEET_SPOT)


func test_ball_past_the_edge_of_the_frame_is_a_whiff() -> void:
	var poses := _swing_through(Vector3(0.0, 1.0, -10.0), TOWARD_NET, Vector3(0.0, 0.0, -14.0))
	var contact := RacketSwing.solve_contact(
		Vector3(0.60, 1.0, -9.90), Vector3(0.60, 1.0, -10.10), poses[0], poses[1]
	)
	assert_bool(contact.occurred()).is_false()


func test_ball_on_the_hoop_is_a_frame_shank() -> void:
	var edge: float = RacketSwing.STRING_BED_HALF_WIDTH * 1.08
	var poses := _swing_through(Vector3(0.0, 1.0, -10.0), TOWARD_NET, Vector3(0.0, 0.0, -14.0))
	var contact := RacketSwing.solve_contact(
		Vector3(edge, 1.0, -9.90), Vector3(edge, 1.0, -10.10), poses[0], poses[1]
	)
	assert_int(contact.region).is_equal(SwingContact.Region.FRAME)




func test_fast_ball_does_not_tunnel_through_the_bed() -> void:
	var poses := _swing_through(Vector3(0.0, 1.0, -10.0), TOWARD_NET, Vector3(0.0, 0.0, -14.0))
	var travel: float = 40.0 * CourtConstants.FIXED_DT
	var contact := RacketSwing.solve_contact(
		Vector3(0.0, 1.0, -10.0 + travel * 0.5),
		Vector3(0.0, 1.0, -10.0 - travel * 0.5),
		poses[0],
		poses[1]
	)
	assert_bool(contact.occurred()).is_true()


func test_frame_shank_spends_the_whole_timing_window() -> void:
	var edge: float = RacketSwing.STRING_BED_HALF_WIDTH * 1.08
	var poses := _swing_through(Vector3(0.0, 1.0, -10.0), TOWARD_NET, Vector3(0.0, 0.0, -14.0))
	var contact := RacketSwing.solve_contact(
		Vector3(edge, 1.0, -9.90), Vector3(edge, 1.0, -10.10), poses[0], poses[1]
	)
	var swing := RacketSwing.to_swing_params(contact, TOWARD_NET)
	assert_float(swing.timing_error_ms).is_equal_approx(CourtConstants.RACKET_TIMING_WINDOW_MS, 0.001)


func test_centred_hit_has_no_timing_error() -> void:
	var poses := _swing_through(Vector3(0.0, 1.0, -10.0), TOWARD_NET, Vector3(0.0, 0.0, -14.0))
	var contact := RacketSwing.solve_contact(
		Vector3(0.0, 1.0, -9.90), Vector3(0.0, 1.0, -10.10), poses[0], poses[1]
	)
	var swing := RacketSwing.to_swing_params(contact, TOWARD_NET)
	assert_float(swing.timing_error_ms).is_equal_approx(0.0, 0.001)



func test_outer_string_contact_costs_part_of_the_timing_window() -> void:
	var offset: float = RacketSwing.STRING_BED_HALF_WIDTH * 0.85
	var poses := _swing_through(Vector3(0.0, 1.0, -10.0), TOWARD_NET, Vector3(0.0, 0.0, -14.0))
	var contact := RacketSwing.solve_contact(
		Vector3(offset, 1.0, -9.90), Vector3(offset, 1.0, -10.10), poses[0], poses[1]
	)
	assert_int(contact.region).is_equal(SwingContact.Region.OUTER_STRINGS)
	var swing := RacketSwing.to_swing_params(contact, TOWARD_NET)
	assert_bool(
		swing.timing_error_ms > 0.0
		and swing.timing_error_ms < CourtConstants.RACKET_TIMING_WINDOW_MS
	).is_true()


func test_faster_head_speed_produces_more_power() -> void:
	var slow_poses := _swing_through(Vector3(0.0, 1.0, -10.0), TOWARD_NET, Vector3(0.0, 0.0, -5.0))
	var fast_poses := _swing_through(Vector3(0.0, 1.0, -10.0), TOWARD_NET, Vector3(0.0, 0.0, -17.0))
	var slow := RacketSwing.to_swing_params(
		RacketSwing.solve_contact(
			Vector3(0.0, 1.0, -9.90), Vector3(0.0, 1.0, -10.10), slow_poses[0], slow_poses[1]
		),
		TOWARD_NET
	)
	var fast := RacketSwing.to_swing_params(
		RacketSwing.solve_contact(
			Vector3(0.0, 1.0, -9.90), Vector3(0.0, 1.0, -10.10), fast_poses[0], fast_poses[1]
		),
		TOWARD_NET
	)
	assert_bool(fast.power > slow.power).is_true()


func test_full_swing_reaches_maximum_power() -> void:
	var poses := _swing_through(
		Vector3(0.0, 1.0, -10.0), TOWARD_NET, TOWARD_NET * RacketSwing.REFERENCE_HEAD_SPEED
	)
	var swing := RacketSwing.to_swing_params(
		RacketSwing.solve_contact(
			Vector3(0.0, 1.0, -9.90), Vector3(0.0, 1.0, -10.10), poses[0], poses[1]
		),
		TOWARD_NET
	)
	assert_float(swing.power).is_equal_approx(1.0, 0.001)



func test_rising_swing_path_is_read_as_topspin() -> void:
	var poses := _swing_through(
		Vector3(0.0, 0.9, -10.0), TOWARD_NET, Vector3(0.0, 6.0, -12.0)
	)
	var swing := RacketSwing.to_swing_params(
		RacketSwing.solve_contact(
			Vector3(0.0, 0.9, -9.90), Vector3(0.0, 0.9, -10.10), poses[0], poses[1]
		),
		TOWARD_NET
	)
	assert_int(swing.type).is_equal(SwingParams.ShotType.TOPSPIN)



func test_falling_open_faced_swing_is_read_as_slice() -> void:
	var open_face: Vector3 = Vector3(0.0, 0.34, -1.0).normalized()
	var poses := _swing_through(
		Vector3(0.0, 1.0, -10.0), open_face, Vector3(0.0, -5.0, -11.0)
	)
	var swing := RacketSwing.to_swing_params(
		RacketSwing.solve_contact(
			Vector3(0.0, 1.0, -9.90), Vector3(0.0, 1.0, -10.10), poses[0], poses[1]
		),
		TOWARD_NET
	)
	assert_int(swing.type).is_equal(SwingParams.ShotType.SLICE)


func test_steeply_open_face_at_low_speed_is_read_as_a_lob() -> void:
	var open_face: Vector3 = Vector3(0.0, 0.75, -1.0).normalized()
	var poses := _swing_through(Vector3(0.0, 1.0, -10.0), open_face, Vector3(0.0, 1.0, -7.0))
	var swing := RacketSwing.to_swing_params(
		RacketSwing.solve_contact(
			Vector3(0.0, 1.0, -9.90), Vector3(0.0, 1.0, -10.10), poses[0], poses[1]
		),
		TOWARD_NET
	)
	assert_int(swing.type).is_equal(SwingParams.ShotType.LOB)



func test_ball_leaves_along_the_direction_the_face_points() -> void:
	var angled: Vector3 = Vector3(-0.45, 0.0, -1.0).normalized()
	var poses := _swing_through(Vector3(0.0, 1.0, -10.0), angled, angled * 14.0)
	var contact := RacketSwing.solve_contact(
		Vector3(0.0, 1.0, -9.90), Vector3(0.0, 1.0, -10.10), poses[0], poses[1]
	)
	var swing := RacketSwing.to_swing_params(contact, TOWARD_NET)
	assert_bool(swing.player_facing.x < 0.0).is_true()
	var result := RacketContact.hit(BallState.new(), swing)
	assert_bool(result.vel.x < 0.0).is_true()


func test_contact_height_is_taken_from_where_the_ball_was_actually_met() -> void:
	var poses := _swing_through(Vector3(0.0, 1.85, -10.0), TOWARD_NET, Vector3(0.0, 0.0, -14.0))
	var swing := RacketSwing.to_swing_params(
		RacketSwing.solve_contact(
			Vector3(0.0, 1.85, -9.90), Vector3(0.0, 1.85, -10.10), poses[0], poses[1]
		),
		TOWARD_NET
	)
	assert_float(swing.contact_height).is_equal_approx(1.85, 0.01)




func test_identical_poses_produce_an_identical_shot() -> void:
	var poses := _swing_through(Vector3(0.05, 1.1, -10.0), TOWARD_NET, Vector3(1.0, 4.0, -13.0))
	var first := RacketSwing.to_swing_params(
		RacketSwing.solve_contact(
			Vector3(0.05, 1.1, -9.90), Vector3(0.05, 1.1, -10.10), poses[0], poses[1]
		),
		TOWARD_NET
	)
	var second := RacketSwing.to_swing_params(
		RacketSwing.solve_contact(
			Vector3(0.05, 1.1, -9.90), Vector3(0.05, 1.1, -10.10), poses[0], poses[1]
		),
		TOWARD_NET
	)
	var ball := BallState.new(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, 7)
	assert_vector(RacketContact.hit(ball, first).vel).is_equal(
		RacketContact.hit(ball, second).vel
	)




func test_string_bed_matches_the_racket_that_is_actually_drawn() -> void:
	var beam: float = CourtVisualConstants.RACKET_BEAM_WIDTH
	assert_float(RacketSwing.STRING_BED_HALF_WIDTH).is_equal_approx(
		CourtVisualConstants.RACKET_HEAD_OUTER_HALF_WIDTH - beam, 0.0005
	)
	assert_float(RacketSwing.STRING_BED_HALF_HEIGHT).is_equal_approx(
		CourtVisualConstants.RACKET_HEAD_OUTER_HALF_HEIGHT - beam, 0.0005
	)

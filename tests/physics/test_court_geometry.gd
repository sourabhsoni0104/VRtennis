class_name TestCourtGeometry
extends GdUnitTestSuite


func test_singles_half_width() -> void:
	assert_float(CourtGeometry.new().half_width()).is_equal(CourtConstants.SINGLES_HALF_WIDTH)


func test_doubles_half_width() -> void:
	var court := CourtGeometry.new(CourtGeometry.Surface.HARD, true)
	assert_float(court.half_width()).is_equal(CourtConstants.DOUBLES_HALF_WIDTH)


func test_net_is_lowest_at_centre() -> void:
	assert_float(CourtGeometry.new().net_height(0.0)).is_equal_approx(0.914, 0.0001)


func test_net_reaches_post_height() -> void:
	assert_float(CourtGeometry.new().net_height(6.4)).is_equal_approx(1.07, 0.0001)


func test_net_does_not_extend_beyond_posts() -> void:
	assert_float(CourtGeometry.new().net_height(6.5)).is_equal(0.0)


func test_ball_centre_inside_baseline_is_in() -> void:
	assert_bool(CourtGeometry.new().is_landing_in_bounds(Vector3(0.0, 0.0, 11.8))).is_true()


func test_ball_footprint_touching_baseline_is_in() -> void:
	var z := CourtConstants.HALF_COURT_LENGTH + CourtConstants.BALL_RADIUS
	assert_bool(CourtGeometry.new().is_landing_in_bounds(Vector3(0.0, 0.0, z))).is_true()


func test_ball_beyond_baseline_and_radius_is_out() -> void:
	var z := CourtConstants.HALF_COURT_LENGTH + CourtConstants.BALL_RADIUS + 0.001
	assert_bool(CourtGeometry.new().is_landing_in_bounds(Vector3(0.0, 0.0, z))).is_false()


func test_ball_outside_both_court_edges_must_touch_corner() -> void:
	var offset := CourtConstants.BALL_RADIUS * 0.8
	var point := Vector3(
		CourtConstants.SINGLES_HALF_WIDTH + offset,
		0.0,
		CourtConstants.HALF_COURT_LENGTH + offset
	)
	assert_bool(CourtGeometry.new().is_landing_in_bounds(point)).is_false()


func test_doubles_alley_is_out_in_singles() -> void:
	assert_bool(CourtGeometry.new().is_landing_in_bounds(Vector3(5.0, 0.0, 0.0))).is_false()


func test_doubles_alley_is_in_for_doubles() -> void:
	var court := CourtGeometry.new(CourtGeometry.Surface.HARD, true)
	assert_bool(court.is_landing_in_bounds(Vector3(5.0, 0.0, 0.0))).is_true()


func test_service_zone_identifies_end_and_side() -> void:
	var zone := String(CourtGeometry.new().landing_zone(Vector3(2.0, 0.0, 4.0)))
	assert_str(zone).is_equal("host_service_right")

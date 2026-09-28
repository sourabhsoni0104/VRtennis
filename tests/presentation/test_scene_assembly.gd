class_name TestSceneAssembly
extends GdUnitTestSuite







func _built(node: Node3D) -> Node3D:
	add_child(auto_free(node))
	return node


func _surface_aabb(root: Node3D) -> AABB:
	var bounds := AABB()
	var found := false
	for child in root.get_children():
		if child is MeshInstance3D:
			var mesh_aabb: AABB = (child as MeshInstance3D).get_aabb()
			mesh_aabb.position += (child as Node3D).position
			bounds = mesh_aabb if not found else bounds.merge(mesh_aabb)
			found = true
	return bounds




func test_court_surface_top_is_the_physics_ground_plane() -> void:
	var court: Node3D = _built(CourtSurface.new())
	var bounds := _surface_aabb(court)
	assert_float(bounds.position.y + bounds.size.y).is_equal_approx(0.0, 0.001)




func test_court_extends_well_past_the_lines() -> void:
	var court: Node3D = _built(CourtSurface.new())
	var bounds := _surface_aabb(court)
	assert_bool(bounds.size.x >= CourtConstants.DOUBLES_HALF_WIDTH * 2.0 + 6.0).is_true()
	assert_bool(bounds.size.z >= CourtConstants.HALF_COURT_LENGTH * 2.0 + 10.0).is_true()




func test_player_standing_position_is_on_the_court() -> void:
	var court: Node3D = _built(CourtSurface.new())
	var bounds := _surface_aabb(court)
	var standing := Vector3(0.0, 0.0, -13.0)
	assert_bool(absf(standing.z) <= bounds.position.z + bounds.size.z).is_true()
	assert_bool(absf(standing.z) <= CourtVisualConstants.APRON_HALF_LENGTH).is_true()





func test_rendered_net_top_matches_the_net_the_ball_collides_with() -> void:
	var net: Node3D = _built(TennisNet.new())
	var geometry := CourtGeometry.new()
	var tape: MeshInstance3D = null
	for child in net.get_children():
		if child is MeshInstance3D and (child as Node).name == "Webbing":
			tape = child as MeshInstance3D
	assert_object(tape).is_not_null()

	var faces: PackedVector3Array = tape.mesh.get_faces()
	var worst: float = 0.0
	for vertex in faces:
		
		var expected: float = geometry.net_height(vertex.x)
		if absf(vertex.y - expected) < 0.02:
			worst = maxf(worst, absf(vertex.y - expected))
	assert_float(worst).is_less(0.001)


func test_net_reaches_the_regulation_heights() -> void:
	var geometry := CourtGeometry.new()
	assert_float(geometry.net_height(0.0)).is_equal_approx(CourtConstants.NET_CENTRE_HEIGHT, 0.0001)
	assert_float(geometry.net_height(CourtConstants.NET_POST_X)).is_equal_approx(
		CourtConstants.NET_POST_HEIGHT, 0.0001
	)




func test_ball_is_rendered_at_its_real_radius() -> void:
	var ball: TennisBall = _built(TennisBall.new()) as TennisBall
	var felt: MeshInstance3D = ball.get_node("Felt")
	assert_vector(felt.scale).is_equal(Vector3.ONE)
	assert_float(felt.get_aabb().size.x).is_equal_approx(CourtConstants.BALL_RADIUS * 2.0, 0.001)




func test_racket_is_a_real_size() -> void:
	var racket: Node3D = _built(TennisRacket.new())
	var bounds := _surface_aabb(racket)
	var longest: float = maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
	assert_float(longest).is_equal_approx(CourtVisualConstants.RACKET_LENGTH, 0.015)
	assert_bool(longest < 0.813).is_true()


func test_racket_visibly_flexes_after_impact_then_recovers() -> void:
	var racket: TennisRacket = _built(TennisRacket.new()) as TennisRacket
	var mesh: MeshInstance3D = racket.get_node("RacketMesh")
	racket.play_impact_flex(20.0)
	racket._process(TennisRacket.IMPACT_FLEX_SECONDS * 0.5)
	assert_bool(absf(mesh.rotation.x) > 0.01).is_true()
	racket._process(TennisRacket.IMPACT_FLEX_SECONDS * 0.5)
	assert_float(mesh.rotation.x).is_equal_approx(0.0, 0.0001)





func test_contact_solver_bed_matches_the_drawn_racket() -> void:
	var beam: float = CourtVisualConstants.RACKET_BEAM_WIDTH
	assert_float(RacketSwing.STRING_BED_HALF_WIDTH).is_equal_approx(
		CourtVisualConstants.RACKET_HEAD_OUTER_HALF_WIDTH - beam, 0.0005
	)
	assert_float(RacketSwing.STRING_BED_HALF_HEIGHT).is_equal_approx(
		CourtVisualConstants.RACKET_HEAD_OUTER_HALF_HEIGHT - beam, 0.0005
	)

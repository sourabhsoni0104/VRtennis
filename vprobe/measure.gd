extends SceneTree

func _vbounds(m: Mesh) -> AABB:
	var f: PackedVector3Array = m.get_faces()
	var b := AABB(f[0], Vector3.ZERO)
	for v in f:
		b = b.expand(v)
	return b

func _init() -> void:
	print("=== RACKET (measured from raw vertex data) ===")
	var r := TennisRacket.new()
	get_root().add_child(r)
	var mi: MeshInstance3D = r.get_node("RacketMesh")
	var mesh: ArrayMesh = mi.mesh
	print("surfaces=", mesh.get_surface_count())
	var whole := _vbounds(mesh)
	print("whole AABB pos=", whole.position, " size=", whole.size)
	print("  overall length (y) = %.4f" % whole.size.y)
	print("  width (x)          = %.4f" % whole.size.x)
	print("  depth (z)          = %.4f" % whole.size.z)
	
	for i in range(mesh.get_surface_count()):
		var arrs := mesh.surface_get_arrays(i)
		var pv: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		var b := AABB(pv[0], Vector3.ZERO)
		for v in pv: b = b.expand(v)
		print("  surf %d %-10s pos=%s size=%s" % [i, mesh.surface_get_name(i), b.position, b.size])
	
	var hb := AABB()
	var first := true
	for i in [0,1]:
		var arrs := mesh.surface_get_arrays(i)
		var pv: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		for v in pv:
			if v.y > 0.30:  
				if first: hb = AABB(v, Vector3.ZERO); first = false
				else: hb = hb.expand(v)
	print("  HEAD outer (y>0.30): width_x=%.4f height_y=%.4f" % [hb.size.x, hb.size.y])
	print("  string_bed_centre=", r.string_bed_centre(), " normal=", r.string_bed_normal())
	print("  get_aabb()=", mi.get_aabb())
	r.queue_free()

	print("\n=== NET top edge vs CourtGeometry.net_height ===")
	var net := TennisNet.new()
	get_root().add_child(net)
	var geom := CourtGeometry.new()
	for child in net.get_children():
		if child is MeshInstance3D:
			var nm: String = child.name
			var m: ArrayMesh = (child as MeshInstance3D).mesh
			var arrs := m.surface_get_arrays(0)
			var pv: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
			var top := {}
			for v in pv:
				var k := snappedf(v.x, 0.0001)
				if not top.has(k) or v.y > top[k]: top[k] = v.y
			var worst := 0.0
			var worst_x := 0.0
			var n := 0
			for k in top:
				var exp_h: float = geom.net_height(k)
				var e: float = absf(top[k] - exp_h)
				n += 1
				if e > worst: worst = e; worst_x = k
			print("  %-14s cols=%d worst_top_err=%.6f m at x=%.3f" % [nm, n, worst, worst_x])
	net.queue_free()

	print("\n=== COURT SURFACE ===")
	var cs := CourtSurface.new()
	get_root().add_child(cs)
	var slab: MeshInstance3D = cs.get_node("Slab")
	var sb := _vbounds(slab.mesh)
	print("  slab vertex AABB pos=", sb.position, " size=", sb.size)
	print("  TOP Y = %.6f" % (sb.position.y + sb.size.y))
	print("  half_x=%.4f half_z=%.4f" % [sb.size.x*0.5, sb.size.z*0.5])
	var body: StaticBody3D = cs.static_body()
	var shp: CollisionShape3D = body.get_node("SlabShape")
	var box: BoxShape3D = shp.shape
	print("  collider size=", box.size, " pos=", shp.position, " top=", shp.position.y + box.size.y*0.5)
	print("  collider half_z=%.4f ; player |z|=%.4f -> on apron: %s" % [box.size.z*0.5, CourtConstants.HALF_COURT_LENGTH+0.9, str(box.size.z*0.5 >= CourtConstants.HALF_COURT_LENGTH+0.9)])
	print("  APRON_HALF_LENGTH=", CourtVisualConstants.APRON_HALF_LENGTH, " APRON_HALF_WIDTH=", CourtVisualConstants.APRON_HALF_WIDTH)
	print("  layer=", body.collision_layer, " mask=", body.collision_mask)
	cs.queue_free()
	quit()

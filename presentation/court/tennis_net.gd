class_name TennisNet
extends Node3D
















const SPAN_SEGMENTS: int = 64


const POST_BASE_HEIGHT: float = 0.030
const POST_BASE_RADIUS_SCALE: float = 1.40
const POST_CAP_HEIGHT: float = 0.022
const POST_CAP_RADIUS_SCALE: float = 1.16
const WINDER_RADIUS: float = 0.024
const WINDER_LENGTH: float = 0.055
const WINDER_DROP: float = 0.120
const ANCHOR_RADIUS: float = 0.012
const ANCHOR_LENGTH: float = 0.050
const ANCHOR_DROP: float = 0.028
const FITTING_SIDES: int = 8




const TAPE_PROFILE: Array[Vector2] = [
	Vector2(-0.55, 0.00),
	Vector2(-1.00, -0.22),
	Vector2(-0.85, -1.00),
	Vector2(0.85, -1.00),
	Vector2(1.00, -0.22),
	Vector2(0.55, 0.00),
]

var _geometry: CourtGeometry


func _ready() -> void:
	build()




func build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_geometry = CourtGeometry.new()
	_build_webbing()
	_build_tape()
	_build_centre_strap()
	_build_post_hardware()






func _build_webbing() -> void:
	var half_span: float = CourtConstants.NET_POST_X
	var tiling: Vector2 = NetMeshTexture.tiling_for_panel(
		half_span * 2.0,
		CourtConstants.NET_POST_HEIGHT
	)
	
	
	
	var tile: float = CourtConstants.NET_POST_HEIGHT / tiling.y
	var half_thickness: float = CourtVisualConstants.NET_MESH_THICKNESS * 0.5

	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	var facings: PackedFloat32Array = PackedFloat32Array([-1.0, 1.0])
	for facing in facings:
		var z: float = facing * half_thickness
		var normal := Vector3(0.0, 0.0, facing)
		var base: int = vertices.size()
		for column in range(SPAN_SEGMENTS + 1):
			var ratio: float = float(column) / float(SPAN_SEGMENTS)
			var x: float = lerpf(-half_span, half_span, ratio)
			var height: float = _geometry.net_height(x)
			vertices.push_back(Vector3(x, height, z))
			normals.push_back(normal)
			uvs.push_back(Vector2(tiling.x * ratio, 0.0))
			vertices.push_back(Vector3(x, 0.0, z))
			normals.push_back(normal)
			uvs.push_back(Vector2(tiling.x * ratio, height / tile))
		for column in range(SPAN_SEGMENTS):
			var top_left: int = base + column * 2
			var bottom_left: int = top_left + 1
			var top_right: int = top_left + 2
			var bottom_right: int = top_left + 3
			if facing < 0.0:
				indices.append_array([top_left, bottom_left, top_right])
				indices.append_array([bottom_left, bottom_right, top_right])
			else:
				indices.append_array([top_left, top_right, bottom_left])
				indices.append_array([bottom_left, top_right, bottom_right])

	var material: StandardMaterial3D = CourtMaterials.fine_mesh(
		NetMeshTexture.create_texture(),
		CourtMaterials.NET_CORD_BLACK,
		0.85
	)
	var instance: MeshInstance3D = _add_surface(
		"Webbing",
		vertices,
		normals,
		uvs,
		indices,
		material
	)
	
	
	
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF



func _build_tape() -> void:
	var half_span: float = CourtConstants.NET_POST_X
	var half_thickness: float = CourtVisualConstants.NET_TAPE_THICKNESS * 0.5
	var depth: float = CourtVisualConstants.NET_TAPE_DEPTH

	var profile := PackedVector2Array()
	for point in TAPE_PROFILE:
		profile.push_back(Vector2(point.x * half_thickness, point.y * depth))

	var centres := PackedVector3Array()
	for column in range(SPAN_SEGMENTS + 1):
		var ratio: float = float(column) / float(SPAN_SEGMENTS)
		var x: float = lerpf(-half_span, half_span, ratio)
		centres.push_back(Vector3(x, _geometry.net_height(x), 0.0))

	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	_sweep_profile(vertices, normals, uvs, indices, profile, centres)
	_add_surface("TopTape", vertices, normals, uvs, indices, CourtMaterials.net_tape())





func _build_centre_strap() -> void:
	var height: float = _geometry.net_height(0.0)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(
		CourtVisualConstants.CENTRE_STRAP_WIDTH,
		height,
		CourtVisualConstants.NET_MESH_THICKNESS
			+ 2.0 * CourtVisualConstants.CENTRE_STRAP_THICKNESS
	)
	var instance := MeshInstance3D.new()
	instance.name = "CentreStrap"
	instance.mesh = mesh
	instance.material_override = CourtMaterials.net_tape()
	instance.position = Vector3(0.0, height * 0.5, 0.0)
	add_child(instance)




func _build_post_hardware() -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	var radius: float = CourtConstants.NET_POST_RADIUS
	var sides: int = CourtVisualConstants.POST_SIDES
	var total_height: float = CourtConstants.NET_POST_HEIGHT

	var signs: PackedFloat32Array = PackedFloat32Array([-1.0, 1.0])
	for side in signs:
		var x: float = side * CourtConstants.NET_POST_X
		
		_append_cylinder(
			vertices, normals, uvs, indices,
			Vector3(x, 0.0, 0.0), Vector3.UP,
			radius * POST_BASE_RADIUS_SCALE, POST_BASE_HEIGHT, sides, true, true
		)
		
		_append_cylinder(
			vertices, normals, uvs, indices,
			Vector3(x, POST_BASE_HEIGHT, 0.0), Vector3.UP,
			radius,
			total_height - POST_BASE_HEIGHT - POST_CAP_HEIGHT,
			sides, false, false
		)
		
		_append_cylinder(
			vertices, normals, uvs, indices,
			Vector3(x, total_height - POST_CAP_HEIGHT, 0.0), Vector3.UP,
			radius * POST_CAP_RADIUS_SCALE, POST_CAP_HEIGHT, sides, true, true
		)
		
		_append_cylinder(
			vertices, normals, uvs, indices,
			Vector3(x + side * radius * 0.5, total_height - WINDER_DROP, 0.0),
			Vector3(side, 0.0, 0.0),
			WINDER_RADIUS, WINDER_LENGTH, FITTING_SIDES, true, true
		)
		
		_append_cylinder(
			vertices, normals, uvs, indices,
			Vector3(x - side * radius * 0.5, total_height - ANCHOR_DROP, 0.0),
			Vector3(-side, 0.0, 0.0),
			ANCHOR_RADIUS, ANCHOR_LENGTH, FITTING_SIDES, true, true
		)

	_add_surface(
		"PostHardware",
		vertices, normals, uvs, indices,
		CourtMaterials.painted_metal(CourtMaterials.POST_GREEN)
	)




func _sweep_profile(
	vertices: PackedVector3Array,
	normals: PackedVector3Array,
	uvs: PackedVector2Array,
	indices: PackedInt32Array,
	profile: PackedVector2Array,
	centres: PackedVector3Array
) -> void:
	var count: int = profile.size()
	var edge_normals := PackedVector2Array()
	for index in range(count):
		var edge: Vector2 = profile[(index + 1) % count] - profile[index]
		edge_normals.push_back(Vector2(edge.y, -edge.x).normalized())

	var base: int = vertices.size()
	for ring in range(centres.size()):
		var centre: Vector3 = centres[ring]
		for index in range(count):
			var point: Vector2 = profile[index]
			var smooth: Vector2 = (
				edge_normals[(index - 1 + count) % count] + edge_normals[index]
			).normalized()
			vertices.push_back(Vector3(centre.x, centre.y + point.y, point.x))
			normals.push_back(Vector3(0.0, smooth.y, smooth.x))
			uvs.push_back(Vector2(centre.x, float(index) / float(count)))

	for ring in range(centres.size() - 1):
		for index in range(count):
			var next: int = (index + 1) % count
			var a: int = base + ring * count + index
			var b: int = base + ring * count + next
			var c: int = base + (ring + 1) * count + index
			var d: int = base + (ring + 1) * count + next
			indices.append_array([a, c, b])
			indices.append_array([b, c, d])

	_append_profile_cap(vertices, normals, uvs, indices, profile, centres[0], -1.0)
	_append_profile_cap(
		vertices, normals, uvs, indices, profile, centres[centres.size() - 1], 1.0
	)


func _append_profile_cap(
	vertices: PackedVector3Array,
	normals: PackedVector3Array,
	uvs: PackedVector2Array,
	indices: PackedInt32Array,
	profile: PackedVector2Array,
	centre: Vector3,
	facing: float
) -> void:
	var count: int = profile.size()
	var normal := Vector3(facing, 0.0, 0.0)
	var middle := Vector2.ZERO
	for point in profile:
		middle += point
	middle /= float(count)

	var base: int = vertices.size()
	vertices.push_back(Vector3(centre.x, centre.y + middle.y, middle.x))
	normals.push_back(normal)
	uvs.push_back(Vector2(0.5, 0.5))
	for point in profile:
		vertices.push_back(Vector3(centre.x, centre.y + point.y, point.x))
		normals.push_back(normal)
		uvs.push_back(Vector2(0.5, 0.5))
	for index in range(count):
		var first: int = base + 1 + index
		var second: int = base + 1 + (index + 1) % count
		if facing < 0.0:
			indices.append_array([base, first, second])
		else:
			indices.append_array([base, second, first])




func _append_cylinder(
	vertices: PackedVector3Array,
	normals: PackedVector3Array,
	uvs: PackedVector2Array,
	indices: PackedInt32Array,
	origin: Vector3,
	axis: Vector3,
	radius: float,
	length: float,
	sides: int,
	cap_start: bool,
	cap_end: bool
) -> void:
	var forward: Vector3 = axis.normalized()
	var reference: Vector3 = Vector3.UP if absf(forward.y) < 0.9 else Vector3.RIGHT
	var right: Vector3 = forward.cross(reference).normalized()
	var up: Vector3 = right.cross(forward).normalized()

	var base: int = vertices.size()
	for step in range(sides + 1):
		var angle: float = TAU * float(step) / float(sides)
		var outward: Vector3 = right * cos(angle) + up * sin(angle)
		var ring_start: Vector3 = origin + outward * radius
		vertices.push_back(ring_start)
		normals.push_back(outward)
		uvs.push_back(Vector2(float(step) / float(sides), 0.0))
		vertices.push_back(ring_start + forward * length)
		normals.push_back(outward)
		uvs.push_back(Vector2(float(step) / float(sides), 1.0))

	for step in range(sides):
		var a: int = base + step * 2
		var b: int = a + 1
		var c: int = a + 2
		var d: int = a + 3
		indices.append_array([a, c, b])
		indices.append_array([b, c, d])

	if cap_start:
		_append_disc(
			vertices, normals, uvs, indices, origin, -forward, right, up, radius, sides
		)
	if cap_end:
		_append_disc(
			vertices, normals, uvs, indices,
			origin + forward * length, forward, right, up, radius, sides
		)


func _append_disc(
	vertices: PackedVector3Array,
	normals: PackedVector3Array,
	uvs: PackedVector2Array,
	indices: PackedInt32Array,
	centre: Vector3,
	normal: Vector3,
	right: Vector3,
	up: Vector3,
	radius: float,
	sides: int
) -> void:
	var base: int = vertices.size()
	vertices.push_back(centre)
	normals.push_back(normal)
	uvs.push_back(Vector2(0.5, 0.5))
	for step in range(sides):
		var angle: float = TAU * float(step) / float(sides)
		var outward: Vector3 = right * cos(angle) + up * sin(angle)
		vertices.push_back(centre + outward * radius)
		normals.push_back(normal)
		uvs.push_back(Vector2(0.5 + cos(angle) * 0.5, 0.5 + sin(angle) * 0.5))
	for step in range(sides):
		var first: int = base + 1 + step
		var second: int = base + 1 + (step + 1) % sides
		if normal.dot(right.cross(up)) > 0.0:
			indices.append_array([base, second, first])
		else:
			indices.append_array([base, first, second])


func _add_surface(
	node_name: String,
	vertices: PackedVector3Array,
	normals: PackedVector3Array,
	uvs: PackedVector2Array,
	indices: PackedInt32Array,
	material: Material
) -> MeshInstance3D:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)

	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	add_child(instance)
	return instance

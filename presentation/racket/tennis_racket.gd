class_name TennisRacket
extends Node3D




































const GRIP_ANCHOR_FROM_BUTT: float = 0.060



const SHOULDER_ATTACH_ANGLE: float = deg_to_rad(48.0)


const SHOULDER_SEGMENTS: int = 14
const SHAFT_SEGMENTS: int = 9




const GRIP_RINGS: int = 40
const GRIP_WRAPS: float = 10.0
const GRIP_LIP: float = 0.0007
const GRIP_BUTT_FLARE: float = 0.32
const GRIP_TAPER: float = 0.90



const GRIP_DEPTH_RATIO: float = 0.88




const ACCENT_BAND_SEGMENTS: int = 2

var _head_centre_y: float = 0.0
var _mesh_instance: MeshInstance3D = null
var _impact_flex_time: float = 0.0
var _impact_flex_peak: float = 0.0

const IMPACT_FLEX_SECONDS: float = 0.22


func _ready() -> void:
	_build()


func _process(delta: float) -> void:
	if _mesh_instance == null or _impact_flex_time <= 0.0:
		return
	_impact_flex_time = maxf(_impact_flex_time - delta, 0.0)
	var progress: float = 1.0 - _impact_flex_time / IMPACT_FLEX_SECONDS
	_mesh_instance.rotation.x = -sin(progress * PI) * _impact_flex_peak




func play_impact_flex(impact_speed: float) -> void:
	_impact_flex_time = IMPACT_FLEX_SECONDS
	_impact_flex_peak = deg_to_rad(clampf(impact_speed * 0.18, 2.0, 7.0))




func string_bed_centre() -> Vector3:
	if is_zero_approx(_head_centre_y):
		_head_centre_y = _compute_head_centre_y()
	return Vector3(0.0, _head_centre_y, 0.0)





func string_bed_normal() -> Vector3:
	return Vector3(0.0, 0.0, 1.0)


func _compute_head_centre_y() -> float:
	var butt_y: float = -GRIP_ANCHOR_FROM_BUTT
	return butt_y + CourtVisualConstants.RACKET_LENGTH - CourtVisualConstants.RACKET_HEAD_OUTER_HALF_HEIGHT


func _build() -> void:
	if _mesh_instance != null:
		return

	var butt_y: float = -GRIP_ANCHOR_FROM_BUTT
	_head_centre_y = _compute_head_centre_y()

	var beam_half_width: float = CourtVisualConstants.RACKET_BEAM_WIDTH * 0.5
	var beam_half_depth: float = CourtVisualConstants.RACKET_BEAM_DEPTH * 0.5

	
	
	var hoop_radius_x: float = CourtVisualConstants.RACKET_HEAD_OUTER_HALF_WIDTH - beam_half_width
	var hoop_radius_y: float = CourtVisualConstants.RACKET_HEAD_OUTER_HALF_HEIGHT - beam_half_width

	var grip_top_y: float = butt_y + CourtVisualConstants.RACKET_GRIP_LENGTH
	var hoop_inner_bottom_y: float = _head_centre_y - hoop_radius_y + beam_half_width
	var fork_y: float = hoop_inner_bottom_y - CourtVisualConstants.RACKET_THROAT_LENGTH

	var frame := _new_surface()
	var accent := _new_surface()
	var grip := _new_surface()
	var butt := _new_surface()
	var bed := _new_surface()

	_build_hoop(frame, accent, hoop_radius_x, hoop_radius_y, beam_half_width, beam_half_depth)
	_build_shoulders(frame, hoop_radius_x, hoop_radius_y, beam_half_width, beam_half_depth, fork_y)
	_build_shaft(frame, grip_top_y, fork_y)
	_build_grip(grip, butt, butt_y, grip_top_y)
	_build_string_bed(bed, hoop_radius_x, hoop_radius_y)

	var mesh := ArrayMesh.new()
	var frame_material := CourtMaterials.racket_frame(CourtMaterials.RACKET_GRAPHITE)
	var accent_material := CourtMaterials.racket_frame(CourtMaterials.RACKET_ACCENT)
	var bed_texture := RacketStringTexture.create(hoop_radius_x, hoop_radius_y)
	var bed_material := CourtMaterials.cut_out(bed_texture, CourtMaterials.RACKET_STRING_WHITE, 0.24)

	_commit(mesh, frame, frame_material, "Frame")
	_commit(mesh, accent, accent_material, "Accent")
	_commit(mesh, grip, CourtMaterials.grip(), "Grip")
	_commit(mesh, butt, accent_material, "ButtBadge")
	_commit(mesh, bed, bed_material, "Strings")

	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.name = "RacketMesh"
	_mesh_instance.mesh = mesh
	add_child(_mesh_instance)







func _build_hoop(frame: Dictionary, accent: Dictionary, radius_x: float, radius_y: float, half_width: float, half_depth: float) -> void:
	var segments: int = CourtVisualConstants.RACKET_HEAD_SEGMENTS
	var rings: Array[Dictionary] = []
	for index in range(segments + 1):
		var angle: float = TAU * float(index % segments) / float(segments)
		var centre := Vector3(radius_x * cos(angle), _head_centre_y + radius_y * sin(angle), 0.0)
		var tangent := Vector3(-radius_x * sin(angle), radius_y * cos(angle), 0.0).normalized()
		var outward: Vector3 = tangent.cross(Vector3(0.0, 0.0, 1.0))
		rings.append(_beam_ring(centre, outward, Vector3(0.0, 0.0, 1.0), half_width, half_depth, float(index) / float(segments)))

	for index in range(segments):
		var target: Dictionary = accent if _is_accent_segment(index, segments) else frame
		_stitch_smooth(target, rings[index], rings[index + 1])




func _is_accent_segment(index: int, segments: int) -> bool:
	var half: int = segments / 2
	var quarter_a: int = 0
	var quarter_b: int = half
	var distance_a: int = mini(absi(index - quarter_a), segments - absi(index - quarter_a))
	var distance_b: int = absi(index - quarter_b)
	return distance_a < ACCENT_BAND_SEGMENTS or distance_b < ACCENT_BAND_SEGMENTS









func _build_shoulders(frame: Dictionary, radius_x: float, radius_y: float, half_width: float, half_depth: float, fork_y: float) -> void:
	for side in [-1.0, 1.0]:
		var angle: float = -SHOULDER_ATTACH_ANGLE
		var attach := Vector3(side * radius_x * cos(angle), _head_centre_y + radius_y * sin(angle), 0.0)
		var hoop_tangent := Vector3(side * -radius_x * sin(angle), radius_y * cos(angle), 0.0).normalized()
		
		var start_direction: Vector3 = -hoop_tangent
		
		
		var origin: Vector3 = attach - start_direction * 0.014
		var control: Vector3 = attach + start_direction * 0.055
		
		var finish := Vector3(0.0, fork_y - 0.022, 0.0)

		var rings: Array[Dictionary] = []
		for index in range(SHOULDER_SEGMENTS + 1):
			var t: float = float(index) / float(SHOULDER_SEGMENTS)
			var centre: Vector3 = _bezier(origin, control, finish, t)
			var tangent: Vector3 = _bezier_tangent(origin, control, finish, t)
			var outward: Vector3 = tangent.cross(Vector3(0.0, 0.0, 1.0))
			var section_width: float = lerpf(half_width, 0.0105, smoothstep(0.0, 1.0, t))
			var section_depth: float = lerpf(half_depth, 0.0125, smoothstep(0.0, 1.0, t))
			rings.append(_beam_ring(centre, outward, Vector3(0.0, 0.0, 1.0), section_width, section_depth, t))

		for index in range(SHOULDER_SEGMENTS):
			_stitch_smooth(frame, rings[index], rings[index + 1])





func _build_shaft(frame: Dictionary, grip_top_y: float, fork_y: float) -> void:
	var rings: Array[Dictionary] = []
	for index in range(SHAFT_SEGMENTS + 1):
		var t: float = float(index) / float(SHAFT_SEGMENTS)
		
		
		
		var y: float = lerpf(grip_top_y - 0.030, fork_y, t)
		var swell: float = smoothstep(0.0, 0.62, t)
		var pinch: float = 1.0 - 0.34 * smoothstep(0.82, 1.0, t)
		var section_width: float = lerpf(0.0110, 0.0205, swell) * pinch
		var section_depth: float = lerpf(0.0095, 0.0125, swell) * pinch
		rings.append(_beam_ring(Vector3(0.0, y, 0.0), Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), section_width, section_depth, t))

	for index in range(SHAFT_SEGMENTS):
		_stitch_smooth(frame, rings[index], rings[index + 1])
	_cap(frame, rings[SHAFT_SEGMENTS], Vector3(0.0, 1.0, 0.0), 0.0)








func _build_grip(grip: Dictionary, butt: Dictionary, butt_y: float, grip_top_y: float) -> void:
	var apothem_x: float = CourtVisualConstants.RACKET_GRIP_RADIUS
	var apothem_z: float = apothem_x * GRIP_DEPTH_RATIO

	var rings: Array[Dictionary] = []
	for index in range(GRIP_RINGS + 1):
		var t: float = float(index) / float(GRIP_RINGS)
		var y: float = lerpf(butt_y, grip_top_y, t)
		var taper: float = lerpf(1.03, GRIP_TAPER, t)
		var flare: float = 1.0 + GRIP_BUTT_FLARE * exp(-pow(t / 0.045, 2.0))
		var scale: float = taper * flare
		rings.append(_grip_ring(y, apothem_x * scale, apothem_z * scale, t))

	for index in range(GRIP_RINGS):
		_stitch_flat(grip, rings[index], rings[index + 1])
	_cap(grip, rings[0], Vector3(0.0, -1.0, 0.0), 0.0008)

	
	var badge := _grip_ring(butt_y, apothem_x * 0.62, apothem_z * 0.62, 0.0)
	_cap(butt, badge, Vector3(0.0, -1.0, 0.0), 0.0)




func _grip_ring(y: float, apothem_x: float, apothem_z: float, t: float) -> Dictionary:
	var sides: int = CourtVisualConstants.GRIP_SIDES
	var corner_scale: float = 1.0 / cos(PI / float(sides))
	var positions := PackedVector3Array()
	var normals := PackedVector3Array()
	for index in range(sides):
		var angle: float = TAU * (float(index) + 0.5) / float(sides)
		
		
		
		var phase: float = t * GRIP_WRAPS - float(index) / float(sides)
		var lip: float = GRIP_LIP * pow(phase - floorf(phase), 0.6)
		positions.append(Vector3((apothem_x * corner_scale + lip) * cos(angle), y, (apothem_z * corner_scale + lip) * sin(angle)))
		normals.append(Vector3.ZERO)
	return {"positions": positions, "normals": normals, "t": t}









func _build_string_bed(bed: Dictionary, radius_x: float, radius_y: float) -> void:
	var positions: PackedVector3Array = bed["positions"]
	var normals: PackedVector3Array = bed["normals"]
	var uvs: PackedVector2Array = bed["uvs"]
	var indices: PackedInt32Array = bed["indices"]

	positions.append(Vector3(-radius_x, _head_centre_y - radius_y, 0.0))
	positions.append(Vector3(radius_x, _head_centre_y - radius_y, 0.0))
	positions.append(Vector3(radius_x, _head_centre_y + radius_y, 0.0))
	positions.append(Vector3(-radius_x, _head_centre_y + radius_y, 0.0))
	uvs.append(Vector2(0.0, 1.0))
	uvs.append(Vector2(1.0, 1.0))
	uvs.append(Vector2(1.0, 0.0))
	uvs.append(Vector2(0.0, 0.0))
	for _index in range(4):
		normals.append(Vector3(0.0, 0.0, 1.0))
	indices.append_array([0, 2, 1, 0, 3, 2])
	_store(bed, positions, normals, uvs, indices)









func _beam_ring(centre: Vector3, outward: Vector3, face: Vector3, half_width: float, half_depth: float, t: float) -> Dictionary:
	var sides: int = CourtVisualConstants.RACKET_BEAM_SIDES
	var positions := PackedVector3Array()
	var normals := PackedVector3Array()
	for index in range(sides):
		var angle: float = TAU * float(index) / float(sides)
		var unit_u: float = signf(cos(angle)) * sqrt(absf(cos(angle)))
		var unit_v: float = signf(sin(angle)) * sqrt(absf(sin(angle)))
		positions.append(centre + outward * (half_width * unit_u) + face * (half_depth * unit_v))
		var gradient_u: float = pow(unit_u, 3.0) / half_width
		var gradient_v: float = pow(unit_v, 3.0) / half_depth
		normals.append((outward * gradient_u + face * gradient_v).normalized())
	return {"positions": positions, "normals": normals, "t": t}



func _stitch_smooth(surface: Dictionary, ring_a: Dictionary, ring_b: Dictionary) -> void:
	var positions: PackedVector3Array = surface["positions"]
	var normals: PackedVector3Array = surface["normals"]
	var uvs: PackedVector2Array = surface["uvs"]
	var indices: PackedInt32Array = surface["indices"]

	var a_positions: PackedVector3Array = ring_a["positions"]
	var b_positions: PackedVector3Array = ring_b["positions"]
	var a_normals: PackedVector3Array = ring_a["normals"]
	var b_normals: PackedVector3Array = ring_b["normals"]
	var sides: int = a_positions.size()
	var base: int = positions.size()

	for index in range(sides):
		positions.append(a_positions[index])
		normals.append(a_normals[index])
		uvs.append(Vector2(float(index) / float(sides), ring_a["t"]))
	for index in range(sides):
		positions.append(b_positions[index])
		normals.append(b_normals[index])
		uvs.append(Vector2(float(index) / float(sides), ring_b["t"]))

	for index in range(sides):
		var next: int = (index + 1) % sides
		indices.append_array([
			base + index, base + next, base + sides + next,
			base + index, base + sides + next, base + sides + index,
		])
	_store(surface, positions, normals, uvs, indices)



func _stitch_flat(surface: Dictionary, ring_a: Dictionary, ring_b: Dictionary) -> void:
	var positions: PackedVector3Array = surface["positions"]
	var normals: PackedVector3Array = surface["normals"]
	var uvs: PackedVector2Array = surface["uvs"]
	var indices: PackedInt32Array = surface["indices"]

	var a_positions: PackedVector3Array = ring_a["positions"]
	var b_positions: PackedVector3Array = ring_b["positions"]
	var sides: int = a_positions.size()

	for index in range(sides):
		var next: int = (index + 1) % sides
		var corner_a: Vector3 = a_positions[index]
		var corner_b: Vector3 = a_positions[next]
		var corner_c: Vector3 = b_positions[next]
		var corner_d: Vector3 = b_positions[index]
		
		
		var normal: Vector3 = -(corner_b - corner_a).cross(corner_c - corner_b).normalized()
		var base: int = positions.size()
		for corner in [corner_a, corner_b, corner_c, corner_d]:
			positions.append(corner)
			normals.append(normal)
		uvs.append(Vector2(0.0, ring_a["t"]))
		uvs.append(Vector2(1.0, ring_a["t"]))
		uvs.append(Vector2(1.0, ring_b["t"]))
		uvs.append(Vector2(0.0, ring_b["t"]))
		indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	_store(surface, positions, normals, uvs, indices)




func _cap(surface: Dictionary, ring: Dictionary, normal: Vector3, inset: float) -> void:
	var positions: PackedVector3Array = surface["positions"]
	var normals: PackedVector3Array = surface["normals"]
	var uvs: PackedVector2Array = surface["uvs"]
	var indices: PackedInt32Array = surface["indices"]

	var ring_positions: PackedVector3Array = ring["positions"]
	var sides: int = ring_positions.size()
	var base: int = positions.size()
	var offset: Vector3 = -normal * inset

	for index in range(sides):
		positions.append(ring_positions[index] + offset)
		normals.append(normal)
		uvs.append(Vector2(float(index) / float(sides), 0.0))

	
	
	var flip: bool = normal.y < 0.0
	for index in range(1, sides - 1):
		if flip:
			indices.append_array([base, base + index + 1, base + index])
		else:
			indices.append_array([base, base + index, base + index + 1])
	_store(surface, positions, normals, uvs, indices)




func _bezier(start: Vector3, control: Vector3, finish: Vector3, t: float) -> Vector3:
	var inverse: float = 1.0 - t
	return start * (inverse * inverse) + control * (2.0 * inverse * t) + finish * (t * t)


func _bezier_tangent(start: Vector3, control: Vector3, finish: Vector3, t: float) -> Vector3:
	var inverse: float = 1.0 - t
	var tangent: Vector3 = (control - start) * (2.0 * inverse) + (finish - control) * (2.0 * t)
	if tangent.length_squared() < 0.000001:
		tangent = finish - start
	return tangent.normalized()




func _store(surface: Dictionary, positions: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array, indices: PackedInt32Array) -> void:
	surface["positions"] = positions
	surface["normals"] = normals
	surface["uvs"] = uvs
	surface["indices"] = indices


func _new_surface() -> Dictionary:
	return {
		"positions": PackedVector3Array(),
		"normals": PackedVector3Array(),
		"uvs": PackedVector2Array(),
		"indices": PackedInt32Array(),
	}


func _commit(mesh: ArrayMesh, surface: Dictionary, material: Material, surface_name: String) -> void:
	var indices: PackedInt32Array = surface["indices"]
	if indices.is_empty():
		return
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = surface["positions"]
	arrays[Mesh.ARRAY_NORMAL] = surface["normals"]
	arrays[Mesh.ARRAY_TEX_UV] = surface["uvs"]
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var index: int = mesh.get_surface_count() - 1
	mesh.surface_set_material(index, material)
	mesh.surface_set_name(index, surface_name)

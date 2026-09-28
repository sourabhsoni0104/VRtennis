class_name CourtSurrounds
extends Node3D



















const CHAIN_TEXTURE_SIZE: int = 256
const CHAIN_TILE_METRES: float = 0.40
const CHAIN_APERTURE: float = 0.05
const CHAIN_WIRE_DIAMETER: float = 0.0030




const RAIL_THICKNESS: float = 0.048
const POST_OVERSHOOT: float = 0.08

var _chain_texture: ImageTexture


func _ready() -> void:
	if get_child_count() == 0:
		build()


func build() -> void:
	if get_child_count() > 0:
		return
	_chain_texture = _build_chain_texture()
	add_child(_build_screen())
	add_child(_build_rails())
	add_child(_build_posts())




func chain_texture() -> ImageTexture:
	return _chain_texture


func _fence_half_width() -> float:
	return CourtConstants.FENCE_HALF_WIDTH


func _fence_half_length() -> float:
	return CourtConstants.FENCE_HALF_LENGTH





func _build_chain_texture() -> ImageTexture:
	var diagonals: float = CHAIN_TILE_METRES / CHAIN_APERTURE
	
	
	var spacing: float = CHAIN_TILE_METRES / (diagonals * sqrt(2.0))
	var wire_half: float = (CHAIN_WIRE_DIAMETER * 0.5) / spacing

	var image := Image.create(CHAIN_TEXTURE_SIZE, CHAIN_TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
	var opaque := Color(1.0, 1.0, 1.0, 1.0)
	var clear := Color(1.0, 1.0, 1.0, 0.0)
	for pixel_y in range(CHAIN_TEXTURE_SIZE):
		var v: float = float(pixel_y) / float(CHAIN_TEXTURE_SIZE)
		for pixel_x in range(CHAIN_TEXTURE_SIZE):
			var u: float = float(pixel_x) / float(CHAIN_TEXTURE_SIZE)
			var rising: float = (u + v) * diagonals
			var falling: float = (u - v) * diagonals
			var on_wire: bool = (
				absf(rising - roundf(rising)) < wire_half
				or absf(falling - roundf(falling)) < wire_half
			)
			image.set_pixel(pixel_x, pixel_y, opaque if on_wire else clear)

	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)





func _build_screen() -> MeshInstance3D:
	var half_x: float = _fence_half_width()
	var half_z: float = _fence_half_length()
	var height: float = CourtConstants.FENCE_HEIGHT
	var rows: float = height / CHAIN_TILE_METRES

	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side_columns: float = (half_z * 2.0) / CHAIN_TILE_METRES
	var end_columns: float = (half_x * 2.0) / CHAIN_TILE_METRES
	_add_panel(builder, Vector3(half_x, 0.0, -half_z), Vector3(half_x, 0.0, half_z), height, side_columns, rows, Vector3.LEFT)
	_add_panel(builder, Vector3(-half_x, 0.0, half_z), Vector3(-half_x, 0.0, -half_z), height, side_columns, rows, Vector3.RIGHT)
	_add_panel(builder, Vector3(-half_x, 0.0, -half_z), Vector3(half_x, 0.0, -half_z), height, end_columns, rows, Vector3.BACK)
	_add_panel(builder, Vector3(half_x, 0.0, half_z), Vector3(-half_x, 0.0, half_z), height, end_columns, rows, Vector3.FORWARD)
	builder.generate_tangents()

	var instance := MeshInstance3D.new()
	instance.name = &"Windscreen"
	instance.mesh = builder.commit()
	instance.material_override = CourtMaterials.cut_out(
		_chain_texture, CourtMaterials.FENCE_GREEN, 0.75
	)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark_decoration(instance)
	return instance




func _build_rails() -> MeshInstance3D:
	var half_x: float = _fence_half_width()
	var half_z: float = _fence_half_length()
	var y: float = CourtConstants.FENCE_HEIGHT
	var thickness: float = RAIL_THICKNESS

	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_box(builder, Vector3(half_x, y, 0.0), Vector3(thickness, thickness, half_z * 2.0))
	_add_box(builder, Vector3(-half_x, y, 0.0), Vector3(thickness, thickness, half_z * 2.0))
	_add_box(builder, Vector3(0.0, y, half_z), Vector3(half_x * 2.0, thickness, thickness))
	_add_box(builder, Vector3(0.0, y, -half_z), Vector3(half_x * 2.0, thickness, thickness))
	builder.generate_tangents()

	var instance := MeshInstance3D.new()
	instance.name = &"FenceRail"
	instance.mesh = builder.commit()
	instance.material_override = CourtMaterials.painted_metal(CourtMaterials.POST_GREEN)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark_decoration(instance)
	return instance



func _build_posts() -> MultiMeshInstance3D:
	var positions: PackedVector3Array = _post_positions()
	var height: float = CourtConstants.FENCE_HEIGHT + POST_OVERSHOOT

	var post := CylinderMesh.new()
	post.top_radius = CourtVisualConstants.FENCE_POST_RADIUS
	post.bottom_radius = CourtVisualConstants.FENCE_POST_RADIUS
	post.height = height
	post.radial_segments = CourtVisualConstants.POST_SIDES
	post.rings = 1
	post.cap_top = true
	post.cap_bottom = false
	post.material = CourtMaterials.painted_metal(CourtMaterials.POST_GREEN)

	var multi_mesh := MultiMesh.new()
	multi_mesh.transform_format = MultiMesh.TRANSFORM_3D
	multi_mesh.mesh = post
	multi_mesh.instance_count = positions.size()
	for index in range(positions.size()):
		var origin: Vector3 = positions[index]
		origin.y = height * 0.5
		multi_mesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, origin))

	var instance := MultiMeshInstance3D.new()
	instance.name = &"FencePosts"
	instance.multimesh = multi_mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark_decoration(instance)
	return instance




func _post_positions() -> PackedVector3Array:
	var half_x: float = _fence_half_width()
	var half_z: float = _fence_half_length()
	var spacing: float = CourtVisualConstants.FENCE_POST_SPACING
	var along_z: int = maxi(int(ceilf((half_z * 2.0) / spacing)), 1)
	var along_x: int = maxi(int(ceilf((half_x * 2.0) / spacing)), 1)

	var positions := PackedVector3Array()
	
	for side in [-half_x, half_x]:
		for step in range(along_z + 1):
			var ratio: float = float(step) / float(along_z)
			positions.append(Vector3(side, 0.0, lerpf(-half_z, half_z, ratio)))
	
	for end in [-half_z, half_z]:
		for step in range(1, along_x):
			var ratio: float = float(step) / float(along_x)
			positions.append(Vector3(lerpf(-half_x, half_x, ratio), 0.0, end))
	return positions




func _add_panel(
	builder: SurfaceTool,
	base_start: Vector3,
	base_end: Vector3,
	height: float,
	columns: float,
	rows: float,
	normal: Vector3
) -> void:
	var top_start: Vector3 = base_start + Vector3.UP * height
	var top_end: Vector3 = base_end + Vector3.UP * height
	_add_quad(
		builder,
		top_start,
		top_end,
		base_end,
		base_start,
		normal,
		Vector2(0.0, 0.0),
		Vector2(columns, 0.0),
		Vector2(columns, rows),
		Vector2(0.0, rows)
	)



func _add_box(builder: SurfaceTool, centre: Vector3, size: Vector3) -> void:
	var h: Vector3 = size * 0.5
	var min_corner: Vector3 = centre - h
	var max_corner: Vector3 = centre + h

	_add_flat_quad(builder, Vector3.UP, [
		Vector3(min_corner.x, max_corner.y, min_corner.z),
		Vector3(max_corner.x, max_corner.y, min_corner.z),
		Vector3(max_corner.x, max_corner.y, max_corner.z),
		Vector3(min_corner.x, max_corner.y, max_corner.z),
	])
	_add_flat_quad(builder, Vector3.DOWN, [
		Vector3(min_corner.x, min_corner.y, max_corner.z),
		Vector3(max_corner.x, min_corner.y, max_corner.z),
		Vector3(max_corner.x, min_corner.y, min_corner.z),
		Vector3(min_corner.x, min_corner.y, min_corner.z),
	])
	_add_flat_quad(builder, Vector3.RIGHT, [
		Vector3(max_corner.x, max_corner.y, max_corner.z),
		Vector3(max_corner.x, max_corner.y, min_corner.z),
		Vector3(max_corner.x, min_corner.y, min_corner.z),
		Vector3(max_corner.x, min_corner.y, max_corner.z),
	])
	_add_flat_quad(builder, Vector3.LEFT, [
		Vector3(min_corner.x, max_corner.y, min_corner.z),
		Vector3(min_corner.x, max_corner.y, max_corner.z),
		Vector3(min_corner.x, min_corner.y, max_corner.z),
		Vector3(min_corner.x, min_corner.y, min_corner.z),
	])
	_add_flat_quad(builder, Vector3.BACK, [
		Vector3(min_corner.x, max_corner.y, max_corner.z),
		Vector3(max_corner.x, max_corner.y, max_corner.z),
		Vector3(max_corner.x, min_corner.y, max_corner.z),
		Vector3(min_corner.x, min_corner.y, max_corner.z),
	])
	_add_flat_quad(builder, Vector3.FORWARD, [
		Vector3(max_corner.x, max_corner.y, min_corner.z),
		Vector3(min_corner.x, max_corner.y, min_corner.z),
		Vector3(min_corner.x, min_corner.y, min_corner.z),
		Vector3(max_corner.x, min_corner.y, min_corner.z),
	])


func _add_flat_quad(builder: SurfaceTool, normal: Vector3, corners: Array) -> void:
	_add_quad(
		builder,
		corners[0],
		corners[1],
		corners[2],
		corners[3],
		normal,
		Vector2(0.0, 0.0),
		Vector2(1.0, 0.0),
		Vector2(1.0, 1.0),
		Vector2(0.0, 1.0)
	)




func _add_quad(
	builder: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	d: Vector3,
	normal: Vector3,
	uv_a: Vector2,
	uv_b: Vector2,
	uv_c: Vector2,
	uv_d: Vector2
) -> void:
	builder.set_normal(normal)
	builder.set_uv(uv_a)
	builder.add_vertex(a)
	builder.set_normal(normal)
	builder.set_uv(uv_b)
	builder.add_vertex(b)
	builder.set_normal(normal)
	builder.set_uv(uv_c)
	builder.add_vertex(c)

	builder.set_normal(normal)
	builder.set_uv(uv_a)
	builder.add_vertex(a)
	builder.set_normal(normal)
	builder.set_uv(uv_c)
	builder.add_vertex(c)
	builder.set_normal(normal)
	builder.set_uv(uv_d)
	builder.add_vertex(d)




func _mark_decoration(instance: GeometryInstance3D) -> void:
	instance.set_meta(&"no_collision", true)

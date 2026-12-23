class_name CourtSurface
extends Node3D
























const SURFACE_NAME: StringName = &"Slab"
const BODY_NAME: StringName = &"SlabBody"



const APRON_UV_SCALE: float = 4.0





const COURT_COLLISION_LAYER: int = 1 << 1
const COURT_COLLISION_MASK: int = 0

var painted_half_width: float = CourtConstants.DOUBLES_HALF_WIDTH + CourtVisualConstants.PAINTED_MARGIN
var painted_half_length: float = CourtConstants.HALF_COURT_LENGTH + CourtVisualConstants.PAINTED_MARGIN



@export var with_collision: bool = true

var surface: CourtGeometry.Surface = CourtGeometry.Surface.HARD

var _mesh_instance: MeshInstance3D
var _static_body: StaticBody3D
var _line_texture: ImageTexture


func _ready() -> void:
	if _mesh_instance == null:
		build()




func build() -> void:
	if _mesh_instance != null:
		return

	_line_texture = _paint()

	var mesh := ArrayMesh.new()
	_append_painted_surface(mesh)
	_append_apron_surface(mesh)

	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.name = SURFACE_NAME
	_mesh_instance.mesh = mesh
	_mesh_instance.set_surface_override_material(0, CourtMaterials.hard_court(_line_texture))
	_mesh_instance.set_surface_override_material(1, CourtMaterials.apron(surface))
	
	
	_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh_instance)

	if with_collision:
		_static_body = _build_body()
		add_child(_static_body)



## Repaint an existing court. Bounce behaviour lives in CourtGeometry.
func change_surface(next: CourtGeometry.Surface) -> void:
	if next == surface:
		return
	surface = next
	if _mesh_instance == null:
		return
	_line_texture = _paint()
	_mesh_instance.set_surface_override_material(0, CourtMaterials.hard_court(_line_texture))
	_mesh_instance.set_surface_override_material(1, CourtMaterials.apron(surface))


func _paint() -> ImageTexture:
	var painter := CourtLineTexture.new(painted_half_width, painted_half_length)
	painter.field_color = CourtMaterials.court_color(surface)
	painter.stripe_width = 1.5 if surface == CourtGeometry.Surface.GRASS else 0.0
	return painter.build()


func static_body() -> StaticBody3D:
	return _static_body






func _build_body() -> StaticBody3D:
	var thickness: float = CourtVisualConstants.SURFACE_THICKNESS

	var box := BoxShape3D.new()
	box.size = Vector3(
		CourtVisualConstants.APRON_HALF_WIDTH * 2.0,
		thickness,
		CourtVisualConstants.APRON_HALF_LENGTH * 2.0
	)

	var shape := CollisionShape3D.new()
	shape.name = &"SlabShape"
	shape.shape = box
	shape.position = Vector3(0.0, -thickness * 0.5, 0.0)

	var body := StaticBody3D.new()
	body.name = BODY_NAME
	body.collision_layer = COURT_COLLISION_LAYER
	body.collision_mask = COURT_COLLISION_MASK
	body.add_child(shape)
	return body




func line_texture() -> ImageTexture:
	return _line_texture




func _append_painted_surface(mesh: ArrayMesh) -> void:
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_quad(
		builder,
		Vector3(-painted_half_width, 0.0, -painted_half_length),
		Vector3(painted_half_width, 0.0, -painted_half_length),
		Vector3(painted_half_width, 0.0, painted_half_length),
		Vector3(-painted_half_width, 0.0, painted_half_length),
		Vector3.UP,
		Vector2(0.0, 0.0),
		Vector2(1.0, 0.0),
		Vector2(1.0, 1.0),
		Vector2(0.0, 1.0)
	)
	builder.generate_tangents()
	builder.commit(mesh)




func _append_apron_surface(mesh: ArrayMesh) -> void:
	var apron_x: float = CourtVisualConstants.APRON_HALF_WIDTH
	var apron_z: float = CourtVisualConstants.APRON_HALF_LENGTH
	var depth: float = -CourtVisualConstants.SURFACE_THICKNESS

	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)

	
	
	_add_ground_strip(builder, -apron_x, -painted_half_width, -apron_z, apron_z)
	_add_ground_strip(builder, painted_half_width, apron_x, -apron_z, apron_z)
	_add_ground_strip(builder, -painted_half_width, painted_half_width, -apron_z, -painted_half_length)
	_add_ground_strip(builder, -painted_half_width, painted_half_width, painted_half_length, apron_z)

	
	_add_wall(
		builder,
		Vector3(apron_x, 0.0, apron_z),
		Vector3(apron_x, 0.0, -apron_z),
		Vector3(apron_x, depth, -apron_z),
		Vector3(apron_x, depth, apron_z),
		Vector3.RIGHT
	)
	_add_wall(
		builder,
		Vector3(-apron_x, 0.0, -apron_z),
		Vector3(-apron_x, 0.0, apron_z),
		Vector3(-apron_x, depth, apron_z),
		Vector3(-apron_x, depth, -apron_z),
		Vector3.LEFT
	)
	_add_wall(
		builder,
		Vector3(-apron_x, 0.0, apron_z),
		Vector3(apron_x, 0.0, apron_z),
		Vector3(apron_x, depth, apron_z),
		Vector3(-apron_x, depth, apron_z),
		Vector3.BACK
	)
	_add_wall(
		builder,
		Vector3(apron_x, 0.0, -apron_z),
		Vector3(-apron_x, 0.0, -apron_z),
		Vector3(-apron_x, depth, -apron_z),
		Vector3(apron_x, depth, -apron_z),
		Vector3.FORWARD
	)

	builder.generate_tangents()
	builder.commit(mesh)


func _add_ground_strip(
	builder: SurfaceTool, min_x: float, max_x: float, min_z: float, max_z: float
) -> void:
	_add_quad(
		builder,
		Vector3(min_x, 0.0, min_z),
		Vector3(max_x, 0.0, min_z),
		Vector3(max_x, 0.0, max_z),
		Vector3(min_x, 0.0, max_z),
		Vector3.UP,
		Vector2(min_x, min_z) / APRON_UV_SCALE,
		Vector2(max_x, min_z) / APRON_UV_SCALE,
		Vector2(max_x, max_z) / APRON_UV_SCALE,
		Vector2(min_x, max_z) / APRON_UV_SCALE
	)


func _add_wall(
	builder: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3
) -> void:
	var span: float = a.distance_to(b) / APRON_UV_SCALE
	var drop: float = CourtVisualConstants.SURFACE_THICKNESS / APRON_UV_SCALE
	_add_quad(
		builder,
		a,
		b,
		c,
		d,
		normal,
		Vector2(0.0, 0.0),
		Vector2(span, 0.0),
		Vector2(span, drop),
		Vector2(0.0, drop)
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

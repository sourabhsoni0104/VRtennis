class_name TennisBall
extends Node3D













const TRAIL_POINTS: int = 14
const TRAIL_START_RADIUS: float = 0.020
const TRAIL_MINIMUM_SPEED: float = 8.0
const TRAIL_FADE: float = 0.55


const SHADOW_RADIUS: float = 0.075
const SHADOW_GROWTH_PER_METRE: float = 0.55
const SHADOW_FADE_HEIGHT: float = 3.0
const SHADOW_LIFT: float = 0.004
const SHADOW_SEGMENTS: int = 20

var _ball: MeshInstance3D
var _trail: MeshInstance3D
var _trail_mesh: ImmediateMesh
var _shadow: MeshInstance3D
var _shadow_material: StandardMaterial3D
var _history: Array[Vector3] = []
var _spin: Vector3 = Vector3.ZERO


func _ready() -> void:
	_build_ball()
	_build_trail()
	_build_shadow()


func _build_ball() -> void:
	var mesh := SphereMesh.new()
	
	
	mesh.radius = CourtConstants.BALL_RADIUS
	mesh.height = CourtConstants.BALL_RADIUS * 2.0
	mesh.radial_segments = CourtVisualConstants.BALL_SEGMENTS
	mesh.rings = CourtVisualConstants.BALL_SEGMENTS / 2
	_ball = MeshInstance3D.new()
	_ball.name = "Felt"
	_ball.mesh = mesh
	_ball.material_override = CourtMaterials.ball_felt(BallTexture.create())
	add_child(_ball)


func _build_trail() -> void:
	_trail_mesh = ImmediateMesh.new()
	_trail = MeshInstance3D.new()
	_trail.name = "Trail"
	_trail.mesh = _trail_mesh
	
	
	_trail.top_level = true
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail.custom_aabb = AABB(
		Vector3(-30.0, -1.0, -30.0), Vector3(60.0, 20.0, 60.0)
	)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = false
	_trail.material_override = material
	add_child(_trail)


func _build_shadow() -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = SHADOW_RADIUS
	mesh.bottom_radius = SHADOW_RADIUS
	mesh.height = 0.0
	mesh.radial_segments = SHADOW_SEGMENTS
	mesh.rings = 0
	_shadow_material = StandardMaterial3D.new()
	_shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow_material.blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	_shadow_material.albedo_color = Color(0.35, 0.38, 0.42, 1.0)
	_shadow = MeshInstance3D.new()
	_shadow.name = "ContactShadow"
	_shadow.mesh = mesh
	_shadow.material_override = _shadow_material
	_shadow.top_level = true
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow)



func apply_state(state: BallState, dt: float) -> void:
	global_position = state.pos
	_spin = state.spin
	_spin_ball(dt)
	_push_history(state.pos)
	_redraw_trail()
	_place_shadow(state.pos)




func _spin_ball(dt: float) -> void:
	var rate: float = _spin.length()
	if rate < CourtConstants.VECTOR_EPSILON:
		return
	_ball.global_rotate(_spin / rate, rate * dt)


func _push_history(position: Vector3) -> void:
	_history.push_front(position)
	if _history.size() > TRAIL_POINTS:
		_history.resize(TRAIL_POINTS)


func _redraw_trail() -> void:
	_trail_mesh.clear_surfaces()
	if _history.size() < 3:
		return
	
	
	var speed: float = (_history[0] - _history[1]).length() / CourtConstants.FIXED_DT
	if speed < TRAIL_MINIMUM_SPEED:
		return

	var camera: Camera3D = get_viewport().get_camera_3d()
	var eye: Vector3 = camera.global_position if camera != null else Vector3.ZERO

	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for index in range(_history.size()):
		var point: Vector3 = _history[index]
		var fade: float = 1.0 - float(index) / float(_history.size() - 1)
		var along: Vector3 = _history[maxi(index - 1, 0)] - _history[mini(index + 1, _history.size() - 1)]
		if along.length_squared() < CourtConstants.VECTOR_EPSILON:
			continue
		
		
		var side: Vector3 = along.normalized().cross((point - eye).normalized())
		if side.length_squared() < CourtConstants.VECTOR_EPSILON:
			continue
		side = side.normalized() * TRAIL_START_RADIUS * fade
		var tint := Color(
			CourtMaterials.BALL_YELLOW.r,
			CourtMaterials.BALL_YELLOW.g,
			CourtMaterials.BALL_YELLOW.b,
			fade * TRAIL_FADE
		)
		_trail_mesh.surface_set_color(tint)
		_trail_mesh.surface_add_vertex(point - side)
		_trail_mesh.surface_set_color(tint)
		_trail_mesh.surface_add_vertex(point + side)
	_trail_mesh.surface_end()


func _place_shadow(position: Vector3) -> void:
	var height: float = maxf(position.y, 0.0)
	_shadow.global_position = Vector3(position.x, SHADOW_LIFT, position.z)
	var spread: float = 1.0 + height * SHADOW_GROWTH_PER_METRE
	_shadow.scale = Vector3(spread, 1.0, spread)
	var strength: float = clampf(1.0 - height / SHADOW_FADE_HEIGHT, 0.0, 1.0)
	
	
	_shadow_material.albedo_color = Color(1.0, 1.0, 1.0).lerp(
		Color(0.35, 0.38, 0.42), strength * 0.85
	)


func clear_trail() -> void:
	_history.clear()
	_trail_mesh.clear_surfaces()

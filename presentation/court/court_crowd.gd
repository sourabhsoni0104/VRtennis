class_name CourtCrowd
extends Node3D

## Low stands with people in them, and trees behind. Everything is instanced, so it costs a few draw calls.

const ROWS: int = 5
const ROW_DEPTH: float = 0.85
const ROW_RISE: float = 0.42
const SEAT_SPACING: float = 0.62
const STAND_GAP: float = 1.2
const STAND_HALF_LENGTH: float = 13.0
const EMPTY_SEATS: float = 0.24
const TREE_COUNT: int = 90
const SHIRTS: Array[Color] = [
	Color(0.80, 0.82, 0.80), Color(0.16, 0.24, 0.38), Color(0.72, 0.24, 0.18), Color(0.85, 0.68, 0.26),
	Color(0.24, 0.44, 0.36), Color(0.45, 0.62, 0.76), Color(0.20, 0.20, 0.22),
]


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	_build_stands()
	_build_people(rng)
	_build_trees(rng)


func _row_x(row: int) -> float:
	return CourtConstants.FENCE_HALF_WIDTH + STAND_GAP + ROW_DEPTH * (row + 0.5)


func _build_stands() -> void:
	var transforms: Array[Transform3D] = []
	for side in [-1.0, 1.0]:
		for row in range(ROWS):
			var height: float = ROW_RISE * (row + 1)
			transforms.append(Transform3D(
				Basis.from_scale(Vector3(ROW_DEPTH, height, STAND_HALF_LENGTH * 2.0)),
				Vector3(side * _row_x(row), height * 0.5, 0.0)
			))
	_scatter("Stands", BoxMesh.new(), transforms, [], CourtMaterials.opaque(Color(0.50, 0.53, 0.53), 0.9, 0.0))


func _build_people(rng: RandomNumberGenerator) -> void:
	var bodies: Array[Transform3D] = []
	var heads: Array[Transform3D] = []
	var shirts: Array[Color] = []
	var skins: Array[Color] = []
	for side in [-1.0, 1.0]:
		for row in range(ROWS):
			for seat in range(int(STAND_HALF_LENGTH * 2.0 / SEAT_SPACING)):
				if rng.randf() < EMPTY_SEATS:
					continue
				var place := Vector3(
					side * (_row_x(row) + rng.randf_range(-0.08, 0.08)), ROW_RISE * (row + 1),
					-STAND_HALF_LENGTH + (seat + 0.5) * SEAT_SPACING + rng.randf_range(-0.07, 0.07)
				)
				var tall: float = rng.randf_range(0.9, 1.08)
				bodies.append(Transform3D(Basis.from_scale(Vector3(1.0, tall, 1.0)), place + Vector3.UP * 0.36))
				heads.append(Transform3D(Basis.IDENTITY, place + Vector3.UP * (0.36 + 0.47 * tall)))
				shirts.append(SHIRTS[rng.randi() % SHIRTS.size()])
				skins.append(Color(0.80, 0.62, 0.50).lerp(Color(0.33, 0.22, 0.16), rng.randf()))
	var body := CapsuleMesh.new()
	body.radius = 0.18
	body.height = 0.74
	body.radial_segments = 8
	body.rings = 2
	var head := SphereMesh.new()
	head.radius = 0.11
	head.height = 0.23
	head.radial_segments = 8
	head.rings = 4
	_scatter("Bodies", body, bodies, shirts)
	_scatter("Heads", head, heads, skins)


func _build_trees(rng: RandomNumberGenerator) -> void:
	var crowns: Array[Transform3D] = []
	var trunks: Array[Transform3D] = []
	var greens: Array[Color] = []
	for index in range(TREE_COUNT):
		var angle: float = TAU * (index + rng.randf()) / float(TREE_COUNT)
		var distance: float = rng.randf_range(34.0, 62.0)
		var foot := Vector3(cos(angle) * distance, (distance - 26.0) / 20.0, sin(angle) * distance)
		var size: float = rng.randf_range(2.4, 4.4)
		crowns.append(Transform3D(
			Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, size * rng.randf_range(1.0, 1.45), size)),
			foot + Vector3.UP * size * 1.45
		))
		trunks.append(Transform3D(Basis.from_scale(Vector3(1.0, size * 1.2, 1.0)), foot + Vector3.UP * size * 0.4))
		greens.append(Color(0.13, 0.27, 0.15).lerp(Color(0.27, 0.40, 0.18), rng.randf()))
	var crown := SphereMesh.new()
	crown.radius = 1.0
	crown.height = 2.0
	crown.radial_segments = 9
	crown.rings = 5
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.16
	trunk.bottom_radius = 0.24
	trunk.height = 1.0
	trunk.radial_segments = 6
	_scatter("Crowns", crown, crowns, greens)
	_scatter("Trunks", trunk, trunks, [], CourtMaterials.opaque(Color(0.25, 0.19, 0.14), 0.95, 0.0))


func _scatter(
	node_name: String, mesh: Mesh, transforms: Array[Transform3D], colors: Array, material: Material = null
) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = not colors.is_empty()
	many.mesh = mesh
	many.instance_count = transforms.size()
	for index in range(transforms.size()):
		many.set_instance_transform(index, transforms[index])
		if many.use_colors:
			many.set_instance_color(index, colors[index])
	if material == null:
		var tinted := CourtMaterials.opaque(Color.WHITE, 0.92, 0.0)
		tinted.vertex_color_use_as_albedo = true
		tinted.vertex_color_is_srgb = true
		material = tinted
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = many
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)

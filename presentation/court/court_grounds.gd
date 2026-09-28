class_name CourtGrounds
extends Node3D










const GROUND_HALF_EXTENT: float = 1400.0
const GROUND_COLOR := Color(0.259, 0.353, 0.231)
const BANK_COLOR := Color(0.294, 0.384, 0.259)


const GROUND_DROP: float = 0.06



const BANK_INNER: float = 26.0
const BANK_OUTER: float = 90.0
const BANK_HEIGHT: float = 3.2
const BANK_SEGMENTS: int = 32


func _ready() -> void:
	_build_ground()
	_build_bank()


func _build_ground() -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(GROUND_HALF_EXTENT * 2.0, GROUND_HALF_EXTENT * 2.0)
	var instance := MeshInstance3D.new()
	instance.name = "Ground"
	instance.mesh = mesh
	instance.material_override = CourtMaterials.opaque(GROUND_COLOR, 0.94, 0.0)
	instance.position.y = -GROUND_DROP
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)



func _build_bank() -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()

	for segment in range(BANK_SEGMENTS + 1):
		var angle: float = TAU * float(segment) / float(BANK_SEGMENTS)
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		vertices.append(direction * BANK_INNER + Vector3.DOWN * GROUND_DROP)
		normals.append(Vector3.UP)
		vertices.append(direction * BANK_OUTER + Vector3.UP * BANK_HEIGHT)
		
		
		normals.append((Vector3.UP * 4.0 - direction).normalized())

	for segment in range(BANK_SEGMENTS):
		var base: int = segment * 2
		indices.append_array([base, base + 1, base + 2])
		indices.append_array([base + 2, base + 1, base + 3])

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var instance := MeshInstance3D.new()
	instance.name = "Bank"
	instance.mesh = mesh
	instance.material_override = CourtMaterials.opaque(BANK_COLOR, 0.95, 0.0)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)

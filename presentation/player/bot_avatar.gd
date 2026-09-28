class_name BotAvatar
extends Node3D








const BODY_HEIGHT: float = 1.78
const BODY_RADIUS: float = 0.21
const SHOULDER_HEIGHT: float = 1.38
const ARM_REACH: float = 0.52

const SHIRT_COLOR := Color(0.859, 0.867, 0.878)
const SHORTS_COLOR := Color(0.145, 0.176, 0.231)
const SKIN_COLOR := Color(0.702, 0.541, 0.435)


const TURN_RATE: float = 7.0
const ARM_RATE: float = 11.0



@export var carries_racket: bool = true

var _torso: MeshInstance3D
var _legs: MeshInstance3D
var _head: MeshInstance3D
var _arm: Node3D
var _racket: TennisRacket
var _facing: float = 0.0
var _arm_side: float = 1.0


func _ready() -> void:
	_build_body()
	_build_arm()


func _build_body() -> void:
	
	
	
	var leg_height: float = BODY_HEIGHT * 0.52
	_legs = _capsule("Legs", BODY_RADIUS * 0.80, leg_height, SHORTS_COLOR)
	_legs.position.y = leg_height * 0.5

	var torso_height: float = BODY_HEIGHT * 0.46
	_torso = _capsule("Torso", BODY_RADIUS, torso_height, SHIRT_COLOR)
	_torso.position.y = leg_height + torso_height * 0.5 - BODY_RADIUS * 1.15

	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.112
	head_mesh.height = 0.224
	head_mesh.radial_segments = 16
	head_mesh.rings = 8
	_head = MeshInstance3D.new()
	_head.name = "Head"
	_head.mesh = head_mesh
	_head.material_override = CourtMaterials.opaque(SKIN_COLOR, 0.78, 0.0)
	
	
	_head.position.y = BODY_HEIGHT - 0.15
	add_child(_head)


func _capsule(node_name: String, radius: float, height: float, color: Color) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = maxf(height, radius * 2.0 + 0.001)
	mesh.radial_segments = 16
	mesh.rings = 4
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = CourtMaterials.opaque(color, 0.85, 0.0)
	add_child(instance)
	return instance


func _build_arm() -> void:
	_arm = Node3D.new()
	_arm.name = "Arm"
	_arm.position = Vector3(0.0, SHOULDER_HEIGHT, 0.0)
	add_child(_arm)

	var forearm := _capsule("Forearm", 0.045, ARM_REACH, SKIN_COLOR)
	remove_child(forearm)
	_arm.add_child(forearm)
	forearm.position = Vector3(ARM_REACH * 0.5, 0.0, 0.0)
	forearm.rotation_degrees = Vector3(0.0, 0.0, 90.0)

	if not carries_racket:
		return

	
	
	_racket = TennisRacket.new()
	_racket.name = "Racket"
	_racket.position = Vector3(ARM_REACH, 0.0, 0.0)
	
	_racket.rotation_degrees = Vector3(0.0, 0.0, -68.0)
	_arm.add_child(_racket)




func track_ball(ball_position: Vector3, delta: float) -> void:
	var to_ball: Vector3 = ball_position - global_position
	to_ball.y = 0.0
	if to_ball.length_squared() > CourtConstants.VECTOR_EPSILON:
		var wanted: float = atan2(to_ball.x, to_ball.z)
		_facing = lerp_angle(_facing, wanted, clampf(TURN_RATE * delta, 0.0, 1.0))
		rotation.y = _facing

	var lateral: float = (ball_position - global_position).dot(
		global_transform.basis.x.normalized()
	)
	_arm_side = lerpf(_arm_side, signf(lateral) if lateral != 0.0 else _arm_side, clampf(ARM_RATE * delta, 0.0, 1.0))
	_arm.rotation.y = -_arm_side * 0.55
	_arm.rotation.z = clampf((ball_position.y - SHOULDER_HEIGHT) * 0.8, -0.9, 1.2)


func racket() -> TennisRacket:
	return _racket

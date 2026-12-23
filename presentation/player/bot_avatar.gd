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
@export var shirt_color: Color = SHIRT_COLOR

var _torso: MeshInstance3D
var _legs: Array[Node3D] = []
var _stride: float = 0.0
var _last_position := Vector3.INF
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
	for side in [-1.0, 1.0]:
		_legs.append(_build_leg(side, leg_height))

	var torso_height: float = BODY_HEIGHT * 0.46
	_torso = _capsule("Torso", BODY_RADIUS, torso_height, shirt_color)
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
	_build_cap()


func _build_leg(side: float, leg_height: float) -> Node3D:
	var hip := Node3D.new()
	hip.name = "LeftLeg" if side < 0.0 else "RightLeg"
	hip.position = Vector3(side * 0.095, leg_height, 0.0)
	add_child(hip)
	for part in [
		["Shin", 0.058, leg_height * 0.98, SKIN_COLOR, -leg_height * 0.52],
		["Shorts", 0.105, leg_height * 0.50, SHORTS_COLOR, -leg_height * 0.20],
	]:
		var limb := _capsule(part[0], part[1], part[2], part[3])
		remove_child(limb)
		hip.add_child(limb)
		limb.position.y = part[4]
	var shoe_mesh := BoxMesh.new()
	shoe_mesh.size = Vector3(0.10, 0.08, 0.27)
	var shoe := MeshInstance3D.new()
	shoe.mesh = shoe_mesh
	shoe.material_override = CourtMaterials.opaque(Color(0.93, 0.93, 0.91), 0.7, 0.0)
	shoe.position = Vector3(0.0, -leg_height + 0.045, 0.05)
	hip.add_child(shoe)
	return hip


func _build_cap() -> void:
	var dome := SphereMesh.new()
	dome.radius = 0.121
	dome.height = 0.121
	dome.is_hemisphere = true
	dome.radial_segments = 16
	dome.rings = 5
	var brim := BoxMesh.new()
	brim.size = Vector3(0.15, 0.014, 0.11)
	for piece in [[dome, Vector3(0.0, 0.025, 0.0)], [brim, Vector3(0.0, 0.032, 0.15)]]:
		var node := MeshInstance3D.new()
		node.mesh = piece[0]
		node.position = piece[1]
		node.material_override = CourtMaterials.opaque(SHORTS_COLOR, 0.85, 0.0)
		_head.add_child(node)


func _run(delta: float) -> void:
	if not _last_position.is_finite():
		_last_position = global_position
	var speed: float = (global_position - _last_position).length() / maxf(delta, 0.0001)
	_last_position = global_position
	if speed > 20.0:
		speed = 0.0
	_stride = fmod(_stride + speed * delta * 2.6, TAU)
	var reach: float = clampf(speed / 6.0, 0.0, 1.0) * 0.75
	for index in range(_legs.size()):
		var wanted: float = sin(_stride + PI * index) * reach
		_legs[index].rotation.x = lerpf(_legs[index].rotation.x, wanted, clampf(16.0 * delta, 0.0, 1.0))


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
	_run(delta)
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


## Point the arm at the hand that holds a racket drawn elsewhere, stretching it to fit.
func reach_to(hand: Vector3) -> void:
	var shoulder: Vector3 = _arm.global_position
	var along: Vector3 = hand - shoulder
	var length: float = along.length()
	if length < 0.05:
		return
	var x: Vector3 = along / length
	var z: Vector3 = x.cross(Vector3.UP).normalized()
	_arm.global_basis = Basis(x * (length / ARM_REACH), z.cross(x), z)


func racket() -> TennisRacket:
	return _racket

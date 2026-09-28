class_name SwingParams
extends RefCounted

enum ShotType { FLAT, TOPSPIN, SLICE, LOB, DROP, SERVE_FLAT, SERVE_KICK }

var type: ShotType = ShotType.FLAT
var timing_error_ms: float = 0.0
var aim: Vector2 = Vector2.ZERO
var power: float = 1.0
var player_facing: Vector3 = Vector3.FORWARD
var contact_height: float = 1.0
var second_serve: bool = false


func _init(
	shot_type: ShotType = ShotType.FLAT,
	timing_error: float = 0.0,
	shot_aim: Vector2 = Vector2.ZERO,
	shot_power: float = 1.0,
	facing: Vector3 = Vector3.FORWARD,
	height: float = 1.0,
	is_second_serve: bool = false
) -> void:
	type = shot_type
	timing_error_ms = timing_error
	aim = shot_aim
	power = shot_power
	player_facing = facing
	contact_height = height
	second_serve = is_second_serve

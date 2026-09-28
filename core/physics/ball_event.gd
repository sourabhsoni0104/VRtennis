class_name BallEvent
extends RefCounted



enum Type { NONE, BOUNCE, NET_CORD, NET_STOP, OUT_OF_PLAY, FENCE, NET_POST }

var type: Type
var pos: Vector3
var in_bounds: bool
var zone: StringName


func _init(
	event_type: Type = Type.NONE,
	event_pos: Vector3 = Vector3.ZERO,
	event_in_bounds: bool = false,
	event_zone: StringName = &""
) -> void:
	type = event_type
	pos = event_pos
	in_bounds = event_in_bounds
	zone = event_zone


static func none() -> BallEvent:
	return BallEvent.new()


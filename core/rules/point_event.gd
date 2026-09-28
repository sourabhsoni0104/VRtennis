class_name PointEvent
extends RefCounted





enum Type { BALL_BOUNCED, BALL_HIT, BALL_DEAD, SERVE_FAULT, LET }


const CAUSE_NOT_RETURNED: StringName = &"not_returned"
const CAUSE_NET_STOP: StringName = &"net_stop"
const CAUSE_NET_TOUCH: StringName = &"net_touch"
const CAUSE_BODY_TOUCH: StringName = &"body_touch"

var type: Type
var zone: StringName
var in_bounds: bool
var player_id: int
var hit_count: int
var cause: StringName


func _init(
	event_type: Type = Type.BALL_DEAD,
	event_zone: StringName = &"",
	event_in_bounds: bool = false,
	event_player_id: int = CourtConstants.NO_PLAYER,
	event_hit_count: int = CourtConstants.MAX_HITS_PER_SIDE,
	event_cause: StringName = CAUSE_NOT_RETURNED
) -> void:
	type = event_type
	zone = event_zone
	in_bounds = event_in_bounds
	player_id = event_player_id
	hit_count = event_hit_count
	cause = event_cause


static func ball_bounced(landing_zone: StringName, landed_in: bool) -> PointEvent:
	return PointEvent.new(Type.BALL_BOUNCED, landing_zone, landed_in)


static func ball_hit(
	hitter_id: int,
	hit_count: int = CourtConstants.MAX_HITS_PER_SIDE
) -> PointEvent:
	return PointEvent.new(Type.BALL_HIT, &"", false, hitter_id, hit_count)


static func ball_dead(
	cause: StringName = CAUSE_NOT_RETURNED,
	offender_id: int = CourtConstants.NO_PLAYER
) -> PointEvent:
	return PointEvent.new(
		Type.BALL_DEAD,
		&"",
		false,
		offender_id,
		CourtConstants.MAX_HITS_PER_SIDE,
		cause
	)


static func serve_fault() -> PointEvent:
	return PointEvent.new(Type.SERVE_FAULT)


static func let_call() -> PointEvent:
	return PointEvent.new(Type.LET)

class_name BallState
extends RefCounted

var pos: Vector3
var vel: Vector3
var spin: Vector3
var tick: int



var left_play: bool


func _init(
	initial_pos: Vector3 = Vector3.ZERO,
	initial_vel: Vector3 = Vector3.ZERO,
	initial_spin: Vector3 = Vector3.ZERO,
	initial_tick: int = 0,
	initial_left_play: bool = false
) -> void:
	pos = initial_pos
	vel = initial_vel
	spin = initial_spin
	tick = initial_tick
	left_play = initial_left_play


func duplicate_state() -> BallState:
	return BallState.new(pos, vel, spin, tick, left_play)




func is_grounded() -> bool:
	return (
		pos.y <= CourtConstants.BALL_RADIUS + CourtConstants.GROUND_CONTACT_EPSILON
		and absf(vel.y) <= CourtConstants.GROUND_CONTACT_EPSILON
	)

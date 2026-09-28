class_name ServeController
extends RefCounted












enum Phase { READY, TOSSED, STRUCK }



const TOSS_SPEED: float = 5.0
const TOSS_FORWARD_LEAN: float = 0.35
const TOSS_RELEASE_HEIGHT: float = 1.60
const TOSS_RELEASE_FORWARD: float = 0.28
const TOSS_RELEASE_SIDE: float = 0.18



const ABANDON_HEIGHT: float = 0.25



const FOOT_FAULT_TOLERANCE: float = 0.04

var phase: Phase = Phase.READY
var foot_faulted: bool = false

var _baseline_z: float = CourtConstants.HALF_COURT_LENGTH
var _end_sign: float = -1.0



func _init(end_sign: float = -1.0) -> void:
	_end_sign = signf(end_sign) if end_sign != 0.0 else -1.0
	_baseline_z = CourtConstants.HALF_COURT_LENGTH




func toss(hand_position: Vector3, toward_net: Vector3) -> BallState:
	phase = Phase.TOSSED
	foot_faulted = false
	var facing: Vector3 = (toward_net * Vector3(1.0, 0.0, 1.0)).normalized()
	var side: Vector3 = Vector3.UP.cross(facing).normalized()
	var release := Vector3(
		hand_position.x, hand_position.y, hand_position.z
	) + facing * TOSS_RELEASE_FORWARD + side * TOSS_RELEASE_SIDE
	release.y = maxf(hand_position.y, TOSS_RELEASE_HEIGHT)
	
	
	var velocity: Vector3 = Vector3.UP * TOSS_SPEED + facing * TOSS_FORWARD_LEAN
	return BallState.new(release, velocity, Vector3.ZERO, 0)



func toss_was_missed(ball: BallState) -> bool:
	return phase == Phase.TOSSED and ball.vel.y < 0.0 and ball.pos.y <= ABANDON_HEIGHT




func register_strike(server_position: Vector3) -> void:
	phase = Phase.STRUCK
	foot_faulted = crossed_baseline(server_position)



func crossed_baseline(server_position: Vector3) -> bool:
	var distance_behind: float = (server_position.z - _baseline_z * _end_sign) * _end_sign
	return distance_behind < -FOOT_FAULT_TOLERANCE


func reset() -> void:
	phase = Phase.READY
	foot_faulted = false

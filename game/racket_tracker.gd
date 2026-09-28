class_name RacketTracker
extends Node3D













const VELOCITY_WINDOW_SECONDS: float = 0.040
const SAMPLE_CAPACITY: int = 16






const DUPLICATE_POSE_EPSILON_SQUARED: float = 1e-12



const TRACKING_STALE_SECONDS: float = 0.060

var _racket: Node3D
var _positions: Array[Vector3] = []
var _times: Array[float] = []
var _elapsed: float = 0.0
var _previous: RacketPose
var _current: RacketPose


func set_racket(racket: Node3D) -> void:
	_racket = racket
	_positions.clear()
	_times.clear()
	_previous = null
	_current = null


func has_pose() -> bool:
	return _previous != null and _current != null


func previous_pose() -> RacketPose:
	return _previous


func current_pose() -> RacketPose:
	return _current




func sample(tick: int) -> void:
	if _racket == null or not is_instance_valid(_racket):
		return
	_elapsed += CourtConstants.FIXED_DT

	var bed_transform: Transform3D = _bed_transform()
	var centre: Vector3 = bed_transform.origin
	var is_fresh: bool = (
		_positions.is_empty()
		or centre.distance_squared_to(_positions[0]) > DUPLICATE_POSE_EPSILON_SQUARED
	)
	if is_fresh:
		_positions.push_front(centre)
		_times.push_front(_elapsed)
		if _positions.size() > SAMPLE_CAPACITY:
			_positions.resize(SAMPLE_CAPACITY)
			_times.resize(SAMPLE_CAPACITY)

	_previous = _current
	_current = RacketPose.new(
		centre,
		-bed_transform.basis.z,
		bed_transform.basis.y,
		_windowed_velocity(),
		tick
	)
	if _previous == null:
		
		
		_previous = _current




func _bed_transform() -> Transform3D:
	var basis: Basis = _racket.global_transform.basis
	var centre: Vector3 = _racket.global_transform.origin
	if _racket.has_method("string_bed_centre"):
		centre = _racket.global_transform * (_racket.call("string_bed_centre") as Vector3)
	var forward: Vector3 = -basis.z
	if _racket.has_method("string_bed_normal"):
		forward = (basis * (_racket.call("string_bed_normal") as Vector3)).normalized()
	var up: Vector3 = basis.y - forward * basis.y.dot(forward)
	if up.length_squared() < CourtConstants.VECTOR_EPSILON:
		up = basis.x - forward * basis.x.dot(forward)
	up = up.normalized()
	return Transform3D(Basis(up.cross(forward).normalized(), up, -forward), centre)




func _windowed_velocity() -> Vector3:
	if _positions.size() < 2:
		return Vector3.ZERO
	if _elapsed - _times[0] > TRACKING_STALE_SECONDS:
		return Vector3.ZERO
	var newest_time: float = _times[0]
	var index: int = 1
	while index < _positions.size() - 1 and newest_time - _times[index] < VELOCITY_WINDOW_SECONDS:
		index += 1
	var span: float = newest_time - _times[index]
	if span < CourtConstants.VECTOR_EPSILON:
		return Vector3.ZERO
	return (_positions[0] - _positions[index]) / span

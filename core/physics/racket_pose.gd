class_name RacketPose
extends RefCounted








var bed_centre: Vector3
var bed_normal: Vector3
var bed_up: Vector3
var linear_velocity: Vector3
var tick: int


func _init(
	centre: Vector3 = Vector3.ZERO,
	normal: Vector3 = Vector3.FORWARD,
	up: Vector3 = Vector3.UP,
	velocity: Vector3 = Vector3.ZERO,
	pose_tick: int = 0
) -> void:
	bed_centre = centre
	bed_normal = normal.normalized() if normal.length_squared() > 0.0 else Vector3.FORWARD
	linear_velocity = velocity
	tick = pose_tick
	
	
	var candidate_up: Vector3 = up - bed_normal * up.dot(bed_normal)
	if candidate_up.length_squared() < CourtConstants.VECTOR_EPSILON:
		candidate_up = Vector3.UP - bed_normal * Vector3.UP.dot(bed_normal)
	if candidate_up.length_squared() < CourtConstants.VECTOR_EPSILON:
		candidate_up = Vector3.FORWARD - bed_normal * Vector3.FORWARD.dot(bed_normal)
	bed_up = candidate_up.normalized()


func bed_right() -> Vector3:
	return bed_up.cross(bed_normal).normalized()




func velocity_at(offset: Vector2, angular_velocity: Vector3) -> Vector3:
	var lever: Vector3 = bed_right() * offset.x + bed_up * offset.y
	return linear_velocity + angular_velocity.cross(lever)


func interpolate_to(other: RacketPose, weight: float) -> RacketPose:
	return RacketPose.new(
		bed_centre.lerp(other.bed_centre, weight),
		bed_normal.slerp(other.bed_normal, weight),
		bed_up.slerp(other.bed_up, weight),
		linear_velocity.lerp(other.linear_velocity, weight),
		tick
	)



static func angular_velocity_between(before: RacketPose, after: RacketPose, dt: float) -> Vector3:
	if dt <= CourtConstants.VECTOR_EPSILON:
		return Vector3.ZERO
	var from := Basis(before.bed_right(), before.bed_up, before.bed_normal)
	var to := Basis(after.bed_right(), after.bed_up, after.bed_normal)
	var delta: Quaternion = (to * from.inverse()).get_rotation_quaternion()
	if delta.w < 0.0:
		delta = -delta
	var axis_length: float = Vector3(delta.x, delta.y, delta.z).length()
	if axis_length < CourtConstants.VECTOR_EPSILON:
		return Vector3.ZERO
	var angle: float = 2.0 * atan2(axis_length, delta.w)
	return Vector3(delta.x, delta.y, delta.z) / axis_length * (angle / dt)

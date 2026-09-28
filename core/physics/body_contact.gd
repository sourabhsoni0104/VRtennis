class_name BodyContact
extends RefCounted














static func sweep_capsule(
	start_pos: Vector3,
	end_pos: Vector3,
	base: Vector3,
	height: float,
	radius: float
) -> float:
	var reach: float = radius + CourtConstants.BALL_RADIUS
	var bottom: float = _segment_bottom(base, radius)
	var top: float = _segment_top(base, height, radius)
	if start_pos.distance_squared_to(_closest_on_axis(start_pos, base, bottom, top)) < reach * reach:
		return 0.0

	var travel: Vector3 = end_pos - start_pos
	var best: float = -1.0
	
	var planar_offset := Vector2(start_pos.x - base.x, start_pos.z - base.z)
	var planar_travel := Vector2(travel.x, travel.z)
	var side: float = _first_root(
		planar_travel.length_squared(),
		planar_offset.dot(planar_travel),
		planar_offset.length_squared() - reach * reach
	)
	if side >= 0.0:
		var side_y: float = start_pos.y + travel.y * side
		if side_y >= bottom and side_y <= top:
			best = side
	
	for cap_y: float in [bottom, top]:
		var offset: Vector3 = start_pos - Vector3(base.x, cap_y, base.z)
		var cap: float = _first_root(
			travel.length_squared(), offset.dot(travel), offset.length_squared() - reach * reach
		)
		if cap >= 0.0 and (best < 0.0 or cap < best):
			best = cap
	return best






static func deflect(s: BallState, base: Vector3, height: float, radius: float) -> void:
	var reach: float = radius + CourtConstants.BALL_RADIUS
	var axis_point: Vector3 = _closest_on_axis(
		s.pos, base, _segment_bottom(base, radius), _segment_top(base, height, radius)
	)
	var offset: Vector3 = s.pos - axis_point
	var tiny: float = CourtConstants.VECTOR_EPSILON * CourtConstants.VECTOR_EPSILON
	var normal: Vector3
	if offset.length_squared() > tiny:
		normal = offset.normalized()
	else:
		
		var planar := Vector3(-s.vel.x, 0.0, -s.vel.z)
		normal = planar.normalized() if planar.length_squared() > tiny else Vector3.BACK
	if offset.length_squared() < reach * reach:
		s.pos = axis_point + normal * (reach + CourtConstants.BODY_SEPARATION_EPSILON)
	BallSim.reflect_off_surface(
		s,
		normal,
		CourtConstants.BODY_COR,
		CourtConstants.BODY_TANGENTIAL_RETENTION,
		CourtConstants.BODY_SPIN_RETENTION
	)


static func _segment_bottom(base: Vector3, radius: float) -> float:
	return base.y + radius


static func _segment_top(base: Vector3, height: float, radius: float) -> float:
	return maxf(base.y + height - radius, _segment_bottom(base, radius))


static func _closest_on_axis(point: Vector3, base: Vector3, bottom: float, top: float) -> Vector3:
	return Vector3(base.x, clampf(point.y, bottom, top), base.z)



static func _first_root(a: float, half_b: float, c: float) -> float:
	if a < CourtConstants.VECTOR_EPSILON * CourtConstants.VECTOR_EPSILON:
		return -1.0
	var discriminant: float = half_b * half_b - a * c
	if discriminant < 0.0:
		return -1.0
	var root: float = (-half_b - sqrt(discriminant)) / a
	if root < 0.0 or root > 1.0:
		return -1.0
	return root

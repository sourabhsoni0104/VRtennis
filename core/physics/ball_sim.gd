class_name BallSim
extends RefCounted



enum Contact { NONE, NET, NET_TAPE, NET_POST, FENCE, GROUND }


static func step(s: BallState, dt: float, court: CourtGeometry) -> BallEvent:
	if dt <= 0.0:
		return BallEvent.none()

	var start_pos: Vector3 = s.pos
	var grounded: bool = s.is_grounded()
	if grounded:
		_advance_rolling(s, dt, court)
		start_pos = s.pos
	else:
		var acceleration: Vector3 = _acceleration(s.vel, s.spin)
		
		s.vel += acceleration * dt
		s.spin *= pow(CourtConstants.SPIN_FLIGHT_RETAINED_PER_SECOND, dt)
	var proposed_pos: Vector3 = start_pos + s.vel * dt

	var contact_event: BallEvent = _resolve_contacts(s, start_pos, proposed_pos, dt, court, grounded)
	s.tick += 1
	if contact_event.type != BallEvent.Type.NONE:
		return contact_event

	s.pos = proposed_pos
	return _check_out_of_play(s)






static func reflect_off_surface(
	s: BallState,
	normal: Vector3,
	cor: float,
	tangential_retention: float,
	spin_retention: float
) -> void:
	var normal_speed: float = s.vel.dot(normal)
	var tangential: Vector3 = s.vel - normal * normal_speed
	if normal_speed < 0.0:
		normal_speed = -cor * normal_speed
	s.vel = tangential * tangential_retention + normal * normal_speed
	s.spin *= spin_retention


static func _check_out_of_play(s: BallState) -> BallEvent:
	var beyond: bool = (
		absf(s.pos.x) > CourtConstants.DOUBLES_HALF_WIDTH + CourtConstants.OUT_OF_PLAY_MARGIN
		or absf(s.pos.z) > CourtConstants.HALF_COURT_LENGTH + CourtConstants.OUT_OF_PLAY_MARGIN
	)
	if not beyond:
		s.left_play = false
		return BallEvent.none()
	if s.left_play:
		return BallEvent.none()
	s.left_play = true
	return BallEvent.new(BallEvent.Type.OUT_OF_PLAY, s.pos, false, &"out")


static func _acceleration(velocity: Vector3, spin: Vector3) -> Vector3:
	var acceleration := Vector3(0.0, -CourtConstants.GRAVITY, 0.0)
	var speed: float = velocity.length()
	if speed < CourtConstants.VECTOR_EPSILON:
		return acceleration

	var spin_rpm: float = spin.length() * CourtConstants.SECONDS_PER_MINUTE / TAU
	var drag_coefficient: float = (
		CourtConstants.HIGH_SPIN_DRAG_COEFFICIENT
		if spin_rpm > CourtConstants.HIGH_SPIN_THRESHOLD_RPM
		else CourtConstants.DRAG_COEFFICIENT
	)
	var dynamic_force: float = _dynamic_force()
	var drag_force: Vector3 = -dynamic_force * drag_coefficient * speed * velocity
	acceleration += drag_force / CourtConstants.BALL_MASS

	var spin_speed: float = spin.length()
	if spin_speed > CourtConstants.VECTOR_EPSILON:
		var spin_parameter: float = CourtConstants.BALL_RADIUS * spin_speed / speed
		var lift_coefficient: float = (
			CourtConstants.LIFT_COEFFICIENT_NUMERATOR * spin_parameter
			/ (1.0 + CourtConstants.LIFT_COEFFICIENT_DENOMINATOR * spin_parameter)
		)
		var magnus_direction: Vector3 = spin.normalized().cross(velocity.normalized())
		var magnus_force: Vector3 = dynamic_force * lift_coefficient * speed * speed * magnus_direction
		acceleration += magnus_force / CourtConstants.BALL_MASS
	return acceleration


static func _dynamic_force() -> float:
	return (
		CourtConstants.AERODYNAMIC_FORCE_FACTOR
		* CourtConstants.AIR_DENSITY
		* CourtConstants.BALL_AREA
	)







static func _advance_rolling(s: BallState, dt: float, court: CourtGeometry) -> void:
	var horizontal := Vector3(s.vel.x, 0.0, s.vel.z)
	var speed: float = horizontal.length()
	var deceleration: float = (
		court.rolling_deceleration()
		+ _dynamic_force() * CourtConstants.DRAG_COEFFICIENT * speed * speed / CourtConstants.BALL_MASS
	)
	var new_speed: float = maxf(speed - deceleration * dt, 0.0)
	if new_speed < CourtConstants.ROLL_STOP_SPEED:
		new_speed = 0.0
	s.vel = horizontal.normalized() * new_speed if speed > CourtConstants.VECTOR_EPSILON else Vector3.ZERO
	s.pos.y = CourtConstants.BALL_RADIUS
	_set_rolling_spin(s)



static func _set_rolling_spin(s: BallState) -> void:
	s.spin = Vector3(
		s.vel.z / CourtConstants.BALL_RADIUS,
		0.0,
		-s.vel.x / CourtConstants.BALL_RADIUS
	)







static func _resolve_contacts(
	s: BallState,
	start_pos: Vector3,
	proposed_pos: Vector3,
	dt: float,
	court: CourtGeometry,
	grounded: bool
) -> BallEvent:
	var best_kind: Contact = Contact.NONE
	var best_fraction: float = INF

	var crosses_net: bool = _crosses_net_plane(start_pos, proposed_pos)
	var fraction: float = _net_fraction(start_pos, proposed_pos, court) if crosses_net else -1.0
	if fraction >= 0.0 and fraction < best_fraction:
		best_kind = Contact.NET
		best_fraction = fraction
	if not crosses_net and not grounded:
		fraction = _tape_fraction(start_pos, proposed_pos, court)
		if fraction >= 0.0 and fraction < best_fraction:
			best_kind = Contact.NET_TAPE
			best_fraction = fraction
	fraction = _post_fraction(start_pos, proposed_pos)
	if fraction >= 0.0 and fraction < best_fraction:
		best_kind = Contact.NET_POST
		best_fraction = fraction
	fraction = _fence_fraction(start_pos, proposed_pos)
	if fraction >= 0.0 and fraction < best_fraction:
		best_kind = Contact.FENCE
		best_fraction = fraction
	if not grounded:
		fraction = _ground_fraction(s, start_pos, proposed_pos)
		if fraction >= 0.0 and fraction < best_fraction:
			best_kind = Contact.GROUND
			best_fraction = fraction

	match best_kind:
		Contact.NET:
			return _apply_net(s, start_pos, proposed_pos, best_fraction, dt, court)
		Contact.NET_TAPE:
			return _apply_tape(s, start_pos, proposed_pos, best_fraction, dt, court)
		Contact.NET_POST:
			return _apply_post(s, start_pos, proposed_pos, best_fraction, dt)
		Contact.FENCE:
			return _apply_fence(s, start_pos, proposed_pos, best_fraction, dt)
		Contact.GROUND:
			return _apply_ground(s, start_pos, proposed_pos, best_fraction, dt, court)
	return BallEvent.none()





static func _ground_fraction(s: BallState, start_pos: Vector3, proposed_pos: Vector3) -> float:
	var radius: float = CourtConstants.BALL_RADIUS
	if s.vel.y >= 0.0 or start_pos.y - radius > 0.0 and proposed_pos.y - radius > 0.0:
		return -1.0
	var denominator: float = start_pos.y - proposed_pos.y
	if denominator > CourtConstants.VECTOR_EPSILON:
		return clampf((start_pos.y - radius) / denominator, 0.0, 1.0)
	return 0.0


static func _apply_ground(
	s: BallState,
	start_pos: Vector3,
	proposed_pos: Vector3,
	contact_fraction: float,
	dt: float,
	court: CourtGeometry
) -> BallEvent:
	var radius: float = CourtConstants.BALL_RADIUS
	var contact: Vector3 = start_pos.lerp(proposed_pos, contact_fraction)
	contact.y = radius

	_apply_bounce(s, court)
	var remaining_time: float = dt * (1.0 - contact_fraction)
	s.pos = contact + s.vel * remaining_time
	s.pos.y = maxf(s.pos.y, radius)
	return BallEvent.new(
		BallEvent.Type.BOUNCE,
		contact,
		court.is_landing_in_bounds(contact),
		court.landing_zone(contact)
	)


static func _apply_bounce(s: BallState, court: CourtGeometry) -> void:
	var incoming_vertical_speed: float = absf(s.vel.y)
	s.vel.y = court.vertical_cor() * incoming_vertical_speed

	
	
	var slip := Vector2(
		s.vel.x + CourtConstants.BALL_RADIUS * s.spin.z,
		s.vel.z - CourtConstants.BALL_RADIUS * s.spin.x
	)
	if slip.length_squared() > CourtConstants.SLIP_EPSILON_SQUARED:
		var rolling_delta: Vector2 = -CourtConstants.ROLLING_LINEAR_IMPULSE_FACTOR * slip
		var max_delta: float = (
			court.friction() * (1.0 + court.vertical_cor()) * incoming_vertical_speed
		)
		var velocity_delta: Vector2 = rolling_delta.limit_length(max_delta)
		s.vel.x += velocity_delta.x
		s.vel.z += velocity_delta.y
		s.spin.z += CourtConstants.ROLLING_ANGULAR_IMPULSE_FACTOR * velocity_delta.x / CourtConstants.BALL_RADIUS
		s.spin.x -= CourtConstants.ROLLING_ANGULAR_IMPULSE_FACTOR * velocity_delta.y / CourtConstants.BALL_RADIUS
	s.spin *= CourtConstants.SPIN_BOUNCE_RETENTION

	if s.vel.y < CourtConstants.GROUND_REST_SPEED:
		
		s.vel.y = 0.0
		_set_rolling_spin(s)





static func _crosses_net_plane(start_pos: Vector3, proposed_pos: Vector3) -> bool:
	return not (
		start_pos.z == 0.0 or proposed_pos.z == 0.0 or signf(start_pos.z) == signf(proposed_pos.z)
	)




static func _net_fraction(start_pos: Vector3, proposed_pos: Vector3, court: CourtGeometry) -> float:
	var crossing_fraction: float = clampf(-start_pos.z / (proposed_pos.z - start_pos.z), 0.0, 1.0)
	var crossing: Vector3 = start_pos.lerp(proposed_pos, crossing_fraction)
	var clearance: float = crossing.y - CourtConstants.BALL_RADIUS
	if clearance >= court.net_height(crossing.x):
		return -1.0
	return crossing_fraction


static func _apply_net(
	s: BallState,
	start_pos: Vector3,
	proposed_pos: Vector3,
	crossing_fraction: float,
	dt: float,
	court: CourtGeometry
) -> BallEvent:
	var crossing: Vector3 = start_pos.lerp(proposed_pos, crossing_fraction)
	var clearance: float = crossing.y - CourtConstants.BALL_RADIUS
	var net_height: float = court.net_height(crossing.x)

	if clearance >= net_height - CourtConstants.NET_CORD_BAND:
		var dribbles_over: bool = _net_roll(s.tick) < CourtConstants.NET_DRIBBLE_CHANCE
		if dribbles_over:
			s.vel.z *= CourtConstants.NET_DRIBBLE_SPEED_SCALE
		else:
			s.vel.z *= -CourtConstants.NET_DRIBBLE_SPEED_SCALE
		s.vel.y = CourtConstants.NET_CORD_UPWARD_SPEED
		var direction: float = signf(s.vel.z)
		if direction == 0.0:
			direction = signf(proposed_pos.z - start_pos.z)
		crossing.z = direction * CourtConstants.NET_POSITION_EPSILON
		var remaining_time: float = dt * (1.0 - crossing_fraction)
		s.pos = crossing + s.vel * remaining_time
		return BallEvent.new(BallEvent.Type.NET_CORD, crossing)

	
	s.pos = crossing
	s.pos.z = signf(start_pos.z) * CourtConstants.NET_POSITION_EPSILON
	s.vel.z = 0.0
	s.vel.y = minf(s.vel.y, 0.0)
	return BallEvent.new(BallEvent.Type.NET_STOP, s.pos)





static func _tape_fraction(start_pos: Vector3, proposed_pos: Vector3, court: CourtGeometry) -> float:
	var radius: float = CourtConstants.BALL_RADIUS
	if absf(start_pos.x) > CourtConstants.NET_POST_X and absf(proposed_pos.x) > CourtConstants.NET_POST_X:
		return -1.0
	if minf(start_pos.z, proposed_pos.z) > radius or maxf(start_pos.z, proposed_pos.z) < -radius:
		return -1.0
	var top: float = court.net_height(start_pos.x)
	var offset := Vector2(start_pos.y - top, start_pos.z)
	var travel := Vector2(proposed_pos.y - start_pos.y, proposed_pos.z - start_pos.z)
	var c: float = offset.length_squared() - radius * radius
	var fraction: float = 0.0
	if c > 0.0:
		var a: float = travel.length_squared()
		if a < CourtConstants.VECTOR_EPSILON:
			return -1.0
		var half_b: float = offset.dot(travel)
		var discriminant: float = half_b * half_b - a * c
		if discriminant < 0.0:
			return -1.0
		fraction = (-half_b - sqrt(discriminant)) / a
		if fraction < 0.0 or fraction > 1.0:
			return -1.0
	var contact: Vector3 = start_pos.lerp(proposed_pos, fraction)
	if absf(contact.x) > CourtConstants.NET_POST_X:
		return -1.0
	var normal := Vector2(contact.y - court.net_height(contact.x), contact.z)
	if normal.length_squared() < CourtConstants.VECTOR_EPSILON * CourtConstants.VECTOR_EPSILON:
		return -1.0
	normal = normal.normalized()
	if normal.x < CourtConstants.NET_TAPE_TOP_NORMAL_MIN_Y or travel.dot(normal) >= 0.0:
		return -1.0
	return fraction


static func _apply_tape(
	s: BallState,
	start_pos: Vector3,
	proposed_pos: Vector3,
	contact_fraction: float,
	dt: float,
	court: CourtGeometry
) -> BallEvent:
	var contact: Vector3 = start_pos.lerp(proposed_pos, contact_fraction)
	var normal := Vector3(0.0, contact.y - court.net_height(contact.x), contact.z).normalized()
	reflect_off_surface(
		s,
		normal,
		CourtConstants.NET_TAPE_COR,
		CourtConstants.NET_TAPE_TANGENTIAL_RETENTION,
		CourtConstants.SPIN_BOUNCE_RETENTION
	)
	var side: float = signf(contact.z)
	if side == 0.0:
		
		var travel: float = signf(s.vel.z)
		if travel == 0.0:
			travel = 1.0
		side = travel if _net_roll(s.tick) < CourtConstants.NET_DRIBBLE_CHANCE else -travel
		contact.z = side * CourtConstants.NET_POSITION_EPSILON
	if absf(s.vel.z) < CourtConstants.NET_TAPE_ROLL_OFF_SPEED:
		
		s.vel.z = side * CourtConstants.NET_TAPE_ROLL_OFF_SPEED
	s.pos = contact + s.vel * dt * (1.0 - contact_fraction)
	return BallEvent.new(BallEvent.Type.NET_CORD, contact)





static func _post_fraction(start_pos: Vector3, proposed_pos: Vector3) -> float:
	var reach: float = CourtConstants.NET_POST_RADIUS + CourtConstants.BALL_RADIUS
	if minf(start_pos.y, proposed_pos.y) > CourtConstants.NET_POST_HEIGHT + CourtConstants.BALL_RADIUS:
		return -1.0
	if minf(start_pos.z, proposed_pos.z) > reach or maxf(start_pos.z, proposed_pos.z) < -reach:
		return -1.0
	var best: float = -1.0
	for axis_x: float in [-CourtConstants.NET_POST_X, CourtConstants.NET_POST_X]:
		if (
			minf(start_pos.x, proposed_pos.x) > axis_x + reach
			or maxf(start_pos.x, proposed_pos.x) < axis_x - reach
		):
			continue
		var fraction: float = _sweep_post(start_pos, proposed_pos, axis_x)
		if fraction >= 0.0 and (best < 0.0 or fraction < best):
			best = fraction
	return best





static func _sweep_post(start_pos: Vector3, proposed_pos: Vector3, axis_x: float) -> float:
	var travel: Vector3 = proposed_pos - start_pos
	var spacing: float = CourtConstants.BALL_RADIUS * CourtConstants.SWEEP_SAMPLE_SPACING_RADII
	var samples: int = clampi(ceili(travel.length() / spacing), 1, CourtConstants.SWEEP_MAX_SAMPLES)
	var previous: float = 0.0
	for index: int in range(samples + 1):
		var fraction: float = float(index) / float(samples)
		if not _touches_post(start_pos.lerp(proposed_pos, fraction), axis_x):
			previous = fraction
			continue
		var touching: float = fraction
		if index > 0:
			for iteration: int in range(CourtConstants.SWEEP_BISECTION_ITERATIONS):
				var middle: float = lerpf(previous, touching, CourtConstants.SWEEP_BISECTION_SPLIT)
				if _touches_post(start_pos.lerp(proposed_pos, middle), axis_x):
					touching = middle
				else:
					previous = middle
		var contact: Vector3 = start_pos.lerp(proposed_pos, touching)
		if travel.dot(_post_normal(contact, axis_x)) >= 0.0:
			return -1.0
		return touching
	return -1.0



static func _closest_on_post(point: Vector3, axis_x: float) -> Vector3:
	var planar := Vector2(point.x - axis_x, point.z).limit_length(CourtConstants.NET_POST_RADIUS)
	return Vector3(axis_x + planar.x, clampf(point.y, 0.0, CourtConstants.NET_POST_HEIGHT), planar.y)


static func _touches_post(centre: Vector3, axis_x: float) -> bool:
	var radius: float = CourtConstants.BALL_RADIUS
	return centre.distance_squared_to(_closest_on_post(centre, axis_x)) <= radius * radius


static func _post_normal(centre: Vector3, axis_x: float) -> Vector3:
	var offset: Vector3 = centre - _closest_on_post(centre, axis_x)
	if offset.length_squared() > CourtConstants.VECTOR_EPSILON * CourtConstants.VECTOR_EPSILON:
		return offset.normalized()
	var planar := Vector3(centre.x - axis_x, 0.0, centre.z)
	if planar.length_squared() > CourtConstants.VECTOR_EPSILON * CourtConstants.VECTOR_EPSILON:
		return planar.normalized()
	return Vector3.UP


static func _apply_post(
	s: BallState,
	start_pos: Vector3,
	proposed_pos: Vector3,
	contact_fraction: float,
	dt: float
) -> BallEvent:
	var contact: Vector3 = start_pos.lerp(proposed_pos, contact_fraction)
	var axis_x: float = signf(contact.x) * CourtConstants.NET_POST_X
	reflect_off_surface(
		s,
		_post_normal(contact, axis_x),
		CourtConstants.NET_POST_COR,
		CourtConstants.NET_POST_TANGENTIAL_RETENTION,
		CourtConstants.NET_POST_SPIN_RETENTION
	)
	s.pos = contact + s.vel * dt * (1.0 - contact_fraction)
	s.pos.y = maxf(s.pos.y, CourtConstants.BALL_RADIUS)
	return BallEvent.new(BallEvent.Type.NET_POST, contact, false, &"out")





static func _fence_fraction(start_pos: Vector3, proposed_pos: Vector3) -> float:
	var best: float = -1.0
	for direction: float in [-1.0, 1.0]:
		var fraction: float = _wall_fraction(
			start_pos, proposed_pos, direction, Vector3.AXIS_X, CourtConstants.FENCE_HALF_WIDTH
		)
		if fraction >= 0.0 and (best < 0.0 or fraction < best):
			best = fraction
		fraction = _wall_fraction(
			start_pos, proposed_pos, direction, Vector3.AXIS_Z, CourtConstants.FENCE_HALF_LENGTH
		)
		if fraction >= 0.0 and (best < 0.0 or fraction < best):
			best = fraction
	return best





static func _wall_fraction(
	start_pos: Vector3,
	proposed_pos: Vector3,
	direction: float,
	axis: int,
	half_extent: float
) -> float:
	var start_depth: float = direction * start_pos[axis]
	var end_depth: float = direction * proposed_pos[axis]
	var contact_depth: float = half_extent - CourtConstants.BALL_RADIUS
	if start_depth >= half_extent or end_depth <= start_depth or end_depth < contact_depth:
		return -1.0
	var fraction: float = 0.0
	if start_depth < contact_depth:
		fraction = (contact_depth - start_depth) / (end_depth - start_depth)
	var contact: Vector3 = start_pos.lerp(proposed_pos, fraction)
	if contact.y >= CourtConstants.FENCE_HEIGHT:
		return -1.0
	var other_axis: int = Vector3.AXIS_Z if axis == Vector3.AXIS_X else Vector3.AXIS_X
	var other_extent: float = (
		CourtConstants.FENCE_HALF_LENGTH if axis == Vector3.AXIS_X else CourtConstants.FENCE_HALF_WIDTH
	)
	if absf(contact[other_axis]) > other_extent:
		return -1.0
	return fraction


static func _apply_fence(
	s: BallState,
	start_pos: Vector3,
	proposed_pos: Vector3,
	contact_fraction: float,
	dt: float
) -> BallEvent:
	var contact: Vector3 = start_pos.lerp(proposed_pos, contact_fraction)
	var gap_x: float = CourtConstants.FENCE_HALF_WIDTH - absf(contact.x)
	var gap_z: float = CourtConstants.FENCE_HALF_LENGTH - absf(contact.z)
	var normal: Vector3 = (
		Vector3(-signf(contact.x), 0.0, 0.0) if gap_x < gap_z else Vector3(0.0, 0.0, -signf(contact.z))
	)
	reflect_off_surface(
		s,
		normal,
		CourtConstants.FENCE_COR,
		CourtConstants.FENCE_TANGENTIAL_RETENTION,
		CourtConstants.FENCE_SPIN_RETENTION
	)
	s.pos = contact + s.vel * dt * (1.0 - contact_fraction)
	s.pos.y = maxf(s.pos.y, CourtConstants.BALL_RADIUS)
	return BallEvent.new(BallEvent.Type.FENCE, contact, false, &"out")


static func _net_roll(tick: int) -> float:
	var rng := DeterministicRng.new(tick ^ CourtConstants.NET_RNG_SALT)
	return rng.next_float()

class_name RacketContact
extends RefCounted

static func hit(ball: BallState, swing: SwingParams) -> BallState:
	var result: BallState = ball.duplicate_state()
	var timing: float = clampf(
		1.0 - absf(swing.timing_error_ms) / CourtConstants.RACKET_TIMING_WINDOW_MS,
		0.0,
		1.0
	)
	var base_speed: float = _base_speed(swing.type)
	var power_scale: float = 0.0
	if _is_serve(swing.type):
		var serve_power: float = clampf(swing.power, 0.0, 1.0)
		if swing.second_serve:
			serve_power = minf(serve_power, CourtConstants.SECOND_SERVE_POWER_CAP)
		power_scale = serve_power
	else:
		power_scale = (
			CourtConstants.RACKET_MIN_PACE_SCALE
			+ CourtConstants.RACKET_POWER_SCALE_RANGE * clampf(swing.power, 0.0, 1.0)
		)
	var pace: float = base_speed * power_scale * (
		CourtConstants.RACKET_MIN_PACE_SCALE + CourtConstants.RACKET_POWER_SCALE_RANGE * timing
	)

	var seed: int = _contact_seed(ball, swing)
	var rng := DeterministicRng.new(seed)
	var yaw_degrees: float = (
		swing.aim.x * CourtConstants.RACKET_MAX_AIM_YAW_DEGREES
		* (CourtConstants.RACKET_AIM_TIMING_BASE + CourtConstants.RACKET_AIM_TIMING_BASE * timing)
		+ rng.gaussian() * (1.0 - timing) * CourtConstants.RACKET_MISHIT_YAW_STD_DEGREES
	)
	var launch_degrees: float = (
		_launch_degrees(swing.type)
		+ swing.aim.y * CourtConstants.RACKET_AIM_LAUNCH_DEGREES
		+ rng.gaussian() * (1.0 - timing) * CourtConstants.RACKET_MISHIT_LAUNCH_STD_DEGREES
	)
	if swing.contact_height < CourtConstants.LOW_CONTACT_HEIGHT:
		launch_degrees += CourtConstants.LOW_CONTACT_LAUNCH_ADDITION_DEGREES
		pace *= CourtConstants.LOW_CONTACT_PACE_SCALE
	elif swing.contact_height > CourtConstants.OVERHEAD_CONTACT_HEIGHT and not _is_serve(swing.type):
		launch_degrees -= CourtConstants.OVERHEAD_LAUNCH_REDUCTION_DEGREES
		pace *= CourtConstants.OVERHEAD_PACE_SCALE

	var horizontal: Vector3 = swing.player_facing * Vector3(1.0, 0.0, 1.0)
	if horizontal.length_squared() < CourtConstants.VECTOR_EPSILON:
		horizontal = Vector3.FORWARD
	horizontal = horizontal.normalized().rotated(Vector3.UP, deg_to_rad(yaw_degrees))
	var launch_radians: float = deg_to_rad(launch_degrees)
	result.vel = Vector3(
		horizontal.x * cos(launch_radians),
		sin(launch_radians),
		horizontal.z * cos(launch_radians)
	) * pace

	var spin_axis: Vector3 = Vector3.UP.cross(horizontal).normalized()
	if absf(swing.timing_error_ms) >= CourtConstants.RACKET_TIMING_WINDOW_MS:
		spin_axis = Vector3(rng.gaussian(), rng.gaussian(), rng.gaussian()).normalized()
	result.spin = (
		spin_axis * _spin_rpm(swing.type) * TAU / CourtConstants.SECONDS_PER_MINUTE
	)
	return result


static func _base_speed(type: SwingParams.ShotType) -> float:
	match type:
		SwingParams.ShotType.TOPSPIN:
			return CourtConstants.TOPSPIN_SPEED
		SwingParams.ShotType.SLICE:
			return CourtConstants.SLICE_SPEED
		SwingParams.ShotType.LOB:
			return CourtConstants.LOB_SPEED
		SwingParams.ShotType.DROP:
			return CourtConstants.DROP_SPEED
		SwingParams.ShotType.SERVE_FLAT:
			return CourtConstants.FLAT_SERVE_SPEED
		SwingParams.ShotType.SERVE_KICK:
			return CourtConstants.KICK_SERVE_SPEED
		_:
			return CourtConstants.FLAT_SPEED


static func _spin_rpm(type: SwingParams.ShotType) -> float:
	match type:
		SwingParams.ShotType.TOPSPIN:
			return CourtConstants.TOPSPIN_RPM
		SwingParams.ShotType.SLICE:
			return CourtConstants.SLICE_SPIN_RPM
		SwingParams.ShotType.LOB:
			return CourtConstants.LOB_SPIN_RPM
		SwingParams.ShotType.DROP:
			return CourtConstants.DROP_SPIN_RPM
		SwingParams.ShotType.SERVE_KICK:
			return CourtConstants.KICK_SERVE_SPIN_RPM
		_:
			return CourtConstants.FLAT_SPIN_RPM


static func _launch_degrees(type: SwingParams.ShotType) -> float:
	match type:
		SwingParams.ShotType.TOPSPIN:
			return CourtConstants.TOPSPIN_LAUNCH_DEGREES
		SwingParams.ShotType.SLICE:
			return CourtConstants.SLICE_LAUNCH_DEGREES
		SwingParams.ShotType.LOB:
			return CourtConstants.LOB_LAUNCH_DEGREES
		SwingParams.ShotType.DROP:
			return CourtConstants.DROP_LAUNCH_DEGREES
		SwingParams.ShotType.SERVE_FLAT, SwingParams.ShotType.SERVE_KICK:
			return CourtConstants.SERVE_LAUNCH_DEGREES
		_:
			return CourtConstants.FLAT_LAUNCH_DEGREES


static func _is_serve(type: SwingParams.ShotType) -> bool:
	return type == SwingParams.ShotType.SERVE_FLAT or type == SwingParams.ShotType.SERVE_KICK


static func _contact_seed(ball: BallState, swing: SwingParams) -> int:
	var seed: int = ball.tick * CourtConstants.CONTACT_TICK_HASH
	seed ^= int(swing.type) * CourtConstants.CONTACT_TYPE_HASH
	seed ^= int(round(
		swing.timing_error_ms * CourtConstants.CONTACT_TIMING_QUANTIZATION
	)) * CourtConstants.CONTACT_TIMING_HASH
	seed ^= int(round(
		swing.aim.x * CourtConstants.CONTACT_AIM_QUANTIZATION
	)) * CourtConstants.CONTACT_AIM_X_HASH
	seed ^= int(round(
		swing.aim.y * CourtConstants.CONTACT_AIM_QUANTIZATION
	)) * CourtConstants.CONTACT_AIM_Y_HASH
	return seed & CourtConstants.RNG_MASK

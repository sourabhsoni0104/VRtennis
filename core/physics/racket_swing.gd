class_name RacketSwing
extends RefCounted
























const STRING_BED_HALF_WIDTH: float = 0.1110
const STRING_BED_HALF_HEIGHT: float = 0.1535



const SWEET_SPOT_FRACTION: float = 0.55



const SWEET_SPOT_OFFSET_Y: float = -0.020



const FRAME_BAND_FRACTION: float = 1.16



const REFERENCE_HEAD_SPEED: float = 18.0
const MINIMUM_HEAD_SPEED: float = 1.2




const SWEEP_SUBSTEPS: int = 8



const TOPSPIN_PATH_SPEED: float = 2.2
const SLICE_PATH_SPEED: float = -1.6



const LOB_FACE_PITCH_DEGREES: float = 30.0
const LOB_MAXIMUM_HEAD_SPEED: float = 9.0
const DROP_MAXIMUM_HEAD_SPEED: float = 4.5




static func solve_contact(
	previous_pos: Vector3,
	current_pos: Vector3,
	before: RacketPose,
	after: RacketPose
) -> SwingContact:
	var radius: float = CourtConstants.BALL_RADIUS
	var previous_distance: float = INF
	for step in range(SWEEP_SUBSTEPS + 1):
		var weight: float = float(step) / float(SWEEP_SUBSTEPS)
		var pose: RacketPose = before.interpolate_to(after, weight)
		var ball_at: Vector3 = previous_pos.lerp(current_pos, weight)
		var relative: Vector3 = ball_at - pose.bed_centre
		var distance: float = relative.dot(pose.bed_normal)

		
		
		var touching: bool = absf(distance) <= radius
		var crossed: bool = previous_distance != INF and signf(distance) != signf(previous_distance)
		if not touching and not crossed:
			previous_distance = distance
			continue

		var offset := Vector2(relative.dot(pose.bed_right()), relative.dot(pose.bed_up))
		var region: SwingContact.Region = _classify(offset)
		if region == SwingContact.Region.MISS:
			previous_distance = distance
			continue

		var angular: Vector3 = RacketPose.angular_velocity_between(
			before, after, CourtConstants.FIXED_DT
		)
		return SwingContact.new(
			region,
			ball_at - pose.bed_normal * distance,
			offset,
			weight,
			pose.velocity_at(offset, angular),
			pose
		)
	return SwingContact.miss()


static func _classify(offset: Vector2) -> SwingContact.Region:
	
	var normalised := Vector2(
		offset.x / STRING_BED_HALF_WIDTH,
		(offset.y - SWEET_SPOT_OFFSET_Y) / STRING_BED_HALF_HEIGHT
	)
	var radius: float = normalised.length()
	if radius <= SWEET_SPOT_FRACTION:
		return SwingContact.Region.SWEET_SPOT
	if radius <= 1.0:
		return SwingContact.Region.OUTER_STRINGS
	if radius <= FRAME_BAND_FRACTION:
		return SwingContact.Region.FRAME
	return SwingContact.Region.MISS





static func to_swing_params(
	contact: SwingContact,
	toward_net: Vector3,
	shot_type: SwingParams.ShotType = SwingParams.ShotType.FLAT,
	classify_type: bool = true
) -> SwingParams:
	var swing := SwingParams.new()
	if not contact.occurred():
		return swing

	var pose: RacketPose = contact.pose
	var head_speed: float = contact.bed_velocity.length()
	swing.power = clampf(head_speed / REFERENCE_HEAD_SPEED, 0.0, 1.0)
	swing.contact_height = contact.point.y
	swing.timing_error_ms = _timing_error(contact)

	
	
	var face: Vector3 = pose.bed_normal
	var horizontal_face: Vector3 = (face * Vector3(1.0, 0.0, 1.0))
	if horizontal_face.length_squared() < CourtConstants.VECTOR_EPSILON:
		horizontal_face = toward_net * Vector3(1.0, 0.0, 1.0)
	swing.player_facing = horizontal_face.normalized()

	
	
	var path: Vector3 = contact.bed_velocity
	var lateral: float = path.dot(pose.bed_right())
	swing.aim = Vector2(
		clampf(lateral / REFERENCE_HEAD_SPEED, -1.0, 1.0),
		clampf(_face_pitch_degrees(face) / CourtConstants.RACKET_AIM_LAUNCH_DEGREES, -1.0, 1.0)
	)

	swing.type = (
		_classify_shot(face, path, head_speed) if classify_type else shot_type
	)
	return swing






static func _timing_error(contact: SwingContact) -> float:
	var window: float = CourtConstants.RACKET_TIMING_WINDOW_MS
	match contact.region:
		SwingContact.Region.FRAME:
			return window
		SwingContact.Region.OUTER_STRINGS:
			var normalised := Vector2(
				contact.offset.x / STRING_BED_HALF_WIDTH,
				(contact.offset.y - SWEET_SPOT_OFFSET_Y) / STRING_BED_HALF_HEIGHT
			)
			var excess: float = (
				(normalised.length() - SWEET_SPOT_FRACTION)
				/ maxf(1.0 - SWEET_SPOT_FRACTION, CourtConstants.VECTOR_EPSILON)
			)
			return clampf(excess, 0.0, 1.0) * window
		_:
			return 0.0


static func _face_pitch_degrees(face: Vector3) -> float:
	return rad_to_deg(asin(clampf(face.y, -1.0, 1.0)))





static func _classify_shot(
	face: Vector3, path: Vector3, head_speed: float
) -> SwingParams.ShotType:
	var pitch: float = _face_pitch_degrees(face)
	if head_speed < MINIMUM_HEAD_SPEED:
		return SwingParams.ShotType.DROP
	if pitch >= LOB_FACE_PITCH_DEGREES and head_speed <= LOB_MAXIMUM_HEAD_SPEED:
		return SwingParams.ShotType.LOB
	if path.y <= SLICE_PATH_SPEED and pitch > 0.0:
		return (
			SwingParams.ShotType.DROP
			if head_speed <= DROP_MAXIMUM_HEAD_SPEED
			else SwingParams.ShotType.SLICE
		)
	if path.y >= TOPSPIN_PATH_SPEED:
		return SwingParams.ShotType.TOPSPIN
	return SwingParams.ShotType.FLAT

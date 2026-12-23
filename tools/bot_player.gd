class_name BotPlayer
extends RefCounted


















const MAX_LOOKAHEAD_TICKS: int = 1200


const MAX_SHOT_EVAL_TICKS: int = 900







const SHOT_EVAL_DT: float = 1.0 / 40.0


const STRIKE_HEIGHT: float = 1.00




const MAX_STRIKE_DEPTH: float = 2.0



const MAX_RISING_CONTACT_HEIGHT: float = 2.30




const MAX_CHASE_DEPTH: float = 3.5
const MAX_CHASE_WIDTH: float = 2.5


const CONTACT_WINDOW_TICKS: int = 1


const STANCE_DEPTH_OFFSET: float = 0.35


const RECOVERY_DEPTH_OFFSET: float = 0.40


const CROSSCOURT_BIAS: float = 0.72


const SAFE_LATERAL_FRACTION: float = 0.52
const LOW_MARGIN_LATERAL_FRACTION: float = 0.84


const SAFE_TARGET_DEPTH: float = 7.2
const LOW_MARGIN_TARGET_DEPTH: float = 9.8
const ATTACK_TARGET_DEPTH: float = 9.0
const LOB_TARGET_DEPTH: float = 8.6


const SHORT_BALL_DEPTH: float = 5.0





const STRETCHED_LATERAL: float = 4.0


const STRETCHED_REACH_FRACTION: float = 0.80


const DEEP_CONTACT_DEPTH: float = 13.4


const LOB_MIN_CONTACT_HEIGHT: float = 0.65


const POWER_CANDIDATES: Array[float] = [0.30, 0.45, 0.60, 0.75, 0.90, 1.00]
const LAUNCH_CANDIDATES: Array[float] = [-1.0, -0.4, 0.2, 0.8]
const SERVE_POWER_CANDIDATES: Array[float] = [0.55, 0.70, 0.85, 1.00]
const SECOND_SERVE_POWER_CANDIDATES: Array[float] = [0.50, 0.60, 0.70, 0.80]
const SERVE_LAUNCH_CANDIDATES: Array[float] = [-0.8, -0.4, 0.0, 0.4, 0.8]


const OUT_PENALTY: float = 60.0
const NET_PENALTY: float = 120.0
const NO_LANDING_PENALTY: float = 240.0


const SERVE_CONTACT_HEIGHT: float = 2.80
const SERVE_STANCE_X: float = 1.30
const RECEIVE_STANCE_X: float = 2.90
const SERVE_STANCE_BEHIND_BASELINE: float = 0.10
const SERVE_TARGET_X: float = 1.90
const SERVE_TARGET_DEPTH: float = 4.80
const SECOND_SERVE_TARGET_DEPTH: float = 4.00
const SECOND_SERVE_ERROR_SCALE: float = 0.55
const SECOND_SERVE_MAX_POWER: float = 0.80



const SERVE_TYPE_PREFERENCE_MARGIN: float = 0.30



const LAUNCH_ERROR_FRACTION: float = 0.50


const MAX_TIMING_ERROR_MS: float = 75.0


const BOT_IDENTITY_HASH: int = 40503509
const DECISION_SALT: int = 0x424f54
const SERVE_SALT: int = 0x53525600

var bot_id: int
var end_sign: int
var difficulty: BotDifficulty
var second_serve: bool = false

var _court: CourtGeometry
var _ready_tick: int = 0
var _bounced_on_my_side: bool = false


var _cache_key: String = ""
var _cache_value: Dictionary = {}


func _init(
	identity: int = 0,
	bot_end_sign: int = 1,
	level: int = BotDifficulty.LEVEL_MIN,
	court: CourtGeometry = null
) -> void:
	bot_id = identity
	end_sign = 1 if bot_end_sign >= 0 else -1
	difficulty = BotDifficulty.for_level(level)
	_court = court if court != null else CourtGeometry.new()



func baseline_z() -> float:
	return float(end_sign) * CourtConstants.HALF_COURT_LENGTH



func recovery_position() -> Vector3:
	return Vector3(
		0.0,
		0.0,
		float(end_sign) * (CourtConstants.HALF_COURT_LENGTH + RECOVERY_DEPTH_OFFSET)
	)



## Where to stand to receive a serve: diagonally across, in line with the box it must land in.
func receive_position(deuce_court: bool) -> Vector3:
	var side: float = 1.0 if deuce_court else -1.0
	return Vector3(
		float(end_sign) * side * RECEIVE_STANCE_X, 0.0, baseline_z() + float(end_sign) * RECOVERY_DEPTH_OFFSET
	)


func reset_point() -> void:
	second_serve = false
	_ready_tick = 0
	_bounced_on_my_side = false



func register_fault() -> void:
	second_serve = true




func notify_opponent_contact(contact_tick: int) -> void:
	_ready_tick = contact_tick + difficulty.reaction_ticks
	_bounced_on_my_side = false





func notify_own_contact(contact_tick: int) -> void:
	_ready_tick = contact_tick
	_bounced_on_my_side = false





func notify_bounce(bounce_position: Vector3) -> void:
	if signf(bounce_position.z) == float(end_sign):
		_bounced_on_my_side = true



func has_ball_bounced() -> bool:
	return _bounced_on_my_side
















func predict_strike(ball: BallState, already_bounced: bool = false) -> Dictionary:
	var result: Dictionary = {
		"valid": false,
		"pos": Vector3.ZERO,
		"tick": ball.tick,
		"bounce_pos": Vector3.ZERO,
		"bounced": already_bounced,
		"in_bounds": already_bounced,
	}
	if not already_bounced and _is_ball_leaving(ball):
		return result
	var sim: BallState = ball.duplicate_state()
	var has_bounced: bool = already_bounced
	var elapsed: int = 0
	while elapsed < MAX_LOOKAHEAD_TICKS:
		var event: BallEvent = BallSim.step(sim, CourtConstants.FIXED_DT, _court)
		elapsed += 1
		if event.type == BallEvent.Type.OUT_OF_PLAY or event.type == BallEvent.Type.NET_STOP:
			return result
		if event.type == BallEvent.Type.BOUNCE:
			if signf(event.pos.z) != float(end_sign):
				
				return result
			if has_bounced:
				
				return result
			has_bounced = true
			result["bounced"] = true
			result["bounce_pos"] = event.pos
			result["in_bounds"] = event.in_bounds
			if not event.in_bounds:
				
				return result
		if has_bounced and _is_out_of_chase_range(sim.pos):
			return result
		if has_bounced and _is_strike_point(sim):
			result["valid"] = true
			result["pos"] = sim.pos
			result["tick"] = sim.tick
			return result
	return result





func desired_position(ball: BallState, current_position: Vector3, tick: int) -> Vector3:
	if tick < _ready_tick:
		return current_position
	return _step_towards(current_position, _station(ball))



func target_station(ball: BallState) -> Vector3:
	return _station(ball)




func can_strike(ball: BallState, current_position: Vector3) -> bool:
	var prediction: Dictionary = _prediction(ball)
	if not bool(prediction["valid"]):
		return false
	if int(prediction["tick"]) - ball.tick > CONTACT_WINDOW_TICKS:
		return false
	return _horizontal_distance(current_position, prediction["pos"]) <= difficulty.reach




func choose_shot(ball: BallState, current_position: Vector3) -> SwingParams:
	var prediction: Dictionary = _prediction(ball)
	var contact: Vector3 = prediction["pos"] if bool(prediction["valid"]) else ball.pos
	var rng := DeterministicRng.new(_seed(ball.tick, DECISION_SALT))

	var disciplined: bool = rng.next_float() < difficulty.shot_quality
	var low_margin: bool = rng.next_float() < difficulty.low_margin_chance
	var crosscourt_roll: float = rng.next_float()
	var crosscourt: bool = crosscourt_roll < (CROSSCOURT_BIAS if disciplined else 0.5)

	var stretched: bool = (
		absf(contact.x) > STRETCHED_LATERAL
		or contact.y < CourtConstants.LOW_CONTACT_HEIGHT
		or (
			_horizontal_distance(current_position, contact)
			> difficulty.reach * STRETCHED_REACH_FRACTION
		)
	)
	var short_ball: bool = absf(contact.z) < SHORT_BALL_DEPTH
	var deep: bool = absf(contact.z) > DEEP_CONTACT_DEPTH

	var type: SwingParams.ShotType = SwingParams.ShotType.TOPSPIN
	var depth: float = LOW_MARGIN_TARGET_DEPTH if low_margin else SAFE_TARGET_DEPTH
	if not disciplined:
		
		type = SwingParams.ShotType.FLAT
	elif stretched:
		if deep and contact.y >= LOB_MIN_CONTACT_HEIGHT:
			
			type = SwingParams.ShotType.LOB
			depth = LOB_TARGET_DEPTH
		else:
			
			type = SwingParams.ShotType.SLICE
			depth = SAFE_TARGET_DEPTH
	elif short_ball:
		type = SwingParams.ShotType.FLAT
		depth = LOW_MARGIN_TARGET_DEPTH if low_margin else ATTACK_TARGET_DEPTH

	var lateral: float = (
		LOW_MARGIN_LATERAL_FRACTION if low_margin else SAFE_LATERAL_FRACTION
	) * _court.half_width()
	var target_x_sign: float = -signf(contact.x) if crosscourt else signf(contact.x)
	if target_x_sign == 0.0:
		target_x_sign = 1.0 if crosscourt_roll < 0.5 else -1.0
	var target := Vector3(target_x_sign * lateral, 0.0, -float(end_sign) * depth)

	var facing: Vector3 = _facing_towards(contact, target)
	var contact_ball := BallState.new(contact, ball.vel, ball.spin, ball.tick)
	var best: Dictionary = _search_swing(
		contact_ball,
		type,
		facing,
		contact.y,
		target,
		POWER_CANDIDATES,
		LAUNCH_CANDIDATES,
		false,
		&"",
		SHOT_EVAL_DT,
		false
	)

	var swing := SwingParams.new(
		type,
		0.0,
		Vector2(0.0, float(best["aim_y"])),
		float(best["power"]),
		facing,
		contact.y,
		false
	)
	_apply_error(swing, rng, 1.0)
	return swing





func serve_toss(tick: int, deuce_court: bool) -> BallState:
	var side: float = 1.0 if deuce_court else -1.0
	return BallState.new(
		Vector3(
			float(end_sign) * side * SERVE_STANCE_X,
			SERVE_CONTACT_HEIGHT,
			float(end_sign) * (
				CourtConstants.HALF_COURT_LENGTH + SERVE_STANCE_BEHIND_BASELINE
			)
		),
		Vector3.ZERO,
		Vector3.ZERO,
		tick
	)




func serve_target_zone(deuce_court: bool) -> StringName:
	return _court.landing_zone(serve_target(deuce_court))



func serve_target(deuce_court: bool) -> Vector3:
	var side: float = 1.0 if deuce_court else -1.0
	var depth: float = SECOND_SERVE_TARGET_DEPTH if second_serve else SERVE_TARGET_DEPTH
	return Vector3(
		-float(end_sign) * side * SERVE_TARGET_X,
		0.0,
		-float(end_sign) * depth
	)





func choose_serve(
	toss: BallState, deuce_court: bool, apply_error: bool = true,
	placement: float = 0.0, pace: float = -1.0
) -> SwingParams:
	var rng := DeterministicRng.new(
		_seed(toss.tick, SERVE_SALT ^ (1 if deuce_court else 2))
	)
	var target: Vector3 = serve_target(deuce_court)
	
	
	target.x += clampf(placement, -1.0, 1.0) * 0.65
	var facing: Vector3 = _facing_towards(toss.pos, target)
	var zone: StringName = _court.landing_zone(target)

	
	
	
	
	var types: Array[SwingParams.ShotType] = [SwingParams.ShotType.SERVE_FLAT]
	if second_serve:
		types = [SwingParams.ShotType.SERVE_KICK, SwingParams.ShotType.SERVE_FLAT]
	var powers: Array[float] = SERVE_POWER_CANDIDATES
	if second_serve:
		powers = SECOND_SERVE_POWER_CANDIDATES
	if pace >= 0.0:
		var asked: float = lerpf(powers[0], powers[-1], clampf(pace, 0.0, 1.0))
		powers = [asked, asked * 0.95]

	var type: SwingParams.ShotType = types[0]
	var best: Dictionary = {"power": SERVE_POWER_CANDIDATES[0], "aim_y": 0.0, "score": INF}
	var best_score: float = INF
	for candidate_type: SwingParams.ShotType in types:
		var found: Dictionary = _search_swing(
			toss,
			candidate_type,
			facing,
			SERVE_CONTACT_HEIGHT,
			target,
			powers,
			SERVE_LAUNCH_CANDIDATES,
			second_serve,
			zone,
			CourtConstants.FIXED_DT,
			true
		)
		if float(found["score"]) < best_score - SERVE_TYPE_PREFERENCE_MARGIN:
			best_score = float(found["score"])
			best = found
			type = candidate_type
	var swing := SwingParams.new(
		type,
		0.0,
		Vector2(0.0, float(best["aim_y"])),
		float(best["power"]),
		facing,
		SERVE_CONTACT_HEIGHT,
		second_serve
	)
	if apply_error:
		_apply_error(swing, rng, SECOND_SERVE_ERROR_SCALE if second_serve else 1.0)
	return swing




func _is_ball_leaving(ball: BallState) -> bool:
	if signf(ball.pos.z) == float(end_sign):
		return false
	return signf(ball.vel.z) == -float(end_sign)





func _prediction(ball: BallState) -> Dictionary:
	
	
	var bounced: bool = _bounced_on_my_side and signf(ball.pos.z) == float(end_sign)
	var key: String = "%d|%d|%s|%s" % [ball.tick, int(bounced), str(ball.pos), str(ball.vel)]
	if key == _cache_key:
		return _cache_value
	_cache_key = key
	_cache_value = predict_strike(ball, bounced)
	return _cache_value



func _is_out_of_chase_range(position: Vector3) -> bool:
	if absf(position.z) - CourtConstants.HALF_COURT_LENGTH > MAX_CHASE_DEPTH:
		return true
	return absf(position.x) - _court.half_width() > MAX_CHASE_WIDTH





func _is_strike_point(sim: BallState) -> bool:
	if sim.vel.y < 0.0 and sim.pos.y <= STRIKE_HEIGHT:
		return true
	var depth: float = absf(sim.pos.z) - CourtConstants.HALF_COURT_LENGTH
	return depth >= MAX_STRIKE_DEPTH and sim.pos.y <= MAX_RISING_CONTACT_HEIGHT


func _station(ball: BallState) -> Vector3:
	var prediction: Dictionary = _prediction(ball)
	if not bool(prediction["valid"]):
		return recovery_position()
	var strike: Vector3 = prediction["pos"]
	var station := Vector3(
		clampf(strike.x, -_court.half_width() - 1.5, _court.half_width() + 1.5),
		0.0,
		strike.z + float(end_sign) * STANCE_DEPTH_OFFSET
	)
	
	if signf(station.z) != float(end_sign):
		station.z = float(end_sign) * STANCE_DEPTH_OFFSET
	return station


func _step_towards(from: Vector3, to: Vector3) -> Vector3:
	var delta := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var max_step: float = difficulty.max_speed * CourtConstants.FIXED_DT
	if delta.length() <= max_step:
		return Vector3(to.x, from.y, to.z)
	var moved: Vector3 = from + delta.normalized() * max_step
	return Vector3(moved.x, from.y, moved.z)







func _search_swing(
	contact_ball: BallState,
	type: SwingParams.ShotType,
	facing: Vector3,
	contact_height: float,
	target: Vector3,
	powers: Array[float],
	launches: Array[float],
	is_second_serve: bool,
	required_zone: StringName,
	eval_dt: float,
	exhaustive: bool
) -> Dictionary:
	var neutral_launch: float = launches[launches.size() / 2]
	var best: Dictionary = {
		"power": powers[powers.size() / 2], "aim_y": neutral_launch, "score": INF
	}
	var best_score: float = INF

	if exhaustive:
		for power: float in powers:
			for aim_y: float in launches:
				var grid_score: float = _score_swing(
					contact_ball,
					SwingParams.new(
						type, 0.0, Vector2(0.0, aim_y), power, facing,
						contact_height, is_second_serve
					),
					target,
					required_zone,
					eval_dt
				)
				if grid_score < best_score:
					best_score = grid_score
					best["power"] = power
					best["aim_y"] = aim_y
					best["score"] = grid_score
		return best

	for power: float in powers:
		var score: float = _score_swing(
			contact_ball,
			SwingParams.new(
				type, 0.0, Vector2(0.0, neutral_launch), power, facing,
				contact_height, is_second_serve
			),
			target,
			required_zone,
			eval_dt
		)
		if score < best_score:
			best_score = score
			best["power"] = power
			best["score"] = score

	for aim_y: float in launches:
		if aim_y == neutral_launch:
			continue
		var score: float = _score_swing(
			contact_ball,
			SwingParams.new(
				type, 0.0, Vector2(0.0, aim_y), float(best["power"]), facing,
				contact_height, is_second_serve
			),
			target,
			required_zone,
			eval_dt
		)
		if score < best_score:
			best_score = score
			best["aim_y"] = aim_y
			best["score"] = score
	return best


func _score_swing(
	contact_ball: BallState,
	swing: SwingParams,
	target: Vector3,
	required_zone: StringName,
	eval_dt: float
) -> float:
	var sim: BallState = RacketContact.hit(contact_ball, swing)
	var elapsed: int = 0
	while elapsed < MAX_SHOT_EVAL_TICKS:
		var event: BallEvent = BallSim.step(sim, eval_dt, _court)
		elapsed += 1
		if event.type == BallEvent.Type.NET_STOP or event.type == BallEvent.Type.NET_CORD:
			return NET_PENALTY
		if event.type == BallEvent.Type.OUT_OF_PLAY:
			return NO_LANDING_PENALTY
		if event.type == BallEvent.Type.BOUNCE:
			var miss: float = _horizontal_distance(event.pos, target)
			if required_zone != &"":
				return miss if event.zone == required_zone else OUT_PENALTY + miss
			return miss if event.in_bounds else OUT_PENALTY + miss
	return NO_LANDING_PENALTY



func _apply_error(swing: SwingParams, rng: DeterministicRng, scale: float) -> void:
	swing.aim.x = clampf(rng.gaussian() * difficulty.aim_error * scale, -1.0, 1.0)
	swing.aim.y = clampf(
		swing.aim.y + rng.gaussian() * difficulty.aim_error * scale * LAUNCH_ERROR_FRACTION,
		-1.0,
		1.0
	)
	swing.timing_error_ms = clampf(
		rng.gaussian() * difficulty.timing_error_ms * scale,
		-MAX_TIMING_ERROR_MS,
		MAX_TIMING_ERROR_MS
	)


func _facing_towards(from: Vector3, to: Vector3) -> Vector3:
	var facing := Vector3(to.x - from.x, 0.0, to.z - from.z)
	if facing.length_squared() < CourtConstants.VECTOR_EPSILON:
		return Vector3(0.0, 0.0, -float(end_sign))
	return facing.normalized()


func _horizontal_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _seed(tick: int, salt: int) -> int:
	var seed: int = tick * CourtConstants.CONTACT_TICK_HASH
	seed ^= bot_id * BOT_IDENTITY_HASH
	seed ^= end_sign * CourtConstants.CONTACT_TYPE_HASH
	seed ^= salt
	return seed & CourtConstants.RNG_MASK

extends Node3D











enum Phase { SERVE_READY, TOSS, RALLY, POINT_OVER, MATCH_OVER }

const HUMAN_ID: int = CourtConstants.TEAM_HOST
const BOT_ID: int = CourtConstants.TEAM_GUEST
const HUMAN_END_SIGN: float = 1.0
const BOT_END_SIGN: int = -1


const HUMAN_TOWARD_NET := Vector3(0.0, 0.0, -1.0)

const POINT_OVER_SECONDS: float = 2.0
const BOT_SERVE_DELAY_SECONDS: float = 1.1
const DESKTOP_CAMERA_HEIGHT: float = 2.45
const DESKTOP_CAMERA_BACK: float = 3.6



const STRIKE_COOLDOWN_SECONDS: float = 0.25



const STRIKE_CLEARANCE: float = 0.02
const XR_CONTACT_ASSIST_RADIUS: float = 0.42
const XR_ASSIST_MIN_SWING_SPEED: float = 2.5
const DESKTOP_REACH: float = 2.5

@export var bot_level: int = 3

var court := CourtGeometry.new()
var ball := BallState.new()
var umpire: RallyUmpire
var bot: BotPlayer
var serve_controller: ServeController

var phase: Phase = Phase.SERVE_READY
var _phase_elapsed: float = 0.0
var _strike_cooldown: float = 0.0
var _serve_requested: bool = false
var _human_end_sign: float = HUMAN_END_SIGN
var _human_toward_net: Vector3 = HUMAN_TOWARD_NET

var _ball_visual: TennisBall
var _scoreboard: Scoreboard
var _bot_avatar: BotAvatar
var _racket: TennisRacket
var _tracker: RacketTracker
var _desktop_player: DesktopPlayer
var _racket_holder: Node3D

@onready var desktop_camera: Camera3D = $DesktopCamera
@onready var xr_player_rig: XRPlayerRig = $XRPlayerRig


func _ready() -> void:
	var config := MatchConfig.new(CourtConstants.BEST_OF_THREE_SETS)
	umpire = RallyUmpire.new(ScoreEngine.new(config))
	court = CourtGeometry.new(config.surface, config.doubles)
	bot = BotPlayer.new(BOT_ID, BOT_END_SIGN, bot_level, court)
	serve_controller = ServeController.new(_human_end_sign)

	_build_world()
	_build_players()
	_scoreboard.refresh(umpire.engine.state)
	_begin_point()





func _build_world() -> void:
	add_child(CourtGrounds.new())
	add_child(CourtSurface.new())
	add_child(CourtSurrounds.new())
	add_child(TennisNet.new())

	$WorldEnvironment.environment = CourtEnvironment.create_environment()
	CourtEnvironment.configure_sun($DirectionalLight3D)

	_ball_visual = TennisBall.new()
	add_child(_ball_visual)

	_scoreboard = Scoreboard.new()
	_scoreboard.side_names = ["You", "Bot %d" % bot_level]
	add_child(_scoreboard)
	_scoreboard.place_beside_court(HUMAN_END_SIGN)


func _build_players() -> void:
	_bot_avatar = BotAvatar.new()
	add_child(_bot_avatar)
	_bot_avatar.position = bot.recovery_position()

	_racket = TennisRacket.new()
	_tracker = RacketTracker.new()
	add_child(_tracker)

	if xr_player_rig.is_xr_active():
		_start_headset_play()
	else:
		_start_desktop_play()
	_tracker.set_racket(_racket)


func _start_headset_play() -> void:
	desktop_camera.current = false
	xr_player_rig.position = Vector3(
		0.0, 0.0, _human_end_sign * (CourtConstants.HALF_COURT_LENGTH + 0.9)
	)
	xr_player_rig.court_end_sign = _human_end_sign
	
	xr_player_rig.rotation_degrees = Vector3.ZERO
	xr_player_rig.attach_racket(_racket)
	xr_player_rig.tracking_origin_changed.connect(_tracker.set_racket.bind(_racket))


func _start_desktop_play() -> void:
	desktop_camera.current = true
	_desktop_player = DesktopPlayer.new()
	_desktop_player.toward_net = _human_toward_net
	_desktop_player.position = Vector3(
		0.0, 0.0, _human_end_sign * (CourtConstants.HALF_COURT_LENGTH + 0.9)
	)
	add_child(_desktop_player)

	
	
	var body := BotAvatar.new()
	body.carries_racket = false
	_desktop_player.add_child(body)

	_racket_holder = Node3D.new()
	_racket_holder.name = "RacketHolder"
	_desktop_player.add_child(_racket_holder)
	_racket_holder.add_child(_racket)
	
	
	_racket.rotation_degrees = Vector3(-62.0, 0.0, 0.0)
	_desktop_player.set_racket_holder(_racket_holder)
	_desktop_player.set_avatar(body)

	
	_update_desktop_camera()





func _physics_process(delta: float) -> void:
	_phase_elapsed += delta
	_strike_cooldown = maxf(_strike_cooldown - delta, 0.0)
	_tracker.sample(ball.tick)
	_bot_avatar.track_ball(ball.pos, delta)
	if _desktop_player != null:
		_update_desktop_camera()

	match phase:
		Phase.SERVE_READY:
			_await_serve(delta)
		Phase.TOSS:
			_advance_ball()
		Phase.RALLY:
			_advance_ball()
			if phase == Phase.RALLY:
				_drive_bot(delta)
		Phase.POINT_OVER:
			if _phase_elapsed >= POINT_OVER_SECONDS:
				_begin_point()
		Phase.MATCH_OVER:
			pass

	_ball_visual.apply_state(ball, delta)


func _begin_point() -> void:
	_set_phase(Phase.SERVE_READY)
	_serve_requested = false
	xr_player_rig.clear_serve_press()
	bot.reset_point()
	if umpire.engine.state.serve_number > 1:
		bot.register_fault()
	serve_controller.reset()
	_strike_cooldown = 0.0
	_ball_visual.clear_trail()
	umpire.reset()
	ball = BallState.new(_serve_rest_position(), Vector3.ZERO, Vector3.ZERO, ball.tick + 1)
	_scoreboard.refresh(umpire.engine.state)
	_scoreboard.show_status(_serve_prompt())


func _serve_prompt() -> String:
	var state := umpire.engine.state
	if state.current_server() == HUMAN_ID:
		var serve_word: String = "First serve" if state.serve_number == 1 else "Second serve"
		return "%s — %s" % [
			serve_word,
			"trigger/right pinch to serve" if xr_player_rig.is_xr_active() else "space to serve"
		]
	return "Bot to serve"



func _serve_rest_position() -> Vector3:
	var state := umpire.engine.state
	if state.current_server() == HUMAN_ID:
		return _racket.global_position if _racket.is_inside_tree() else Vector3(
			0.0, 1.2, _human_end_sign * CourtConstants.HALF_COURT_LENGTH
		)
	return bot.serve_toss(ball.tick, _serving_from_deuce_court()).pos


func _serving_from_deuce_court() -> bool:
	return umpire.engine.state.serving_side == MatchState.Side.DEUCE


func _await_serve(_delta: float) -> void:
	var state := umpire.engine.state
	if state.current_server() == HUMAN_ID:
		ball.pos = _serve_rest_position()
		if _serve_pressed():
			_human_serves()
		return

	if _phase_elapsed < BOT_SERVE_DELAY_SECONDS:
		ball = bot.serve_toss(ball.tick, _serving_from_deuce_court())
		return
	_bot_serves()


func _human_serves() -> void:
	var server := BotPlayer.new(HUMAN_ID, int(_human_end_sign), 5, court)
	if umpire.engine.state.serve_number > 1:
		server.register_fault()
	var toss: BallState = server.serve_toss(ball.tick, _serving_from_deuce_court())
	var placement: float = (
		xr_player_rig.serve_placement()
		if xr_player_rig.is_xr_active() else _desktop_player.shot_aim().x
	)
	ball = RacketContact.hit(
		toss, server.choose_serve(toss, _serving_from_deuce_court(), false, placement)
	)
	_racket.play_impact_flex(ball.vel.length() * 0.3)
	_set_phase(Phase.RALLY)
	bot.notify_opponent_contact(ball.tick)
	_report(umpire.observe_hit(HUMAN_ID))




func request_serve() -> void:
	_serve_requested = true


func _serve_pressed() -> bool:
	if _serve_requested:
		_serve_requested = false
		return true
	if xr_player_rig.is_xr_active():
		return xr_player_rig.serve_pressed()
	return Input.is_action_just_pressed("player_serve")


func _bot_serves() -> void:
	var deuce: bool = _serving_from_deuce_court()
	var toss: BallState = bot.serve_toss(ball.tick, deuce)
	var swing: SwingParams = bot.choose_serve(toss, deuce)
	ball = RacketContact.hit(toss, swing)
	_set_phase(Phase.RALLY)
	bot.notify_own_contact(ball.tick)
	_report(umpire.observe_hit(BOT_ID))



func _advance_ball() -> void:
	var previous_position: Vector3 = ball.pos
	var event: BallEvent = BallSim.step(ball, CourtConstants.FIXED_DT, court)
	if event.type == BallEvent.Type.BOUNCE:
		bot.notify_bounce(event.pos)
	_report(umpire.observe_ball(event))
	if phase == Phase.POINT_OVER or phase == Phase.MATCH_OVER:
		return

	if _try_human_strike(previous_position):
		return
	if phase == Phase.TOSS:
		if serve_controller.toss_was_missed(ball):
			
			
			_begin_point()
		return

	
	



func _try_human_strike(previous_position: Vector3) -> bool:
	if _strike_cooldown > 0.0 or not _tracker.has_pose():
		return false
	if xr_player_rig.is_xr_active() and not xr_player_rig.has_racket_tracking():
		return false
	var contact: SwingContact = RacketSwing.solve_contact(
		previous_position, ball.pos, _tracker.previous_pose(), _tracker.current_pose()
	)
	if not contact.occurred() and xr_player_rig.is_xr_active():
		contact = _assisted_xr_contact()
	if not contact.occurred() and _desktop_player != null:
		contact = _desktop_contact()
	if not contact.occurred():
		return false

	var swing: SwingParams = RacketSwing.to_swing_params(contact, _human_toward_net)
	if _desktop_player != null and _desktop_player.wants_swing():
		swing.type = SwingParams.ShotType.TOPSPIN
		swing.power = 0.65
		swing.aim = _desktop_player.shot_aim()
		_desktop_player.consume_swing()
	elif contact.point == ball.pos:
		swing.power = maxf(swing.power, 0.45)
	if xr_player_rig.is_xr_active():
		
		swing.power = maxf(swing.power, 0.45)
	
	
	if swing.player_facing.dot(_human_toward_net) < 0.35:
		var lateral: Vector3 = swing.player_facing - _human_toward_net * swing.player_facing.dot(_human_toward_net)
		swing.player_facing = (_human_toward_net + lateral).normalized()
	if phase == Phase.TOSS:
		swing.type = (
			SwingParams.ShotType.SERVE_FLAT
			if umpire.engine.state.serve_number == 1
			else SwingParams.ShotType.SERVE_KICK
		)
		swing.second_serve = umpire.engine.state.serve_number > 1
		serve_controller.register_strike(_player_position())

	ball = RacketContact.hit(ball, swing)
	_racket.play_impact_flex(contact.bed_velocity.length() + ball.vel.length() * 0.3)
	var outgoing_normal: Vector3 = contact.pose.bed_normal
	if outgoing_normal.dot(_human_toward_net) < 0.0:
		outgoing_normal = -outgoing_normal
	ball.pos = contact.point + outgoing_normal * (
		CourtConstants.BALL_RADIUS + STRIKE_CLEARANCE
	)
	_strike_cooldown = STRIKE_COOLDOWN_SECONDS

	
	
	bot.notify_opponent_contact(ball.tick)

	if phase == Phase.TOSS:
		_set_phase(Phase.RALLY)
		if serve_controller.foot_faulted:
			_report(umpire.observe_service_fault())
			return true
	_report(umpire.observe_hit(HUMAN_ID))
	return true


func _assisted_xr_contact() -> SwingContact:
	var pose: RacketPose = _tracker.current_pose()
	if pose.linear_velocity.length() < XR_ASSIST_MIN_SWING_SPEED:
		return SwingContact.miss()
	if (ball.pos - pose.bed_centre).length() > XR_CONTACT_ASSIST_RADIUS:
		return SwingContact.miss()
	return SwingContact.new(
		SwingContact.Region.SWEET_SPOT, ball.pos, Vector2.ZERO, 1.0,
		pose.linear_velocity, pose
	)


func _desktop_contact() -> SwingContact:
	if not _desktop_player.wants_swing():
		return SwingContact.miss()
	if signf(ball.pos.z) != _human_end_sign:
		return SwingContact.miss()
	var player: Vector3 = _desktop_player.global_position
	if Vector2(ball.pos.x - player.x, ball.pos.z - player.z).length() > DESKTOP_REACH:
		return SwingContact.miss()
	if ball.pos.y < 0.15 or ball.pos.y > 2.8:
		return SwingContact.miss()
	var pose: RacketPose = _tracker.current_pose()
	return SwingContact.new(
		SwingContact.Region.SWEET_SPOT, ball.pos, Vector2.ZERO, 1.0,
		_human_toward_net * 12.0, pose
	)


func _player_position() -> Vector3:
	if _desktop_player != null:
		return _desktop_player.global_position
	return Vector3(
		xr_player_rig.global_position.x, 0.0, xr_player_rig.global_position.z
	)


func _drive_bot(delta: float) -> void:
	var wanted: Vector3 = bot.desired_position(ball, _bot_avatar.position, ball.tick)
	_bot_avatar.position = _bot_avatar.position.move_toward(
		wanted, bot.difficulty.max_speed * delta
	)
	if _strike_cooldown > 0.0:
		return
	if not bot.can_strike(ball, _bot_avatar.position):
		return
	ball = RacketContact.hit(ball, bot.choose_shot(ball, _bot_avatar.position))
	_strike_cooldown = STRIKE_COOLDOWN_SECONDS
	
	
	bot.notify_own_contact(ball.tick)
	_report(umpire.observe_hit(BOT_ID))





func _report(outcomes: Array[RuleOutcome]) -> void:
	if outcomes.is_empty():
		return
	var state := umpire.engine.state
	for outcome in outcomes:
		match outcome.type:
			RuleOutcome.Type.FAULT:
				bot.register_fault()
				_announce("Fault")
				_set_phase(Phase.POINT_OVER)
			RuleOutcome.Type.DOUBLE_FAULT:
				_announce("Double fault")
			RuleOutcome.Type.LET_REPLAY:
				_announce("Let — replay")
				_set_phase(Phase.POINT_OVER)
			RuleOutcome.Type.POINT_TO:
				_announce(
					"Point, %s" % _scoreboard.side_names[outcome.player]
				)
				_set_phase(Phase.POINT_OVER)
			RuleOutcome.Type.GAME:
				_announce("Game, %s" % _scoreboard.side_names[outcome.player])
			RuleOutcome.Type.SET:
				_announce("Set, %s" % _scoreboard.side_names[outcome.player])
			RuleOutcome.Type.TIEBREAK_START:
				_announce("Tiebreak")
			RuleOutcome.Type.CHANGE_ENDS:
				_announce("Change ends")
				_change_ends()
			RuleOutcome.Type.MATCH:
				_announce("Match, %s" % _scoreboard.side_names[outcome.player])
				_set_phase(Phase.MATCH_OVER)
	_scoreboard.refresh(state)


func _announce(message: String) -> void:
	_scoreboard.show_status(message)


func _set_phase(next: Phase) -> void:
	phase = next
	_phase_elapsed = 0.0


func _change_ends() -> void:
	_human_end_sign = -_human_end_sign
	_human_toward_net = -_human_toward_net
	bot.end_sign = -bot.end_sign
	serve_controller = ServeController.new(_human_end_sign)
	_bot_avatar.position = bot.recovery_position()
	if _desktop_player != null:
		_desktop_player.position = Vector3(
			0.0, 0.0, _human_end_sign * (CourtConstants.HALF_COURT_LENGTH + 0.9)
		)
		_desktop_player.toward_net = _human_toward_net
		_update_desktop_camera()
	else:
		xr_player_rig.position.z = _human_end_sign * (CourtConstants.HALF_COURT_LENGTH + 0.9)
		xr_player_rig.rotation_degrees.y += 180.0
		xr_player_rig.court_end_sign = _human_end_sign


func _update_desktop_camera() -> void:
	if _desktop_player == null:
		return
	desktop_camera.position = _desktop_player.position + Vector3(
		0.0, DESKTOP_CAMERA_HEIGHT, _human_end_sign * DESKTOP_CAMERA_BACK
	)
	desktop_camera.rotation_degrees = Vector3(
		-12.0,
		0.0 if _human_end_sign > 0.0 else 180.0,
		0.0
	)

extends Node3D


enum Phase { SERVE_READY, TOSS, RALLY, POINT_OVER, MATCH_OVER }

const HUMAN_ID: int = CourtConstants.TEAM_HOST
const BOT_ID: int = CourtConstants.TEAM_GUEST
const HUMAN_END_SIGN: float = 1.0
const BOT_END_SIGN: int = -1


const HUMAN_TOWARD_NET := Vector3(0.0, 0.0, -1.0)

const POINT_OVER_SECONDS: float = 2.0
const BOT_SERVE_DELAY_SECONDS: float = 1.1
const DESKTOP_CAMERA_HEIGHT: float = 3.1
const DESKTOP_CAMERA_BACK: float = 5.2
const DESKTOP_CAMERA_PITCH: float = -11.0


const STRIKE_COOLDOWN_SECONDS: float = 0.25


const STRIKE_CLEARANCE: float = 0.02
const XR_CONTACT_ASSIST_RADIUS: float = 0.42
const XR_ASSIST_MIN_SWING_SPEED: float = 2.5
const DESKTOP_REACH: float = 2.5
## A serve asked for without a pace, from the headset trigger or a test.
const STEADY_SERVE_PACE: float = 0.55
const RISKY_SERVE_LEVEL: int = 2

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
var _surface_visual: CourtSurface
var _audio: CourtAudio
var _hud: MatchHud
var _menu: MatchMenu
var _marker: LandingMarker
var _rally_was_out: bool = false
var _server_side: int = HUMAN_ID
var stats := MatchStats.new()

## Set before adding the scene to place the camera by hand, as the capture tool does.
var camera_is_free: bool = false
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
	if get_tree().current_scene == self and not xr_player_rig.is_xr_active():
		_open_menu()


func _open_menu() -> void:
	get_tree().paused = true
	_hud.visible = false
	desktop_camera.position = Vector3(7.5, 5.2, 17.0)
	desktop_camera.rotation_degrees = Vector3(-15.0, 33.0, 0.0)
	_menu.open_start()


func _pause() -> void:
	if phase == Phase.MATCH_OVER:
		return
	get_tree().paused = true
	_menu.open_pause()


func _resume() -> void:
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


## Start again from love all with a new opponent, court or length.
func start_match(level: int, surface: CourtGeometry.Surface, sets: int) -> void:
	bot_level = level
	_human_end_sign = HUMAN_END_SIGN
	_human_toward_net = HUMAN_TOWARD_NET
	umpire = RallyUmpire.new(ScoreEngine.new(MatchConfig.new(sets, false, false, false, surface)))
	court = CourtGeometry.new(surface, false)
	bot = BotPlayer.new(BOT_ID, BOT_END_SIGN, bot_level, court)
	serve_controller = ServeController.new(_human_end_sign)
	stats = MatchStats.new()
	_surface_visual.change_surface(surface)
	_set_names()
	_place_players()
	_scoreboard.place_beside_court(_human_end_sign)
	if _desktop_player != null:
		_desktop_player.recover_stamina()
	_hud.visible = _desktop_player != null
	_resume()
	_begin_point()


func _set_names() -> void:
	var names: Array[String] = ["You", MatchMenu.LEVELS[clampi(bot_level, 1, 5) - 1]]
	_scoreboard.side_names = names
	_hud.side_names = names


func _build_world() -> void:
	add_child(CourtGrounds.new())
	_surface_visual = CourtSurface.new()
	add_child(_surface_visual)
	add_child(CourtSurrounds.new())
	add_child(TennisNet.new())
	add_child(CourtCrowd.new())
	_audio = CourtAudio.new()
	add_child(_audio)
	_marker = LandingMarker.new()
	add_child(_marker)
	$WorldEnvironment.environment = CourtEnvironment.create_environment()
	CourtEnvironment.configure_sun($DirectionalLight3D)
	_ball_visual = TennisBall.new()
	add_child(_ball_visual)
	_scoreboard = Scoreboard.new()
	_hud = MatchHud.new()
	_hud.visible = false
	_set_names()
	add_child(_scoreboard)
	add_child(_hud)
	_scoreboard.place_beside_court(HUMAN_END_SIGN)


func _build_players() -> void:
	_bot_avatar = BotAvatar.new()
	_bot_avatar.shirt_color = Color(0.72, 0.17, 0.13)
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
	desktop_camera.fov = 54.0
	_hud.visible = true
	_menu = MatchMenu.new()
	add_child(_menu)
	_menu.start_requested.connect(start_match)
	_menu.resume_requested.connect(_resume)
	_menu.marker_toggled.connect(func(_shown: bool) -> void: _aim_marker())
	_desktop_player = DesktopPlayer.new()
	_desktop_player.toward_net = _human_toward_net
	_desktop_player.position = Vector3(
		0.0, 0.0, _human_end_sign * (CourtConstants.HALF_COURT_LENGTH + 0.9)
	)
	_desktop_player.pause_requested.connect(_pause)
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
			_let_ball_roll()
			if _phase_elapsed >= POINT_OVER_SECONDS:
				_begin_point()
		Phase.MATCH_OVER:
			_let_ball_roll()
			if _menu != null and not _menu.visible and _phase_elapsed >= POINT_OVER_SECONDS:
				_show_result()
	_ball_visual.apply_state(ball, delta)
	if _marker.visible:
		_marker.set_hittable(phase == Phase.RALLY and _ball_in_desktop_reach())


func _show_result() -> void:
	var state := umpire.engine.state
	var parts: Array[String] = []
	for finished in state.completed_sets:
		parts.append("%d-%d" % [finished.x, finished.y])
	_hud.hint("")
	_menu.open_result(state.sets[HUMAN_ID] > state.sets[BOT_ID], "  ".join(parts), stats)


## After the point is decided the ball still bounces and rolls, but nothing is judged.
func _let_ball_roll() -> void:
	var falling: Vector3 = ball.vel
	_play_ball_sound(BallSim.step(ball, CourtConstants.FIXED_DT, court), falling)


func _play_ball_sound(event: BallEvent, velocity: Vector3) -> void:
	match event.type:
		BallEvent.Type.BOUNCE:
			_audio.play_bounce(event.pos, velocity.y)
		BallEvent.Type.NET_CORD:
			_audio.play_net_cord(event.pos)
		BallEvent.Type.NET_STOP:
			_audio.play_net_stop(event.pos)
		BallEvent.Type.NET_POST:
			_audio.play_post(event.pos)
		BallEvent.Type.FENCE:
			_audio.play_fence(event.pos, velocity.length())


func _after_hit(clean: bool = true) -> void:
	_audio.play_racket_hit(ball.pos, ball.vel.length(), clean)
	_audio.set_rally_length(stats.rally_hits)
	_aim_marker()


func _aim_marker() -> void:
	_marker.visible = false
	if _desktop_player == null or not _menu.show_marker or phase != Phase.RALLY:
		return
	if ball.vel.z * _human_end_sign > 0.0:
		_marker.aim(ball, court, _human_end_sign)


func _begin_point() -> void:
	_server_side = umpire.engine.state.serving_side_index()
	_set_phase(Phase.SERVE_READY)
	_serve_requested = false
	xr_player_rig.clear_serve_press()
	bot.reset_point()
	if umpire.engine.state.serve_number > 1:
		bot.register_fault()
	_take_positions()
	serve_controller.reset()
	_strike_cooldown = 0.0
	_ball_visual.clear_trail()
	if _desktop_player != null:
		_desktop_player.recover_stamina()
	_marker.visible = false
	_rally_was_out = false
	_audio.set_rally_length(0)
	umpire.reset()
	ball = BallState.new(_serve_rest_position(), Vector3.ZERO, Vector3.ZERO, ball.tick + 1)
	_scoreboard.refresh(umpire.engine.state)
	_scoreboard.show_status(_serve_prompt())
	_hud.refresh(umpire.engine.state)
	_hud.hint(_serve_prompt())


## Line both players up for the serve. A headset player stands where they choose.
func _take_positions() -> void:
	var deuce: bool = _serving_from_deuce_court()
	var human := BotPlayer.new(HUMAN_ID, int(_human_end_sign), 5, court)
	var human_serves: bool = umpire.engine.state.current_server() == HUMAN_ID
	var bot_spot: Vector3 = bot.receive_position(deuce) if human_serves else bot.serve_toss(0, deuce).pos
	_bot_avatar.position = Vector3(bot_spot.x, 0.0, bot.recovery_position().z)
	if _desktop_player != null:
		var spot: Vector3 = human.serve_toss(0, deuce).pos if human_serves else human.receive_position(deuce)
		_desktop_player.position = Vector3(spot.x, 0.0, _human_end_sign * (CourtConstants.HALF_COURT_LENGTH + 0.5))
		_desktop_player.serve_charge = -1.0
		_hud.serve_power(-1.0)


func _serve_prompt() -> String:
	var state := umpire.engine.state
	if state.current_server() == HUMAN_ID:
		var serve_word: String = "First serve" if state.serve_number == 1 else "Second serve"
		return "%s: %s" % [
			serve_word,
			"trigger or right pinch" if xr_player_rig.is_xr_active() else "aim with the mouse, hold Space, let go"
		]
	return "Get ready to return"


func _serve_rest_position() -> Vector3:
	var state := umpire.engine.state
	if state.current_server() == HUMAN_ID:
		return _racket.global_position if _racket.is_inside_tree() else Vector3(
			0.0, 1.2, _human_end_sign * CourtConstants.HALF_COURT_LENGTH
		)
	return bot.serve_toss(ball.tick, _serving_from_deuce_court()).pos


func _serving_from_deuce_court() -> bool:
	return umpire.engine.state.serving_side == MatchState.Side.DEUCE


func _await_serve(delta: float) -> void:
	var state := umpire.engine.state
	if state.current_server() == HUMAN_ID:
		ball.pos = _serve_rest_position()
		if _desktop_player != null:
			var pace: float = _desktop_player.update_serve_charge(delta)
			_hud.serve_power(_desktop_player.serve_charge)
			if pace >= 0.0:
				_human_serves(pace)
				return
		if _serve_pressed():
			_human_serves()
		return
	if _phase_elapsed < BOT_SERVE_DELAY_SECONDS:
		ball = bot.serve_toss(ball.tick, _serving_from_deuce_court())
		return
	_bot_serves()


func _human_serves(pace: float = STEADY_SERVE_PACE) -> void:
	var risky: bool = pace > MatchHud.SAFE_SERVE_CHARGE
	var server := BotPlayer.new(HUMAN_ID, int(_human_end_sign), RISKY_SERVE_LEVEL if risky else 5, court)
	if umpire.engine.state.serve_number > 1:
		server.register_fault()
	var toss: BallState = server.serve_toss(ball.tick, _serving_from_deuce_court())
	var placement: float = (
		xr_player_rig.serve_placement()
		if xr_player_rig.is_xr_active() else _desktop_player.shot_aim().x
	)
	ball = RacketContact.hit(
		toss, server.choose_serve(toss, _serving_from_deuce_court(), risky, placement, pace)
	)
	_racket.play_impact_flex(ball.vel.length() * 0.3)
	_set_phase(Phase.RALLY)
	_after_serve(HUMAN_ID)
	bot.notify_opponent_contact(ball.tick)
	_report(umpire.observe_hit(HUMAN_ID))


func _after_serve(side: int) -> void:
	stats.record_serve(side, ball.vel.length())
	_after_hit()
	_hud.serve_power(-1.0)
	_hud.hint("%d km/h" % roundi(ball.vel.length() * MatchStats.MPS_TO_KMH))


func request_serve() -> void:
	_serve_requested = true


func _serve_pressed() -> bool:
	if _serve_requested:
		_serve_requested = false
		return true
	if xr_player_rig.is_xr_active():
		return xr_player_rig.serve_pressed()
	return false


func _bot_serves() -> void:
	var deuce: bool = _serving_from_deuce_court()
	var toss: BallState = bot.serve_toss(ball.tick, deuce)
	var swing: SwingParams = bot.choose_serve(toss, deuce)
	ball = RacketContact.hit(toss, swing)
	_set_phase(Phase.RALLY)
	_after_serve(BOT_ID)
	if _desktop_player != null:
		_desktop_player.notify_opponent_contact()
	bot.notify_own_contact(ball.tick)
	_report(umpire.observe_hit(BOT_ID))


func _advance_ball() -> void:
	var previous_position: Vector3 = ball.pos
	var velocity: Vector3 = ball.vel
	var event: BallEvent = BallSim.step(ball, CourtConstants.FIXED_DT, court)
	_play_ball_sound(event, velocity)
	if event.type == BallEvent.Type.BOUNCE:
		bot.notify_bounce(event.pos)
		_rally_was_out = not event.in_bounds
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
		swing.type = _desktop_player.swing_type()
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
	stats.record_hit()
	_after_hit(contact.region == SwingContact.Region.SWEET_SPOT)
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
	if not _ball_in_desktop_reach():
		return SwingContact.miss()
	var pose: RacketPose = _tracker.current_pose()
	return SwingContact.new(
		SwingContact.Region.SWEET_SPOT, ball.pos, Vector2.ZERO, 1.0,
		_human_toward_net * 12.0, pose
	)


func _ball_in_desktop_reach() -> bool:
	if _desktop_player == null or signf(ball.pos.z) != _human_end_sign:
		return false
	var player: Vector3 = _desktop_player.global_position
	return (
		Vector2(ball.pos.x - player.x, ball.pos.z - player.z).length() <= DESKTOP_REACH
		and ball.pos.y >= 0.15 and ball.pos.y <= 2.8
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
	stats.record_hit()
	_after_hit()
	bot.notify_own_contact(ball.tick)
	if _desktop_player != null:
		_hud.hint("")
		_desktop_player.notify_opponent_contact()
	_report(umpire.observe_hit(BOT_ID))


func _report(outcomes: Array[RuleOutcome]) -> void:
	if outcomes.is_empty():
		return
	var state := umpire.engine.state
	var names: Array[String] = _scoreboard.side_names
	var said: String = ""
	var detail: String = ""
	var sound: StringName = &""
	for outcome in outcomes:
		match outcome.type:
			RuleOutcome.Type.FAULT:
				bot.register_fault()
				said = "Fault"
				sound = &"fault"
				_set_phase(Phase.POINT_OVER)
			RuleOutcome.Type.DOUBLE_FAULT:
				said = "Double fault"
				sound = &"fault"
				stats.record_double_fault(_server_side)
			RuleOutcome.Type.LET_REPLAY:
				said = "Let"
				detail = "Play it again"
				sound = &"let"
				_set_phase(Phase.POINT_OVER)
			RuleOutcome.Type.POINT_TO:
				var hits: int = stats.rally_hits
				var ace: bool = hits == 1 and outcome.player == _server_side
				if said.is_empty():
					said = "Ace" if ace else "Out" if _rally_was_out else "Point"
					sound = &"out" if _rally_was_out else &"point"
				detail = "%s, %d shot rally" % [names[outcome.player], hits] if hits > 3 else names[outcome.player]
				stats.record_point(outcome.player)
				_audio.applause(0.7 if ace else clampf(hits / 10.0, 0.15, 1.0))
				_set_phase(Phase.POINT_OVER)
			RuleOutcome.Type.GAME:
				said = "Game"
				detail = names[outcome.player]
				sound = &"game"
			RuleOutcome.Type.SET:
				said = "Set"
				detail = names[outcome.player]
				sound = &"set"
				_audio.applause(0.9)
			RuleOutcome.Type.TIEBREAK_START:
				detail += ". Tiebreak"
			RuleOutcome.Type.CHANGE_ENDS:
				detail += ". Change ends"
				_change_ends()
			RuleOutcome.Type.MATCH:
				said = "Match"
				detail = names[outcome.player]
				sound = &"match"
				_audio.applause(1.0)
				_set_phase(Phase.MATCH_OVER)
	if not said.is_empty():
		_scoreboard.show_status(said if detail.is_empty() else "%s: %s" % [said, detail])
		_hud.announce(said, detail)
		_audio.play_call(sound)
		_marker.visible = false
	_scoreboard.refresh(state)
	_hud.refresh(state)


func _set_phase(next: Phase) -> void:
	phase = next
	_phase_elapsed = 0.0


func _change_ends() -> void:
	_human_end_sign = -_human_end_sign
	_human_toward_net = -_human_toward_net
	bot.end_sign = -bot.end_sign
	serve_controller = ServeController.new(_human_end_sign)
	_place_players()


func _place_players() -> void:
	_bot_avatar.position = bot.recovery_position()
	var baseline: float = _human_end_sign * (CourtConstants.HALF_COURT_LENGTH + 0.9)
	if _desktop_player != null:
		_desktop_player.position = Vector3(0.0, 0.0, baseline)
		_desktop_player.toward_net = _human_toward_net
		_update_desktop_camera()
	else:
		xr_player_rig.position.z = baseline
		if xr_player_rig.court_end_sign != _human_end_sign:
			xr_player_rig.rotation_degrees.y += 180.0
		xr_player_rig.court_end_sign = _human_end_sign


func _update_desktop_camera() -> void:
	if _desktop_player == null or camera_is_free:
		return
	desktop_camera.position = _desktop_player.position + Vector3(
		0.0, DESKTOP_CAMERA_HEIGHT, _human_end_sign * DESKTOP_CAMERA_BACK
	)
	desktop_camera.rotation_degrees = Vector3(
		DESKTOP_CAMERA_PITCH,
		0.0 if _human_end_sign > 0.0 else 180.0,
		0.0
	)

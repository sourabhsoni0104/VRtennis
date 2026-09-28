class_name ScoreEngine
extends RefCounted










const ZONE_OUT: StringName = &"out"
const ZONE_HOST_PREFIX: String = "host"
const ZONE_GUEST_PREFIX: String = "guest"
const ZONE_SERVICE_RIGHT_SUFFIX: String = "_service_right"
const ZONE_SERVICE_LEFT_SUFFIX: String = "_service_left"
const ZONE_SERVICE_SEPARATOR: String = "_service_"

var config: MatchConfig
var state: MatchState


func _init(match_config: MatchConfig = null, initial_state: MatchState = null) -> void:
	config = match_config if match_config != null else MatchConfig.new()
	state = initial_state if initial_state != null else _build_initial_state()



func apply(event: PointEvent) -> Array[RuleOutcome]:
	var outcomes: Array[RuleOutcome] = []
	if state.match_over:
		return outcomes
	match event.type:
		PointEvent.Type.LET:
			_handle_let(outcomes)
		PointEvent.Type.SERVE_FAULT:
			_handle_serve_fault(outcomes)
		PointEvent.Type.BALL_HIT:
			_handle_ball_hit(event, outcomes)
		PointEvent.Type.BALL_BOUNCED:
			_handle_ball_bounced(event, outcomes)
		PointEvent.Type.BALL_DEAD:
			_handle_ball_dead(event, outcomes)
	return outcomes



func required_service_zone() -> StringName:
	var server_end: int = state.end_of_side(state.serving_side_index())
	var receiver_end: int = MatchState.opponent_of(server_end)
	var prefix: String = (
		ZONE_HOST_PREFIX if receiver_end == CourtConstants.TEAM_HOST else ZONE_GUEST_PREFIX
	)
	
	
	var world_right: bool = (
		(server_end == CourtConstants.TEAM_HOST) == (state.serving_side == MatchState.Side.AD)
	)
	var suffix: String = ZONE_SERVICE_RIGHT_SUFFIX if world_right else ZONE_SERVICE_LEFT_SUFFIX
	return StringName(prefix + suffix)



func tiebreak_target() -> int:
	return (
		CourtConstants.SUPER_TIEBREAK_POINTS_TO_WIN
		if state.is_super_tiebreak
		else CourtConstants.TIEBREAK_POINTS_TO_WIN
	)





func _handle_let(outcomes: Array[RuleOutcome]) -> void:
	
	
	outcomes.append(RuleOutcome.let_replay())
	state.reset_rally()


func _handle_serve_fault(outcomes: Array[RuleOutcome]) -> void:
	if state.serve_number < CourtConstants.SERVES_PER_POINT:
		state.serve_number += 1
		state.reset_rally()
		outcomes.append(RuleOutcome.fault())
		return
	outcomes.append(RuleOutcome.double_fault())
	_award_point(MatchState.opponent_of(state.serving_side_index()), outcomes)


func _handle_ball_hit(event: PointEvent, outcomes: Array[RuleOutcome]) -> void:
	var side: int = MatchState.side_of(event.player_id)
	if not state.rally_active:
		
		state.rally_active = true
		state.serve_in_flight = true
		state.last_hitter = event.player_id
		state.bounces = [0, 0]
		state.hits_this_side = CourtConstants.MAX_HITS_PER_SIDE
		return
	if state.serve_in_flight and side != state.serving_side_index():
		
		_award_point(state.serving_side_index(), outcomes)
		return
	if side == MatchState.side_of(state.last_hitter):
		state.hits_this_side += 1
	else:
		state.hits_this_side = CourtConstants.MAX_HITS_PER_SIDE
	if (
		state.hits_this_side > CourtConstants.MAX_HITS_PER_SIDE
		or event.hit_count > CourtConstants.MAX_HITS_PER_SIDE
	):
		_award_point(MatchState.opponent_of(side), outcomes)
		return
	state.last_hitter = event.player_id
	state.bounces = [0, 0]


func _handle_ball_bounced(event: PointEvent, outcomes: Array[RuleOutcome]) -> void:
	if not state.rally_active:
		return
	if state.serve_in_flight:
		if event.in_bounds and event.zone == required_service_zone():
			state.serve_in_flight = false
			state.bounces[MatchState.opponent_of(state.serving_side_index())] = (
				CourtConstants.MAX_BOUNCES_PER_SIDE
			)
		else:
			
			_handle_serve_fault(outcomes)
		return
	var hitter_side: int = MatchState.side_of(state.last_hitter)
	if not event.in_bounds or event.zone == ZONE_OUT:
		var receiver_side: int = MatchState.opponent_of(hitter_side)
		if state.bounces[receiver_side] >= CourtConstants.MAX_BOUNCES_PER_SIDE:
			
			
			
			_award_point(hitter_side, outcomes)
		else:
			_award_point(receiver_side, outcomes)
		return
	var bounce_side: int = _side_of_zone(event.zone)
	if bounce_side == CourtConstants.NO_PLAYER:
		return
	if bounce_side == hitter_side:
		
		_award_point(MatchState.opponent_of(hitter_side), outcomes)
		return
	state.bounces[bounce_side] += 1
	if state.bounces[bounce_side] > CourtConstants.MAX_BOUNCES_PER_SIDE:
		_award_point(MatchState.opponent_of(bounce_side), outcomes)


func _handle_ball_dead(event: PointEvent, outcomes: Array[RuleOutcome]) -> void:
	if not state.rally_active:
		return
	match event.cause:
		PointEvent.CAUSE_NET_STOP:
			if state.serve_in_flight:
				_handle_serve_fault(outcomes)
			else:
				_award_point(
					MatchState.opponent_of(MatchState.side_of(state.last_hitter)),
					outcomes
				)
		PointEvent.CAUSE_NET_TOUCH, PointEvent.CAUSE_BODY_TOUCH:
			
			_award_point(
				MatchState.opponent_of(MatchState.side_of(event.player_id)),
				outcomes
			)
		_:
			
			_award_point(MatchState.side_of(state.last_hitter), outcomes)





func _award_point(winning_side: int, outcomes: Array[RuleOutcome]) -> void:
	outcomes.append(RuleOutcome.point_to(winning_side))
	state.points[winning_side] += 1
	state.reset_point()
	if state.in_tiebreak:
		_resolve_tiebreak_point(winning_side, outcomes)
	else:
		_resolve_game_point(winning_side, outcomes)


func _resolve_game_point(winning_side: int, outcomes: Array[RuleOutcome]) -> void:
	var won: int = state.points[winning_side]
	var lost: int = state.points[MatchState.opponent_of(winning_side)]
	var sudden_death: bool = (
		config.no_ad
		and lost == CourtConstants.DEUCE_POINT_COUNT
		and won >= CourtConstants.POINTS_TO_WIN_GAME
	)
	var standard: bool = (
		won >= CourtConstants.POINTS_TO_WIN_GAME
		and won - lost >= CourtConstants.POINT_MARGIN_TO_WIN_GAME
	)
	if sudden_death or standard:
		_win_game(winning_side, outcomes)
		return
	_update_serving_side()


func _resolve_tiebreak_point(winning_side: int, outcomes: Array[RuleOutcome]) -> void:
	var won: int = state.points[winning_side]
	var lost: int = state.points[MatchState.opponent_of(winning_side)]
	if (
		won >= tiebreak_target()
		and won - lost >= CourtConstants.TIEBREAK_POINT_MARGIN
	):
		_win_game(winning_side, outcomes)
		return
	_update_serving_side()
	var played: int = won + lost
	if played % CourtConstants.TIEBREAK_CHANGE_ENDS_INTERVAL == 0:
		_change_ends(outcomes)


func _win_game(winning_side: int, outcomes: Array[RuleOutcome]) -> void:
	outcomes.append(RuleOutcome.game(winning_side))
	var was_tiebreak: bool = state.in_tiebreak
	state.games[winning_side] += 1
	state.points = [0, 0]
	state.in_tiebreak = false
	state.is_super_tiebreak = false
	state.serve_index = (state.serve_index + 1) % state.serve_order.size()
	state.serving_side = MatchState.Side.DEUCE
	state.no_ad_receiver_side = MatchState.Side.DEUCE

	var won_games: int = state.games[winning_side]
	var lost_games: int = state.games[MatchState.opponent_of(winning_side)]
	var total_games: int = won_games + lost_games
	var set_won: bool = (
		was_tiebreak
		or (
			won_games >= CourtConstants.GAMES_TO_WIN_SET
			and won_games - lost_games >= CourtConstants.GAME_MARGIN_TO_WIN_SET
		)
	)
	if set_won:
		_win_set(winning_side, outcomes)
	elif (
		won_games == CourtConstants.TIEBREAK_TRIGGER_GAMES
		and lost_games == CourtConstants.TIEBREAK_TRIGGER_GAMES
	):
		_start_tiebreak(false)
		outcomes.append(RuleOutcome.tiebreak_start())
	if (
		not state.match_over
		and total_games % CourtConstants.GAMES_PER_END_CHANGE
			== CourtConstants.ODD_GAME_REMAINDER
	):
		_change_ends(outcomes)


func _win_set(winning_side: int, outcomes: Array[RuleOutcome]) -> void:
	outcomes.append(RuleOutcome.set_won(winning_side))
	state.sets[winning_side] += 1
	state.completed_sets.append(
		Vector2i(state.games[CourtConstants.TEAM_HOST], state.games[CourtConstants.TEAM_GUEST])
	)
	state.games = [0, 0]
	state.current_set_index += 1
	if state.sets[winning_side] >= config.sets_to_win():
		state.match_over = true
		state.winner = winning_side
		outcomes.append(RuleOutcome.match_won(winning_side))
		return
	if _final_set_is_super_tiebreak():
		_start_tiebreak(true)
		outcomes.append(RuleOutcome.tiebreak_start())


func _start_tiebreak(super_tiebreak: bool) -> void:
	state.in_tiebreak = true
	state.is_super_tiebreak = super_tiebreak
	state.points = [0, 0]
	state.serving_side = MatchState.Side.DEUCE
	state.tiebreak_start_serve_index = state.serve_index
	state.reset_point()


func _change_ends(outcomes: Array[RuleOutcome]) -> void:
	state.ends_swapped = not state.ends_swapped
	outcomes.append(RuleOutcome.change_ends())


func _update_serving_side() -> void:
	var played: int = (
		state.points[CourtConstants.TEAM_HOST] + state.points[CourtConstants.TEAM_GUEST]
	)
	if (
		config.no_ad
		and not state.in_tiebreak
		and state.points[CourtConstants.TEAM_HOST] == CourtConstants.DEUCE_POINT_COUNT
		and state.points[CourtConstants.TEAM_GUEST] == CourtConstants.DEUCE_POINT_COUNT
	):
		
		state.serving_side = state.no_ad_receiver_side
		return
	if played % CourtConstants.SERVE_SIDE_ALTERNATION == 0:
		state.serving_side = MatchState.Side.DEUCE
	else:
		state.serving_side = MatchState.Side.AD





func _final_set_is_super_tiebreak() -> bool:
	return (
		config.super_tiebreak_final_set
		and state.current_set_index == config.final_set_index()
	)


func _side_of_zone(zone: StringName) -> int:
	var text: String = String(zone)
	if text.begins_with(ZONE_HOST_PREFIX):
		return state.side_at_end(CourtConstants.TEAM_HOST)
	if text.begins_with(ZONE_GUEST_PREFIX):
		return state.side_at_end(CourtConstants.TEAM_GUEST)
	return CourtConstants.NO_PLAYER


func _build_initial_state() -> MatchState:
	var initial := MatchState.new()
	var order: Array[int] = []
	for player_id: int in range(config.player_count()):
		order.append(player_id)
	initial.serve_order = order
	if config.doubles:
		initial.deuce_court_receiver = [
			CourtConstants.TEAM_HOST,
			CourtConstants.TEAM_GUEST,
		]
	if config.super_tiebreak_final_set and config.final_set_index() == 0:
		
		
		initial.in_tiebreak = true
		initial.is_super_tiebreak = true
	return initial

class_name MatchState
extends RefCounted










enum Side { DEUCE, AD }

var points: Array[int] = [0, 0]
var games: Array[int] = [0, 0]
var sets: Array[int] = [0, 0]


var completed_sets: Array[Vector2i] = []
var current_set_index: int = 0

var in_tiebreak: bool = false
var is_super_tiebreak: bool = false
var tiebreak_start_serve_index: int = 0


var serve_order: Array[int] = [CourtConstants.TEAM_HOST, CourtConstants.TEAM_GUEST]
var serve_index: int = 0


var serving_side: int = Side.DEUCE



var deuce_court_receiver: Array[int] = [CourtConstants.TEAM_HOST, CourtConstants.TEAM_GUEST]


var no_ad_receiver_side: int = Side.DEUCE

var ends_swapped: bool = false
var match_over: bool = false
var winner: int = CourtConstants.NO_PLAYER


var rally_active: bool = false
var serve_in_flight: bool = false
var serve_number: int = 1
var last_hitter: int = CourtConstants.NO_PLAYER
var bounces: Array[int] = [0, 0]
var hits_this_side: int = 0



static func side_of(player_id: int) -> int:
	return player_id % CourtConstants.TEAM_COUNT


static func opponent_of(side: int) -> int:
	return CourtConstants.LAST_SIDE_INDEX - side



func end_of_side(side: int) -> int:
	return opponent_of(side) if ends_swapped else side



func side_at_end(end: int) -> int:
	return opponent_of(end) if ends_swapped else end


func current_server() -> int:
	if serve_order.is_empty():
		return CourtConstants.NO_PLAYER
	if in_tiebreak:
		var played: int = points[CourtConstants.TEAM_HOST] + points[CourtConstants.TEAM_GUEST]
		var turn: int = (
			(played + CourtConstants.TIEBREAK_FIRST_TURN_OFFSET)
			/ CourtConstants.TIEBREAK_SERVE_TURN_LENGTH
		)
		return serve_order[(tiebreak_start_serve_index + turn) % serve_order.size()]
	return serve_order[serve_index % serve_order.size()]


func serving_side_index() -> int:
	return side_of(current_server())


func receiving_side_index() -> int:
	return opponent_of(serving_side_index())



func current_receiver() -> int:
	var receiving: int = receiving_side_index()
	var deuce_player: int = deuce_court_receiver[receiving]
	if serving_side == Side.DEUCE:
		return deuce_player
	return _partner_of(deuce_player, receiving)


func reset_rally() -> void:
	rally_active = false
	serve_in_flight = false
	last_hitter = CourtConstants.NO_PLAYER
	bounces = [0, 0]
	hits_this_side = 0


func reset_point() -> void:
	reset_rally()
	serve_number = 1



func point_name(side: int) -> StringName:
	if in_tiebreak:
		return StringName(str(points[side]))
	var own: int = points[side]
	var other: int = points[opponent_of(side)]
	if own < CourtConstants.POINTS_TO_WIN_GAME and other < CourtConstants.POINTS_TO_WIN_GAME:
		if own == CourtConstants.DEUCE_POINT_COUNT and other == CourtConstants.DEUCE_POINT_COUNT:
			return CourtConstants.POINT_NAME_DEUCE
		return CourtConstants.POINT_NAMES[own]
	if own == other:
		return CourtConstants.POINT_NAME_DEUCE
	if own > other:
		return CourtConstants.POINT_NAME_ADVANTAGE
	return CourtConstants.POINT_NAMES[CourtConstants.DEUCE_POINT_COUNT]


func copy() -> MatchState:
	var other := MatchState.new()
	other.points = points.duplicate()
	other.games = games.duplicate()
	other.sets = sets.duplicate()
	other.completed_sets = completed_sets.duplicate()
	other.current_set_index = current_set_index
	other.in_tiebreak = in_tiebreak
	other.is_super_tiebreak = is_super_tiebreak
	other.tiebreak_start_serve_index = tiebreak_start_serve_index
	other.serve_order = serve_order.duplicate()
	other.serve_index = serve_index
	other.serving_side = serving_side
	other.deuce_court_receiver = deuce_court_receiver.duplicate()
	other.no_ad_receiver_side = no_ad_receiver_side
	other.ends_swapped = ends_swapped
	other.match_over = match_over
	other.winner = winner
	other.rally_active = rally_active
	other.serve_in_flight = serve_in_flight
	other.serve_number = serve_number
	other.last_hitter = last_hitter
	other.bounces = bounces.duplicate()
	other.hits_this_side = hits_this_side
	return other


func to_dict() -> Dictionary:
	return {
		"points": points.duplicate(),
		"games": games.duplicate(),
		"sets": sets.duplicate(),
		"completed_sets": completed_sets.duplicate(),
		"current_set_index": current_set_index,
		"in_tiebreak": in_tiebreak,
		"is_super_tiebreak": is_super_tiebreak,
		"tiebreak_start_serve_index": tiebreak_start_serve_index,
		"serve_order": serve_order.duplicate(),
		"serve_index": serve_index,
		"serving_side": int(serving_side),
		"deuce_court_receiver": deuce_court_receiver.duplicate(),
		"no_ad_receiver_side": int(no_ad_receiver_side),
		"ends_swapped": ends_swapped,
		"match_over": match_over,
		"winner": winner,
		"rally_active": rally_active,
		"serve_in_flight": serve_in_flight,
		"serve_number": serve_number,
		"last_hitter": last_hitter,
		"bounces": bounces.duplicate(),
		"hits_this_side": hits_this_side,
	}


static func from_dict(data: Dictionary) -> MatchState:
	var state := MatchState.new()
	state.points.assign(data.get("points", [0, 0]))
	state.games.assign(data.get("games", [0, 0]))
	state.sets.assign(data.get("sets", [0, 0]))
	state.completed_sets.assign(data.get("completed_sets", []))
	state.current_set_index = int(data.get("current_set_index", 0))
	state.in_tiebreak = bool(data.get("in_tiebreak", false))
	state.is_super_tiebreak = bool(data.get("is_super_tiebreak", false))
	state.tiebreak_start_serve_index = int(data.get("tiebreak_start_serve_index", 0))
	state.serve_order.assign(
		data.get("serve_order", [CourtConstants.TEAM_HOST, CourtConstants.TEAM_GUEST])
	)
	state.serve_index = int(data.get("serve_index", 0))
	state.serving_side = data.get("serving_side", Side.DEUCE)
	state.deuce_court_receiver.assign(
		data.get("deuce_court_receiver", [CourtConstants.TEAM_HOST, CourtConstants.TEAM_GUEST])
	)
	state.no_ad_receiver_side = data.get("no_ad_receiver_side", Side.DEUCE)
	state.ends_swapped = bool(data.get("ends_swapped", false))
	state.match_over = bool(data.get("match_over", false))
	state.winner = int(data.get("winner", CourtConstants.NO_PLAYER))
	state.rally_active = bool(data.get("rally_active", false))
	state.serve_in_flight = bool(data.get("serve_in_flight", false))
	state.serve_number = int(data.get("serve_number", 1))
	state.last_hitter = int(data.get("last_hitter", CourtConstants.NO_PLAYER))
	state.bounces.assign(data.get("bounces", [0, 0]))
	state.hits_this_side = int(data.get("hits_this_side", 0))
	return state


func _partner_of(player_id: int, side: int) -> int:
	
	var partner: int = player_id + CourtConstants.TEAM_COUNT
	if partner >= CourtConstants.DOUBLES_PLAYER_COUNT:
		partner = player_id - CourtConstants.TEAM_COUNT
	if partner < 0 or not serve_order.has(partner):
		return side
	return partner

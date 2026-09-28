class_name TestMatchState
extends GdUnitTestSuite

const HOST: int = CourtConstants.TEAM_HOST
const GUEST: int = CourtConstants.TEAM_GUEST


func _doubles_state() -> MatchState:
	var state := MatchState.new()
	state.serve_order = [0, 1, 2, 3]
	state.deuce_court_receiver = [0, 1]
	return state





func test_even_player_ids_are_the_host_side() -> void:
	assert_int(MatchState.side_of(0)).is_equal(HOST)
	assert_int(MatchState.side_of(2)).is_equal(HOST)
	assert_int(MatchState.side_of(1)).is_equal(GUEST)
	assert_int(MatchState.side_of(3)).is_equal(GUEST)


func test_opponent_of_is_its_own_inverse() -> void:
	assert_int(MatchState.opponent_of(HOST)).is_equal(GUEST)
	assert_int(MatchState.opponent_of(MatchState.opponent_of(HOST))).is_equal(HOST)


func test_sides_start_at_their_own_ends() -> void:
	var state := MatchState.new()
	assert_int(state.end_of_side(HOST)).is_equal(HOST)
	assert_int(state.side_at_end(GUEST)).is_equal(GUEST)


func test_changing_ends_swaps_the_side_to_end_mapping() -> void:
	var state := MatchState.new()
	state.ends_swapped = true
	assert_int(state.end_of_side(HOST)).is_equal(GUEST)
	assert_int(state.side_at_end(GUEST)).is_equal(HOST)
	assert_int(state.side_at_end(state.end_of_side(HOST))).is_equal(HOST)





func test_server_follows_the_serve_index_between_games() -> void:
	var state := MatchState.new()
	assert_int(state.current_server()).is_equal(0)
	state.serve_index = 1
	assert_int(state.current_server()).is_equal(1)
	state.serve_index = 2
	assert_int(state.current_server()).is_equal(0)


func test_tiebreak_server_follows_the_one_two_two_pattern() -> void:
	var state := MatchState.new()
	state.in_tiebreak = true
	var servers: Array = []
	for played: int in range(10):
		state.points = [played, 0]
		servers.append(state.current_server())
	assert_array(servers).is_equal([0, 1, 1, 0, 0, 1, 1, 0, 0, 1])


func test_doubles_tiebreak_server_walks_the_whole_serving_order() -> void:
	var state := _doubles_state()
	state.in_tiebreak = true
	var servers: Array = []
	for played: int in range(9):
		state.points = [played, 0]
		servers.append(state.current_server())
	assert_array(servers).is_equal([0, 1, 1, 2, 2, 3, 3, 0, 0])


func test_tiebreak_server_respects_the_starting_serve_index() -> void:
	var state := MatchState.new()
	state.in_tiebreak = true
	state.tiebreak_start_serve_index = 1
	assert_int(state.current_server()).is_equal(1)
	state.points = [1, 0]
	assert_int(state.current_server()).is_equal(0)





func test_singles_receiver_is_the_other_player_on_both_sides() -> void:
	var state := MatchState.new()
	assert_int(state.current_receiver()).is_equal(GUEST)
	state.serving_side = MatchState.Side.AD
	assert_int(state.current_receiver()).is_equal(GUEST)


func test_doubles_receiving_sides_are_fixed_for_the_set() -> void:
	var state := _doubles_state()
	assert_int(state.current_receiver()).is_equal(1)
	state.serving_side = MatchState.Side.AD
	assert_int(state.current_receiver()).is_equal(3)

	state.serve_index = 1
	state.serving_side = MatchState.Side.DEUCE
	assert_int(state.current_receiver()).is_equal(0)
	state.serving_side = MatchState.Side.AD
	assert_int(state.current_receiver()).is_equal(2)





func test_point_names_below_deuce() -> void:
	var state := MatchState.new()
	var names: Array = []
	for scored: int in range(CourtConstants.POINTS_TO_WIN_GAME):
		state.points = [scored, 0]
		names.append(String(state.point_name(HOST)))
	assert_array(names).is_equal(["love", "15", "30", "40"])


func test_forty_all_reads_as_deuce() -> void:
	var state := MatchState.new()
	state.points = [3, 3]
	assert_str(String(state.point_name(HOST))).is_equal("deuce")
	assert_str(String(state.point_name(GUEST))).is_equal("deuce")


func test_advantage_and_the_other_side_reads_forty() -> void:
	var state := MatchState.new()
	state.points = [4, 3]
	assert_str(String(state.point_name(HOST))).is_equal("advantage")
	assert_str(String(state.point_name(GUEST))).is_equal("40")


func test_points_level_above_forty_read_as_deuce() -> void:
	var state := MatchState.new()
	state.points = [6, 6]
	assert_str(String(state.point_name(HOST))).is_equal("deuce")


func test_tiebreak_points_read_as_plain_numbers() -> void:
	var state := MatchState.new()
	state.in_tiebreak = true
	state.points = [5, 3]
	assert_str(String(state.point_name(HOST))).is_equal("5")
	assert_str(String(state.point_name(GUEST))).is_equal("3")





func test_reset_rally_clears_the_rally_but_keeps_the_serve_number() -> void:
	var state := MatchState.new()
	state.rally_active = true
	state.serve_in_flight = true
	state.serve_number = 2
	state.last_hitter = 1
	state.bounces = [1, 1]
	state.hits_this_side = 2
	state.reset_rally()
	assert_bool(state.rally_active).is_false()
	assert_bool(state.serve_in_flight).is_false()
	assert_int(state.last_hitter).is_equal(CourtConstants.NO_PLAYER)
	assert_array(state.bounces).is_equal([0, 0])
	assert_int(state.hits_this_side).is_equal(0)
	assert_int(state.serve_number).is_equal(2)


func test_reset_point_also_restores_the_first_serve() -> void:
	var state := MatchState.new()
	state.serve_number = 2
	state.reset_point()
	assert_int(state.serve_number).is_equal(1)





func test_copy_is_independent_of_the_original() -> void:
	var state := _doubles_state()
	state.points = [2, 1]
	state.games = [3, 4]
	state.sets = [1, 0]
	state.completed_sets = [Vector2i(6, 4)]
	state.ends_swapped = true

	var clone := state.copy()
	assert_array(clone.points).is_equal([2, 1])
	assert_array(clone.serve_order).is_equal([0, 1, 2, 3])
	assert_bool(clone.ends_swapped).is_true()

	clone.points[HOST] = 99
	clone.serve_order.append(4)
	assert_int(state.points[HOST]).is_equal(2)
	assert_int(state.serve_order.size()).is_equal(4)


func test_dictionary_round_trip_preserves_the_state() -> void:
	var state := _doubles_state()
	state.points = [3, 3]
	state.games = [6, 5]
	state.sets = [1, 1]
	state.completed_sets = [Vector2i(6, 4), Vector2i(3, 6)]
	state.current_set_index = 2
	state.in_tiebreak = true
	state.is_super_tiebreak = true
	state.tiebreak_start_serve_index = 2
	state.serve_index = 3
	state.serving_side = MatchState.Side.AD
	state.no_ad_receiver_side = MatchState.Side.AD
	state.ends_swapped = true
	state.match_over = false
	state.winner = CourtConstants.NO_PLAYER
	state.rally_active = true
	state.serve_in_flight = true
	state.serve_number = 2
	state.last_hitter = 2
	state.bounces = [1, 0]
	state.hits_this_side = 1

	var restored := MatchState.from_dict(state.to_dict())
	assert_dict(restored.to_dict()).is_equal(state.to_dict())
	assert_int(restored.current_server()).is_equal(state.current_server())

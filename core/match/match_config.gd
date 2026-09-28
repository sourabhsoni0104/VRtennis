class_name MatchConfig
extends RefCounted



var best_of_sets: int = CourtConstants.BEST_OF_THREE_SETS
var no_ad: bool = false
var super_tiebreak_final_set: bool = false
var doubles: bool = false
var surface: CourtGeometry.Surface = CourtGeometry.Surface.HARD


func _init(
	sets: int = CourtConstants.BEST_OF_THREE_SETS,
	use_no_ad: bool = false,
	use_super_tiebreak_final_set: bool = false,
	use_doubles: bool = false,
	court_surface: CourtGeometry.Surface = CourtGeometry.Surface.HARD
) -> void:
	best_of_sets = sets
	no_ad = use_no_ad
	super_tiebreak_final_set = use_super_tiebreak_final_set
	doubles = use_doubles
	surface = court_surface


func sets_to_win() -> int:
	return (
		best_of_sets / CourtConstants.SET_MAJORITY_DIVISOR
		+ CourtConstants.SET_MAJORITY_OFFSET
	)


func player_count() -> int:
	return (
		CourtConstants.DOUBLES_PLAYER_COUNT
		if doubles
		else CourtConstants.SINGLES_PLAYER_COUNT
	)



func final_set_index() -> int:
	return best_of_sets - CourtConstants.ZERO_BASED_OFFSET


func copy() -> MatchConfig:
	return MatchConfig.new(
		best_of_sets,
		no_ad,
		super_tiebreak_final_set,
		doubles,
		surface
	)


func to_dict() -> Dictionary:
	return {
		"best_of_sets": best_of_sets,
		"no_ad": no_ad,
		"super_tiebreak_final_set": super_tiebreak_final_set,
		"doubles": doubles,
		"surface": int(surface),
	}


static func from_dict(data: Dictionary) -> MatchConfig:
	var config := MatchConfig.new()
	config.best_of_sets = int(data.get("best_of_sets", CourtConstants.BEST_OF_THREE_SETS))
	config.no_ad = bool(data.get("no_ad", false))
	config.super_tiebreak_final_set = bool(data.get("super_tiebreak_final_set", false))
	config.doubles = bool(data.get("doubles", false))
	config.surface = data.get("surface", CourtGeometry.Surface.HARD)
	return config

class_name RuleOutcome
extends RefCounted







enum Type {
	POINT_TO,
	FAULT,
	DOUBLE_FAULT,
	LET_REPLAY,
	GAME,
	SET,
	MATCH,
	CHANGE_ENDS,
	TIEBREAK_START,
}

var type: Type
var player: int


func _init(outcome_type: Type, winning_side: int = CourtConstants.NO_PLAYER) -> void:
	type = outcome_type
	player = winning_side


static func point_to(winning_side: int) -> RuleOutcome:
	return RuleOutcome.new(Type.POINT_TO, winning_side)


static func fault() -> RuleOutcome:
	return RuleOutcome.new(Type.FAULT)


static func double_fault() -> RuleOutcome:
	return RuleOutcome.new(Type.DOUBLE_FAULT)


static func let_replay() -> RuleOutcome:
	return RuleOutcome.new(Type.LET_REPLAY)


static func game(winning_side: int) -> RuleOutcome:
	return RuleOutcome.new(Type.GAME, winning_side)


static func set_won(winning_side: int) -> RuleOutcome:
	return RuleOutcome.new(Type.SET, winning_side)


static func match_won(winning_side: int) -> RuleOutcome:
	return RuleOutcome.new(Type.MATCH, winning_side)


static func change_ends() -> RuleOutcome:
	return RuleOutcome.new(Type.CHANGE_ENDS)


static func tiebreak_start() -> RuleOutcome:
	return RuleOutcome.new(Type.TIEBREAK_START)

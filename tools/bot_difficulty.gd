class_name BotDifficulty
extends RefCounted









const LEVEL_MIN: int = 1
const LEVEL_MAX: int = 5


const MAX_SPEEDS: Array[float] = [4.0, 5.0, 5.8, 6.4, 7.0]



const REACTION_TICKS: Array[int] = [54, 40, 28, 18, 11]



const AIM_ERRORS: Array[float] = [0.230, 0.160, 0.105, 0.062, 0.030]



const TIMING_ERRORS_MS: Array[float] = [26.0, 18.0, 12.0, 7.0, 3.0]



const SHOT_QUALITIES: Array[float] = [0.25, 0.45, 0.65, 0.85, 1.0]



const LOW_MARGIN_CHANCES: Array[float] = [0.05, 0.12, 0.22, 0.35, 0.50]


const REACHES: Array[float] = [0.85, 0.95, 1.05, 1.15, 1.25]

var level: int
var max_speed: float
var reaction_ticks: int
var aim_error: float
var timing_error_ms: float
var shot_quality: float
var low_margin_chance: float
var reach: float


func _init(requested_level: int = LEVEL_MIN) -> void:
	level = clampi(requested_level, LEVEL_MIN, LEVEL_MAX)
	var index: int = level - LEVEL_MIN
	max_speed = MAX_SPEEDS[index]
	reaction_ticks = REACTION_TICKS[index]
	aim_error = AIM_ERRORS[index]
	timing_error_ms = TIMING_ERRORS_MS[index]
	shot_quality = SHOT_QUALITIES[index]
	low_margin_chance = LOW_MARGIN_CHANCES[index]
	reach = REACHES[index]


static func for_level(requested_level: int) -> BotDifficulty:
	return BotDifficulty.new(requested_level)

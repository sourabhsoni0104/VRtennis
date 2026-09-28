class_name DeterministicRng
extends RefCounted



var _state: int


func _init(seed: int) -> void:
	_state = seed & CourtConstants.RNG_MASK
	if _state == 0:
		_state = 1


func next_float() -> float:
	_state = (
		CourtConstants.RNG_MULTIPLIER * _state + CourtConstants.RNG_INCREMENT
	) & CourtConstants.RNG_MASK
	return float(_state) / CourtConstants.RNG_DIVISOR


func gaussian() -> float:
	var u1: float = maxf(next_float(), CourtConstants.VECTOR_EPSILON)
	var u2: float = next_float()
	return sqrt(-2.0 * log(u1)) * cos(TAU * u2)

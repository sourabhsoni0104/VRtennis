

class_name Fuzzer
extends RefCounted











const ITERATION_DEFAULT_COUNT = 1000
const ARGUMENT_FUZZER_INSTANCE := "fuzzer"
const ARGUMENT_ITERATIONS := "fuzzer_iterations"
const ARGUMENT_SEED := "fuzzer_seed"

var _iteration_index :int = 0
var _iteration_limit :int = ITERATION_DEFAULT_COUNT




func next_value() -> Variant:
	push_error("Invalid vall. Fuzzer not implemented 'next_value()'")
	return null



func iteration_index() -> int:
	return _iteration_index



func iteration_limit() -> int:
	return _iteration_limit

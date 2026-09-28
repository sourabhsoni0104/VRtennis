
class_name Fuzzers
extends Resource



static func rand_str(min_length: int, max_length :int, charset := StringFuzzer.DEFAULT_CHARSET) -> Fuzzer:
	return StringFuzzer.new(min_length, max_length, charset)



static func rangei(from: int, to: int) -> Fuzzer:
	return IntFuzzer.new(from, to)


static func rangef(from: float, to: float) -> Fuzzer:
	return FloatFuzzer.new(from, to)


static func rangev2(from: Vector2, to: Vector2) -> Fuzzer:
	return Vector2Fuzzer.new(from, to)



static func rangev3(from: Vector3, to: Vector3) -> Fuzzer:
	return Vector3Fuzzer.new(from, to)


static func eveni(from: int, to: int) -> Fuzzer:
	return IntFuzzer.new(from, to, IntFuzzer.EVEN)


static func oddi(from: int, to: int) -> Fuzzer:
	return IntFuzzer.new(from, to, IntFuzzer.ODD)

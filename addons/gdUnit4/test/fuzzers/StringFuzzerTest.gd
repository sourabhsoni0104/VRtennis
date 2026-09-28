
class_name StringFuzzerTest
extends GdUnitTestSuite


const __source = 'res://addons/gdUnit4/src/fuzzers/StringFuzzer.gd'


func test_extract_charset() -> void:
	assert_str(StringFuzzer.extract_charset("abc").get_string_from_utf8()).is_equal("abc")
	assert_str(StringFuzzer.extract_charset("abcDXG").get_string_from_utf8()).is_equal("abcDXG")
	assert_str(StringFuzzer.extract_charset("a-c").get_string_from_utf8()).is_equal("abc")
	assert_str(StringFuzzer.extract_charset("a-z").get_string_from_utf8()).is_equal("abcdefghijklmnopqrstuvwxyz")
	assert_str(StringFuzzer.extract_charset("A-Z").get_string_from_utf8()).is_equal("ABCDEFGHIJKLMNOPQRSTUVWXYZ")

	
	assert_str(StringFuzzer.extract_charset("-a-dA-D2-8+_").get_string_from_utf8()).is_equal("-abcdABCD2345678+_")
	
	assert_str(StringFuzzer.extract_charset("a-dA-D2-8+_-").get_string_from_utf8()).is_equal("abcdABCD2345678+_-")
	
	assert_str(StringFuzzer.extract_charset("a-d-A-D2-8+_").get_string_from_utf8()).is_equal("abcd-ABCD2345678+_")


func test_next_value() -> void:
	var pattern := "a-cD-X+2-5"
	var fuzzer := StringFuzzer.new(4, 128, pattern)
	var r := RegEx.new()
	r.compile("[%s]+" % pattern)
	for i in 100:
		var value :String = fuzzer.next_value()
		
		assert_int(value.length()).is_between(4, 128)
		
		assert_str(r.sub(value, "")).is_empty()

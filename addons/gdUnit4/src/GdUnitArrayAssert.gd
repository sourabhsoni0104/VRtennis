
class_name GdUnitArrayAssert
extends GdUnitAssert



func is_null() -> GdUnitArrayAssert:
	return self



func is_not_null() -> GdUnitArrayAssert:
	return self



@warning_ignore("unused_parameter")
func is_equal(expected :Variant) -> GdUnitArrayAssert:
	return self



@warning_ignore("unused_parameter")
func is_equal_ignoring_case(expected :Variant) -> GdUnitArrayAssert:
	return self



@warning_ignore("unused_parameter")
func is_not_equal(expected :Variant) -> GdUnitArrayAssert:
	return self



@warning_ignore("unused_parameter")
func is_not_equal_ignoring_case(expected :Variant) -> GdUnitArrayAssert:
	return self



func is_empty() -> GdUnitArrayAssert:
	return self



func is_not_empty() -> GdUnitArrayAssert:
	return self



@warning_ignore("unused_parameter", "shadowed_global_identifier")
func is_same(expected :Variant) -> GdUnitArrayAssert:
	return self




@warning_ignore("unused_parameter", "shadowed_global_identifier")
func is_not_same(expected :Variant) -> GdUnitArrayAssert:
	return self



@warning_ignore("unused_parameter")
func has_size(expectd: int) -> GdUnitArrayAssert:
	return self




@warning_ignore("unused_parameter")
func contains(expected :Variant) -> GdUnitArrayAssert:
	return self




@warning_ignore("unused_parameter")
func contains_exactly(expected :Variant) -> GdUnitArrayAssert:
	return self




@warning_ignore("unused_parameter")
func contains_exactly_in_any_order(expected :Variant) -> GdUnitArrayAssert:
	return self




@warning_ignore("unused_parameter")
func contains_same(expected :Variant) -> GdUnitArrayAssert:
	return self




@warning_ignore("unused_parameter")
func contains_same_exactly(expected :Variant) -> GdUnitArrayAssert:
	return self




@warning_ignore("unused_parameter")
func contains_same_exactly_in_any_order(expected :Variant) -> GdUnitArrayAssert:
	return self











@warning_ignore("unused_parameter")
func not_contains(expected :Variant) -> GdUnitArrayAssert:
	return self











@warning_ignore("unused_parameter")
func not_contains_same(expected :Variant) -> GdUnitArrayAssert:
	return self




@warning_ignore("unused_parameter")
func extract(func_name: String, args := Array()) -> GdUnitArrayAssert:
	return self




@warning_ignore("unused_parameter")
func extractv(
	extractor0 :GdUnitValueExtractor,
	extractor1 :GdUnitValueExtractor = null,
	extractor2 :GdUnitValueExtractor = null,
	extractor3 :GdUnitValueExtractor = null,
	extractor4 :GdUnitValueExtractor = null,
	extractor5 :GdUnitValueExtractor = null,
	extractor6 :GdUnitValueExtractor = null,
	extractor7 :GdUnitValueExtractor = null,
	extractor8 :GdUnitValueExtractor = null,
	extractor9 :GdUnitValueExtractor = null) -> GdUnitArrayAssert:
	return self



@warning_ignore("unused_parameter")
func override_failure_message(message :String) -> GdUnitArrayAssert:
	return self


@warning_ignore("unused_parameter")
func append_failure_message(message :String) -> GdUnitArrayAssert:
	return self

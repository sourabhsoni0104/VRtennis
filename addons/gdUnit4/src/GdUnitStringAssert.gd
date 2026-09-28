
class_name GdUnitStringAssert
extends GdUnitAssert



@warning_ignore("unused_parameter")
func is_equal(expected :Variant) -> GdUnitStringAssert:
	return self



@warning_ignore("unused_parameter")
func is_equal_ignoring_case(expected :Variant) -> GdUnitStringAssert:
	return self



@warning_ignore("unused_parameter")
func is_not_equal(expected :Variant) -> GdUnitStringAssert:
	return self



@warning_ignore("unused_parameter")
func is_not_equal_ignoring_case(expected :Variant) -> GdUnitStringAssert:
	return self



func is_empty() -> GdUnitStringAssert:
	return self



func is_not_empty() -> GdUnitStringAssert:
	return self



@warning_ignore("unused_parameter")
func contains(expected: String) -> GdUnitStringAssert:
	return self



@warning_ignore("unused_parameter")
func not_contains(expected: String) -> GdUnitStringAssert:
	return self



@warning_ignore("unused_parameter")
func contains_ignoring_case(expected: String) -> GdUnitStringAssert:
	return self



@warning_ignore("unused_parameter")
func not_contains_ignoring_case(expected: String) -> GdUnitStringAssert:
	return self



@warning_ignore("unused_parameter")
func starts_with(expected: String) -> GdUnitStringAssert:
	return self



@warning_ignore("unused_parameter")
func ends_with(expected: String) -> GdUnitStringAssert:
	return self



@warning_ignore("unused_parameter")
func has_length(length: int, comparator: int = Comparator.EQUAL) -> GdUnitStringAssert:
	return self

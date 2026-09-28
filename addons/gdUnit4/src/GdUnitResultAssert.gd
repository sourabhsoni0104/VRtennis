
class_name GdUnitResultAssert
extends GdUnitAssert



func is_null() -> GdUnitResultAssert:
	return self



func is_not_null() -> GdUnitResultAssert:
	return self



func is_empty() -> GdUnitResultAssert:
	return self



func is_success() -> GdUnitResultAssert:
	return self



func is_warning() -> GdUnitResultAssert:
	return self



func is_error() -> GdUnitResultAssert:
	return self



@warning_ignore("unused_parameter")
func contains_message(expected :String) -> GdUnitResultAssert:
	return self



@warning_ignore("unused_parameter")
func is_value(expected :Variant) -> GdUnitResultAssert:
	return self

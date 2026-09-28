
class_name GdUnitBoolAssert
extends GdUnitAssert



func is_null() -> GdUnitBoolAssert:
	return self



func is_not_null() -> GdUnitBoolAssert:
	return self



@warning_ignore("unused_parameter")
func is_equal(expected :Variant) -> GdUnitBoolAssert:
	return self



@warning_ignore("unused_parameter")
func is_not_equal(expected :Variant) -> GdUnitBoolAssert:
	return self



func is_true() -> GdUnitBoolAssert:
	return self



func is_false() -> GdUnitBoolAssert:
	return self



@warning_ignore("unused_parameter")
func override_failure_message(message :String) -> GdUnitBoolAssert:
	return self

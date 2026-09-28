
class_name GdUnitFloatAssert
extends GdUnitAssert



@warning_ignore("unused_parameter")
func is_equal(expected :Variant) -> GdUnitFloatAssert:
	return self



@warning_ignore("unused_parameter")
func is_not_equal(expected :Variant) -> GdUnitFloatAssert:
	return self



@warning_ignore("unused_parameter", "shadowed_global_identifier")
func is_equal_approx(expected :float, approx :float) -> GdUnitFloatAssert:
	return self



@warning_ignore("unused_parameter")
func is_less(expected :float) -> GdUnitFloatAssert:
	return self



@warning_ignore("unused_parameter")
func is_less_equal(expected :float) -> GdUnitFloatAssert:
	return self



@warning_ignore("unused_parameter")
func is_greater(expected :float) -> GdUnitFloatAssert:
	return self



@warning_ignore("unused_parameter")
func is_greater_equal(expected :float) -> GdUnitFloatAssert:
	return self



func is_negative() -> GdUnitFloatAssert:
	return self



func is_not_negative() -> GdUnitFloatAssert:
	return self



func is_zero() -> GdUnitFloatAssert:
	return self



func is_not_zero() -> GdUnitFloatAssert:
	return self



@warning_ignore("unused_parameter")
func is_in(expected :Array) -> GdUnitFloatAssert:
	return self



@warning_ignore("unused_parameter")
func is_not_in(expected :Array) -> GdUnitFloatAssert:
	return self



@warning_ignore("unused_parameter")
func is_between(from :float, to :float) -> GdUnitFloatAssert:
	return self

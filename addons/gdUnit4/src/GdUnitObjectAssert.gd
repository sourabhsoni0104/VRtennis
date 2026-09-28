
class_name GdUnitObjectAssert
extends GdUnitAssert



@warning_ignore("unused_parameter")
func is_equal(expected :Variant) -> GdUnitObjectAssert:
	return self



@warning_ignore("unused_parameter")
func is_not_equal(expected :Variant) -> GdUnitObjectAssert:
	return self



func is_null() -> GdUnitObjectAssert:
	return self



func is_not_null() -> GdUnitObjectAssert:
	return self



@warning_ignore("unused_parameter", "shadowed_global_identifier")
func is_same(expected :Variant) -> GdUnitObjectAssert:
	return self



@warning_ignore("unused_parameter")
func is_not_same(expected :Variant) -> GdUnitObjectAssert:
	return self



@warning_ignore("unused_parameter")
func is_instanceof(expected :Object) -> GdUnitObjectAssert:
	return self



@warning_ignore("unused_parameter")
func is_not_instanceof(expected :Variant) -> GdUnitObjectAssert:
	return self

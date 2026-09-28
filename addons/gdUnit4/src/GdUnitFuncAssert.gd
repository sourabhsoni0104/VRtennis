
class_name GdUnitFuncAssert
extends GdUnitAssert



func is_null() -> GdUnitFuncAssert:
	await Engine.get_main_loop().process_frame
	return self



func is_not_null() -> GdUnitFuncAssert:
	await Engine.get_main_loop().process_frame
	return self



@warning_ignore("unused_parameter")
func is_equal(expected :Variant) -> GdUnitFuncAssert:
	await Engine.get_main_loop().process_frame
	return self



@warning_ignore("unused_parameter")
func is_not_equal(expected :Variant) -> GdUnitFuncAssert:
	await Engine.get_main_loop().process_frame
	return self



func is_true() -> GdUnitFuncAssert:
	await Engine.get_main_loop().process_frame
	return self



func is_false() -> GdUnitFuncAssert:
	await Engine.get_main_loop().process_frame
	return self



@warning_ignore("unused_parameter")
func override_failure_message(message :String) -> GdUnitFuncAssert:
	return self






@warning_ignore("unused_parameter")
func wait_until(timeout :int) -> GdUnitFuncAssert:
	return self

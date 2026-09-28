
class_name GdUnitGodotErrorAssert
extends GdUnitAssert







func is_success() -> GdUnitGodotErrorAssert:
	await Engine.get_main_loop().process_frame
	return self







@warning_ignore("unused_parameter")
func is_runtime_error(expected_error :String) -> GdUnitGodotErrorAssert:
	await Engine.get_main_loop().process_frame
	return self







@warning_ignore("unused_parameter")
func is_push_warning(expected_warning :String) -> GdUnitGodotErrorAssert:
	await Engine.get_main_loop().process_frame
	return self







@warning_ignore("unused_parameter")
func is_push_error(expected_error :String) -> GdUnitGodotErrorAssert:
	await Engine.get_main_loop().process_frame
	return self

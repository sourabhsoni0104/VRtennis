
class_name GdUnitAssert
extends RefCounted



@warning_ignore("untyped_declaration")
func is_null():
	return self



@warning_ignore("untyped_declaration")
func is_not_null():
	return self



@warning_ignore("unused_parameter")
@warning_ignore("untyped_declaration")
func is_equal(expected):
	return self



@warning_ignore("unused_parameter")
@warning_ignore("untyped_declaration")
func is_not_equal(expected):
	return self


@warning_ignore("untyped_declaration")
func do_fail():
	return self



@warning_ignore("unused_parameter")
@warning_ignore("untyped_declaration")
func override_failure_message(message :String):
	return self




@warning_ignore("unused_parameter")
@warning_ignore("untyped_declaration")
func append_failure_message(message :String):
	return self

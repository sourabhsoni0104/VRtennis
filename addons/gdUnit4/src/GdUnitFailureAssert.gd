

class_name GdUnitFailureAssert
extends GdUnitAssert



func is_success() -> GdUnitFailureAssert:
	return self


func is_failed() -> GdUnitFailureAssert:
	return self



@warning_ignore("unused_parameter")
func has_line(expected :int) -> GdUnitFailureAssert:
	return self



@warning_ignore("unused_parameter")
func has_message(expected: String) -> GdUnitFailureAssert:
	return self



@warning_ignore("unused_parameter")
func starts_with_message(expected: String) -> GdUnitFailureAssert:
	return self



@warning_ignore("unused_parameter")
func contains_message(expected: String) -> GdUnitFailureAssert:
	return self

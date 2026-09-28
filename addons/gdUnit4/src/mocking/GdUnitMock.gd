class_name GdUnitMock
extends RefCounted


const CALL_REAL_FUNC = "CALL_REAL_FUNC"

const RETURN_DEFAULTS = "RETURN_DEFAULTS"


const RETURN_DEEP_STUB = "RETURN_DEEP_STUB"

var _value :Variant


func _init(value :Variant) -> void:
	_value = value







func on(obj :Object) -> Object:
	if not GdUnitMock._is_mock_or_spy( obj, "__do_return"):
		return obj
	return obj.__do_return(_value)



func checked(obj :Object) -> Object:
	push_warning("Using a deprecated function 'checked' use `on` instead")
	return on(obj)


static func _is_mock_or_spy(obj :Object, func_sig :String) -> bool:
	if obj is GDScript and not obj.get_script().has_script_method(func_sig):
		push_error("Error: You try to use a non mock or spy!")
		return false
	return true

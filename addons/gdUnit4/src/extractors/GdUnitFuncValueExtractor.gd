
extends GdUnitValueExtractor

var _func_names :PackedStringArray
var _args :Array

func _init(func_name :String, p_args :Array) -> void:
	_func_names = func_name.split(".")
	_args = p_args


func func_names() -> PackedStringArray:
	return _func_names


func args() -> Array:
	return _args












func extract_value(value :Variant) -> Variant:
	if value == null:
		return null
	for func_name in func_names():
		if GdArrayTools.is_array_type(value):
			var values := Array()
			for element :Variant in Array(value):
				values.append(_call_func(element, func_name))
			value = values
		else:
			value = _call_func(value, func_name)
		var type := typeof(value)
		if type == TYPE_STRING_NAME:
			return str(value)
		if type == TYPE_STRING and value == "n.a.":
			return value
	return value


func _call_func(value :Variant, func_name :String) -> Variant:
	
	
	if GdArrayTools.is_array_type(value) and func_name == "empty":
		return value.is_empty()

	if is_instance_valid(value):
		
		if value.has_method(func_name):
			var extract := Callable(value, func_name)
			if extract.is_valid():
				return value.call(func_name) if args().is_empty() else value.callv(func_name, args())
		else:
			
			var parameter :Variant = value.get(func_name)
			if parameter != null:
				return parameter
	
	if GdUnitSettings.is_verbose_assert_warnings():
		push_warning("Extracting value from element '%s' by func '%s' failed! Converting to \"n.a.\"" % [value, func_name])
	return "n.a."

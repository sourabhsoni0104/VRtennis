
class_name GdArrayTools
extends RefCounted


const max_elements := 32
const ARRAY_TYPES := [
	TYPE_ARRAY,
	TYPE_PACKED_BYTE_ARRAY,
	TYPE_PACKED_INT32_ARRAY,
	TYPE_PACKED_INT64_ARRAY,
	TYPE_PACKED_FLOAT32_ARRAY,
	TYPE_PACKED_FLOAT64_ARRAY,
	TYPE_PACKED_STRING_ARRAY,
	TYPE_PACKED_VECTOR2_ARRAY,
	TYPE_PACKED_VECTOR3_ARRAY,
	TYPE_PACKED_COLOR_ARRAY
]


static func is_array_type(value :Variant) -> bool:
	return is_type_array(typeof(value))


static func is_type_array(type :int) -> bool:
	return  type in ARRAY_TYPES




static func filter_value(array :Variant, value :Variant) -> Variant:
	if not is_array_type(array):
		return null
	var filtered_array :Variant = array.duplicate()
	var index :int = filtered_array.find(value)
	while index != -1:
		filtered_array.remove_at(index)
		index = filtered_array.find(value)
	return filtered_array



static func erase_value(array :Array, value :Variant) -> void:
	for element :Variant in array:
		if GdObjects.equals(element, value):
			array.erase(element)





static func scan_typed(array :Array) -> int:
	if array.is_empty():
		return TYPE_NIL
	var actual_type := GdObjects.TYPE_VARIANT
	for value :Variant in array:
		var current_type := typeof(value)
		if not actual_type in [GdObjects.TYPE_VARIANT, current_type]:
			return GdObjects.TYPE_VARIANT
		actual_type = current_type
	return actual_type













static func as_string(elements :Variant, encode_value := true) -> String:
	if not is_array_type(elements):
		return "ERROR: Not an Array Type!"
	var delemiter := ", "
	if elements == null:
		return "<null>"
	if elements.is_empty():
		return "<empty>"
	var prefix := _typeof_as_string(elements) if encode_value else ""
	var formatted := ""
	var index := 0
	for element :Variant in elements:
		if max_elements != -1 and index > max_elements:
			return prefix + "[" + formatted + delemiter + "...]"
		if formatted.length() > 0 :
			formatted += delemiter
		formatted += GdDefaultValueDecoder.decode(element) if encode_value else str(element)
		index += 1
	return prefix + "[" + formatted + "]"


static func _typeof_as_string(value :Variant) -> String:
	var type := typeof(value)
	
	if type == TYPE_ARRAY:
		return ""
	return GdObjects.typeof_as_string(value)

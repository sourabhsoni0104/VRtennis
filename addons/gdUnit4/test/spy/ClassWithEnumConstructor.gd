class_name ClassWithEnumConstructor
extends RefCounted

enum MyEnumValue {
	ONE = 10,
	TWO = 20
}

var _value :MyEnumValue = MyEnumValue.ONE



func _init(value :MyEnumValue, _second_parameter :PackedStringArray) -> void:
	_value = value



func set_value(value :MyEnumValue) -> void:
	_value = value

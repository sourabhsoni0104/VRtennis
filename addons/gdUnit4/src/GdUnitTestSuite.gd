











@icon("res://addons/gdUnit4/src/ui/settings/logo.png")
class_name GdUnitTestSuite
extends Node

const NO_ARG :Variant = GdUnitConstants.NO_ARG


@warning_ignore("unused_private_class_variable")
var __is_skipped := false
@warning_ignore("unused_private_class_variable")
var __skip_reason :String = "Unknow."
var __active_test_case :String
var __awaiter := __gdunit_awaiter()






func __lazy_load(script_path :String) -> GDScript:
	return GdUnitAssertions.__lazy_load(script_path)


func __gdunit_assert() -> GDScript:
	return __lazy_load("res://addons/gdUnit4/src/asserts/GdUnitAssertImpl.gd")


func __gdunit_tools() -> GDScript:
	return __lazy_load("res://addons/gdUnit4/src/core/GdUnitTools.gd")


func __gdunit_file_access() -> GDScript:
	return __lazy_load("res://addons/gdUnit4/src/core/GdUnitFileAccess.gd")


func __gdunit_awaiter() -> Object:
	return __lazy_load("res://addons/gdUnit4/src/GdUnitAwaiter.gd").new()


func __gdunit_argument_matchers() -> GDScript:
	return __lazy_load("res://addons/gdUnit4/src/matchers/GdUnitArgumentMatchers.gd")


func __gdunit_object_interactions() -> GDScript:
	return __lazy_load("res://addons/gdUnit4/src/core/GdUnitObjectInteractions.gd")




func before() -> void:
	pass




func after() -> void:
	pass




func before_test() -> void:
	pass




func after_test() -> void:
	pass


func is_failure(_expected_failure :String = NO_ARG) -> bool:
	return Engine.get_meta("GD_TEST_FAILURE") if Engine.has_meta("GD_TEST_FAILURE") else false


func set_active_test_case(test_case :String) -> void:
	__active_test_case = test_case





func error_as_string(error_number :int) -> String:
	return error_string(error_number)



func auto_free(obj :Variant) -> Variant:
	var execution_context := GdUnitThreadManager.get_current_context().get_execution_context()
	if execution_context != null:
		return execution_context.register_auto_free(obj)
	else:
		if is_instance_valid(obj):
			obj.queue_free()
		return obj


@warning_ignore("native_method_override")
func add_child(node :Node, force_readable_name := false, internal := Node.INTERNAL_MODE_DISABLED) -> void:
	super.add_child(node, force_readable_name, internal)
	var execution_context := GdUnitThreadManager.get_current_context().get_execution_context()
	if execution_context != null:
		execution_context.orphan_monitor_start()





func discard_error_interupted_by_timeout() -> void:
	__gdunit_tools().register_expect_interupted_by_timeout(self, __active_test_case)





func create_temp_dir(relative_path :String) -> String:
	return __gdunit_file_access().create_temp_dir(relative_path)




func clean_temp_dir() -> void:
	__gdunit_file_access().clear_tmp()





func create_temp_file(relative_path :String, file_name :String, mode := FileAccess.WRITE) -> FileAccess:
	return __gdunit_file_access().create_temp_file(relative_path, file_name, mode)



func resource_as_array(resource_path :String) -> PackedStringArray:
	return __gdunit_file_access().resource_as_array(resource_path)



func resource_as_string(resource_path :String) -> String:
	return __gdunit_file_access().resource_as_string(resource_path)



func resource_as_var(resource_path :String) -> Variant:
	return str_to_var(__gdunit_file_access().resource_as_string(resource_path))




func clear_push_errors() -> void:
	__gdunit_tools().clear_push_errors()







func await_signal_on(source :Object, signal_name :String, args :Array = [], timeout :int = 2000) -> Variant:
	return await __awaiter.await_signal_on(source, signal_name, args, timeout)



func await_idle_frame() -> void:
	await __awaiter.await_idle_frame()









func await_millis(timeout :int) -> void:
	await __awaiter.await_millis(timeout)













func scene_runner(scene :Variant, verbose := false) -> GdUnitSceneRunner:
	return auto_free(__lazy_load("res://addons/gdUnit4/src/core/GdUnitSceneRunnerImpl.gd").new(scene, verbose))





const RETURN_DEFAULTS = GdUnitMock.RETURN_DEFAULTS

const CALL_REAL_FUNC = GdUnitMock.CALL_REAL_FUNC


const RETURN_DEEP_STUB = GdUnitMock.RETURN_DEEP_STUB



func mock(clazz :Variant, mock_mode := RETURN_DEFAULTS) -> Variant:
	return __lazy_load("res://addons/gdUnit4/src/mocking/GdUnitMockBuilder.gd").build(clazz, mock_mode)



func spy(instance :Variant) -> Variant:
	return __lazy_load("res://addons/gdUnit4/src/spy/GdUnitSpyBuilder.gd").build(instance)








func do_return(value :Variant) -> GdUnitMock:
	return GdUnitMock.new(value)



func verify(obj :Variant, times := 1) -> Variant:
	return __gdunit_object_interactions().verify(obj, times)



func verify_no_interactions(obj :Variant) -> GdUnitAssert:
	return __gdunit_object_interactions().verify_no_interactions(obj)



func verify_no_more_interactions(obj :Variant) -> GdUnitAssert:
	return __gdunit_object_interactions().verify_no_more_interactions(obj)



func reset(obj :Variant) -> void:
	__gdunit_object_interactions().reset(obj)














func monitor_signals(source :Object, _auto_free := true) -> Object:
	__lazy_load("res://addons/gdUnit4/src/core/thread/GdUnitThreadManager.gd")\
		.get_current_context()\
		.get_signal_collector()\
		.register_emitter(source)
	return auto_free(source) if _auto_free else source




func any() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().any()



func any_bool() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_BOOL)



func any_int() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_INT)



func any_float() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_FLOAT)



func any_string() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_STRING)



func any_color() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_COLOR)



func any_vector() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_types([
		TYPE_VECTOR2,
		TYPE_VECTOR2I,
		TYPE_VECTOR3,
		TYPE_VECTOR3I,
		TYPE_VECTOR4,
		TYPE_VECTOR4I,
	])



func any_vector2() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_VECTOR2)



func any_vector2i() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_VECTOR2I)



func any_vector3() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_VECTOR3)



func any_vector3i() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_VECTOR3I)



func any_vector4() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_VECTOR4)



func any_vector4i() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_VECTOR4I)



func any_rect2() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_RECT2)



func any_plane() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_PLANE)



func any_quat() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_QUATERNION)



func any_aabb() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_AABB)



func any_basis() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_BASIS)



func any_transform_2d() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_TRANSFORM2D)



func any_transform_3d() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_TRANSFORM3D)



func any_node_path() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_NODE_PATH)



func any_rid() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_RID)



func any_object() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_OBJECT)



func any_dictionary() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_DICTIONARY)



func any_array() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_ARRAY)



func any_packed_byte_array() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_PACKED_BYTE_ARRAY)



func any_packed_int32_array() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_PACKED_INT32_ARRAY)



func any_packed_int64_array() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_PACKED_INT64_ARRAY)



func any_packed_float32_array() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_PACKED_FLOAT32_ARRAY)



func any_packed_float64_array() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_PACKED_FLOAT64_ARRAY)



func any_packed_string_array() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_PACKED_STRING_ARRAY)



func any_packed_vector2_array() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_PACKED_VECTOR2_ARRAY)



func any_packed_vector3_array() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_PACKED_VECTOR3_ARRAY)



func any_packed_color_array() -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().by_type(TYPE_PACKED_COLOR_ARRAY)



func any_class(clazz :Object) -> GdUnitArgumentMatcher:
	return __gdunit_argument_matchers().any_class(clazz)




func extr(func_name :String, args := Array()) -> GdUnitValueExtractor:
	return __lazy_load("res://addons/gdUnit4/src/extractors/GdUnitFuncValueExtractor.gd").new(func_name, args)



func tuple(arg0 :Variant,
	arg1 :Variant=NO_ARG,
	arg2 :Variant=NO_ARG,
	arg3 :Variant=NO_ARG,
	arg4 :Variant=NO_ARG,
	arg5 :Variant=NO_ARG,
	arg6 :Variant=NO_ARG,
	arg7 :Variant=NO_ARG,
	arg8 :Variant=NO_ARG,
	arg9 :Variant=NO_ARG) -> GdUnitTuple:
	return GdUnitTuple.new(arg0, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9)






func assert_that(current :Variant) -> GdUnitAssert:
	match typeof(current):
		TYPE_BOOL:
			return assert_bool(current)
		TYPE_INT:
			return assert_int(current)
		TYPE_FLOAT:
			return assert_float(current)
		TYPE_STRING:
			return assert_str(current)
		TYPE_VECTOR2, TYPE_VECTOR2I, TYPE_VECTOR3, TYPE_VECTOR3I, TYPE_VECTOR4, TYPE_VECTOR4I:
			return assert_vector(current, false)
		TYPE_DICTIONARY:
			return assert_dict(current)
		TYPE_ARRAY, TYPE_PACKED_BYTE_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY,\
		TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_STRING_ARRAY,\
		TYPE_PACKED_VECTOR2_ARRAY, TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_COLOR_ARRAY:
			return assert_array(current, false)
		TYPE_OBJECT, TYPE_NIL:
			return assert_object(current)
		_:
			return __gdunit_assert().new(current)



func assert_bool(current :Variant) -> GdUnitBoolAssert:
	return __lazy_load("res://addons/gdUnit4/src/asserts/GdUnitBoolAssertImpl.gd").new(current)



func assert_str(current :Variant) -> GdUnitStringAssert:
	return __lazy_load("res://addons/gdUnit4/src/asserts/GdUnitStringAssertImpl.gd").new(current)



func assert_int(current :Variant) -> GdUnitIntAssert:
	return __lazy_load("res://addons/gdUnit4/src/asserts/GdUnitIntAssertImpl.gd").new(current)



func assert_float(current :Variant) -> GdUnitFloatAssert:
	return __lazy_load("res://addons/gdUnit4/src/asserts/GdUnitFloatAssertImpl.gd").new(current)








func assert_vector(current :Variant, type_check := true) -> GdUnitVectorAssert:
	return __lazy_load("res://addons/gdUnit4/src/asserts/GdUnitVectorAssertImpl.gd").new(current, type_check)



func assert_array(current :Variant, type_check := true) -> GdUnitArrayAssert:
	return __lazy_load("res://addons/gdUnit4/src/asserts/GdUnitArrayAssertImpl.gd").new(current, type_check)



func assert_dict(current :Variant) -> GdUnitDictionaryAssert:
	return __lazy_load("res://addons/gdUnit4/src/asserts/GdUnitDictionaryAssertImpl.gd").new(current)



func assert_file(current :Variant) -> GdUnitFileAssert:
	return __lazy_load("res://addons/gdUnit4/src/asserts/GdUnitFileAssertImpl.gd").new(current)



func assert_object(current :Variant) -> GdUnitObjectAssert:
	return __lazy_load("res://addons/gdUnit4/src/asserts/GdUnitObjectAssertImpl.gd").new(current)


func assert_result(current :Variant) -> GdUnitResultAssert:
	return __lazy_load("res://addons/gdUnit4/src/asserts/GdUnitResultAssertImpl.gd").new(current)



func assert_func(instance :Object, func_name :String, args := Array()) -> GdUnitFuncAssert:
	return __lazy_load("res://addons/gdUnit4/src/asserts/GdUnitFuncAssertImpl.gd").new(instance, func_name, args)



func assert_signal(instance :Object) -> GdUnitSignalAssert:
	return __lazy_load("res://addons/gdUnit4/src/asserts/GdUnitSignalAssertImpl.gd").new(instance)









func assert_failure(assertion :Callable) -> GdUnitFailureAssert:
	return __lazy_load("res://addons/gdUnit4/src/asserts/GdUnitFailureAssertImpl.gd").new().execute(assertion)









func assert_failure_await(assertion :Callable) -> GdUnitFailureAssert:
	return await __lazy_load("res://addons/gdUnit4/src/asserts/GdUnitFailureAssertImpl.gd").new().execute_and_await(assertion)














func assert_error(current :Callable) -> GdUnitGodotErrorAssert:
	return __lazy_load("res://addons/gdUnit4/src/asserts/GdUnitGodotErrorAssertImpl.gd").new(current)


func assert_not_yet_implemented() -> void:
	__gdunit_assert().new(null).do_fail()


func fail(message :String) -> void:
	__gdunit_assert().new(null).report_error(message)



func ResourcePath() -> String:
	return get_script().resource_path

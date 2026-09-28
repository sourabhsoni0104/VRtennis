class_name GdUnitSpyTest
extends GdUnitTestSuite


func before() -> void:
	
	ProjectSettings.set_setting(GdUnitSettings.REPORT_ASSERT_ERRORS, false)


func test_spy_instance_id_is_unique() -> void:
	var m1  :Variant = spy(RefCounted.new())
	var m2  :Variant = spy(RefCounted.new())
	
	assert_that(m1.__instance_id()).is_not_equal(m2.__instance_id())
	assert_object(m1).is_not_same(m2)


func test_cant_spy_is_not_a_instance() -> void:
	
	var spy_node :Variant = spy(Node)
	assert_object(spy_node).is_null()


func test_spy_on_Node() -> void:
	var instance :Node = auto_free(Node.new())
	var spy_node :Variant = spy(instance)

	
	verify_no_interactions(spy_node)

	assert_object(spy_node)\
		.is_not_null()\
		.is_instanceof(Node)\
		.is_not_same(instance)

	
	spy_node.set_process(false)

	
	verify(spy_node).set_process(false)
	
	verify(spy_node).set_process(false)

	
	spy_node.set_process(false)
	
	verify(spy_node, 2).set_process(false)
	verify(spy_node, 2).set_process(false)


func test_spy_source_with_class_name_by_resource_path() -> void:
	var instance :Object = auto_free(load('res://addons/gdUnit4/test/mocker/resources/GD-256/world.gd').new())
	var m :Variant = spy(instance)
	var head :String = m.get_script().source_code.substr(0, 200)
	assert_str(head)\
		.contains("class_name DoubledMunderwoodPathingWorld")\
		.contains("extends 'res://addons/gdUnit4/test/mocker/resources/GD-256/world.gd'")


func test_spy_source_with_class_name_by_class() -> void:
	var m :Variant = spy(auto_free(Munderwood_Pathing_World.new()))
	var head :String = m.get_script().source_code.substr(0, 200)
	assert_str(head)\
		.contains("class_name DoubledMunderwoodPathingWorld")\
		.contains("extends 'res://addons/gdUnit4/test/mocker/resources/GD-256/world.gd'")


func test_spy_extends_godot_class() -> void:
	var m :Variant = spy(auto_free(World3D.new()))
	var head :String = m.get_script().source_code.substr(0, 200)
	assert_str(head)\
		.contains("class_name DoubledWorld")\
		.contains("extends World3D")


func test_spy_on_custom_class() -> void:
	var instance :AdvancedTestClass = auto_free(AdvancedTestClass.new())
	var spy_instance :Variant = spy(instance)

	
	verify_no_interactions(spy_instance)

	assert_object(spy_instance)\
		.is_not_null()\
		.is_instanceof(AdvancedTestClass)\
		.is_not_same(instance)

	spy_instance.setup_local_to_scene()
	verify(spy_instance, 1).setup_local_to_scene()

	
	spy_instance.get_area("test_a")
	spy_instance.get_area("test_b")
	spy_instance.get_area("test_c")

	
	verify(spy_instance, 1).get_area("test_a")
	verify(spy_instance, 1).get_area("test_b")
	verify(spy_instance, 1).get_area("test_c")
	
	spy_instance.get_area("test_c")
	verify(spy_instance, 1).get_area("test_a")
	verify(spy_instance, 1).get_area("test_b")
	verify(spy_instance, 2).get_area("test_c")

	
	verify(spy_instance, 0).get_area("test_no")



func test_spy_class_with_custom_formattings() -> void:
	var resource := load("res://addons/gdUnit4/test/mocker/resources/ClassWithCustomFormattings.gd")
	var do_spy :Variant = spy(auto_free(resource.new("test")))
	do_spy.a1("set_name", "", true)
	verify(do_spy, 1).a1("set_name", "", true)
	verify_no_more_interactions(do_spy)
	assert_failure(func() -> void: verify_no_interactions(do_spy))\
		.is_failed() \
		.has_line(117)


func test_spy_copied_class_members() -> void:
	var instance :Object = auto_free(load("res://addons/gdUnit4/test/mocker/resources/TestPersion.gd").new("user-x", "street", 56616))
	assert_that(instance._name).is_equal("user-x")
	assert_that(instance._value).is_equal(1024)
	assert_that(instance._address._street).is_equal("street")
	assert_that(instance._address._code).is_equal(56616)

	
	var spy_instance :Variant = spy(instance)
	reset(spy_instance)

	
	assert_that(spy_instance._name).is_equal("user-x")
	assert_that(spy_instance._value).is_equal(1024)
	assert_that(spy_instance._address._street).is_equal("street")
	assert_that(spy_instance._address._code).is_equal(56616)

	spy_instance._value = 2048
	assert_that(instance._value).is_equal(1024)
	assert_that(spy_instance._value).is_equal(2048)


func test_spy_copied_class_members_on_node() -> void:
	var node :Node = auto_free(Node.new())
	
	
	
	
	assert_that(spy(node).name).is_equal("<empty>")

	node.set_name("foo")
	assert_that(spy(node).name).is_equal("foo")


func test_spy_on_inner_class() -> void:
	var instance :AdvancedTestClass.AtmosphereData = auto_free(AdvancedTestClass.AtmosphereData.new())
	var spy_instance :AdvancedTestClass.AtmosphereData = spy(instance)

	
	verify_no_interactions(spy_instance)

	assert_object(spy_instance)\
		.is_not_null()\
		.is_instanceof(AdvancedTestClass.AtmosphereData)\
		.is_not_same(instance)

	spy_instance.set_data(AdvancedTestClass.AtmosphereData.SMOKY, 1.2)
	spy_instance.set_data(AdvancedTestClass.AtmosphereData.SMOKY, 1.3)
	verify(spy_instance, 1).set_data(AdvancedTestClass.AtmosphereData.SMOKY, 1.2)
	verify(spy_instance, 1).set_data(AdvancedTestClass.AtmosphereData.SMOKY, 1.3)


func test_spy_on_singleton() -> void:
	await assert_error(func () -> void:
							var spy_node_ :Variant = spy(Input)
							assert_object(spy_node_).is_null()
							await await_idle_frame()).is_push_error("Spy on a Singleton is not allowed! 'Input'")


func test_example_verify() -> void:
	var instance :Node = auto_free(Node.new())
	var spy_node :Variant = spy(instance)

	
	verify_no_interactions(spy_node)

	
	spy_node.set_process(false) 
	spy_node.set_process(true) 
	spy_node.set_process(true) 

	
	verify(spy_node, 2).set_process(true) 
	verify(spy_node, 1).set_process(false)

	
	verify(spy_node, 3).set_process(any_bool())


func test_verify_fail() -> void:
	var instance :Node = auto_free(Node.new())
	var spy_node :Variant = spy(instance)

	
	spy_node.set_process(true) 
	spy_node.set_process(true) 

	
	verify(spy_node, 2).set_process(true)

	
	var expected_error := """
		Expecting interaction on:
			'set_process(true :bool)'	1 time's
		But found interactions on:
			'set_process(true :bool)'	2 time's""" \
			.dedent().trim_prefix("\n")
	assert_failure(func() -> void: verify(spy_node, 1).set_process(true)) \
		.is_failed() \
		.has_line(219) \
		.has_message(expected_error)


func test_verify_func_interaction_wiht_PoolStringArray() -> void:
	var spy_instance :ClassWithPoolStringArrayFunc = spy(ClassWithPoolStringArrayFunc.new())

	spy_instance.set_values(PackedStringArray())

	verify(spy_instance).set_values(PackedStringArray())
	verify_no_more_interactions(spy_instance)


func test_verify_func_interaction_wiht_PackedStringArray_fail() -> void:
	var spy_instance :ClassWithPoolStringArrayFunc = spy(ClassWithPoolStringArrayFunc.new())

	spy_instance.set_values(PackedStringArray())

	
	var expected_error := """
		Expecting interaction on:
			'set_values([] :Array)'	1 time's
		But found interactions on:
			'set_values([] :PackedStringArray)'	1 time's""" \
			.dedent().trim_prefix("\n")
	assert_failure(func() -> void: verify(spy_instance, 1).set_values([])) \
		.is_failed() \
		.has_line(246) \
		.has_message(expected_error)

	reset(spy_instance)
	
	spy_instance.set_values(PackedStringArray())
	spy_instance.set_values(PackedStringArray(["a", "b"]))
	spy_instance.set_values([1, 2])
	expected_error = """
		Expecting interaction on:
			'set_values([] :Array)'	1 time's
		But found interactions on:
			'set_values([] :PackedStringArray)'	1 time's
			'set_values(["a", "b"] :PackedStringArray)'	1 time's
			'set_values([1, 2] :Array)'	1 time's""" \
			.dedent().trim_prefix("\n")
	assert_failure(func() -> void: verify(spy_instance, 1).set_values([])) \
		.is_failed() \
		.has_line(264) \
		.has_message(expected_error)


func test_reset() -> void:
	var instance :Node = auto_free(Node.new())
	var spy_node :Variant = spy(instance)

	
	spy_node.set_process(false) 
	spy_node.set_process(true) 
	spy_node.set_process(true) 

	verify(spy_node, 2).set_process(true)
	verify(spy_node, 1).set_process(false)

	
	reset(spy_node)
	
	verify_no_interactions(spy_node)


func test_verify_no_interactions() -> void:
	var instance :Node = auto_free(Node.new())
	var spy_node :Variant = spy(instance)

	
	verify_no_interactions(spy_node)


func test_verify_no_interactions_fails() -> void:
	var instance :Node = auto_free(Node.new())
	var spy_node :Variant = spy(instance)

	
	spy_node.set_process(false) 
	spy_node.set_process(true) 
	spy_node.set_process(true) 

	var expected_error :="""
		Expecting no more interactions!
		But found interactions on:
			'set_process(false :bool)'	1 time's
			'set_process(true :bool)'	2 time's""" \
			.dedent().trim_prefix("\n")
	
	assert_failure(func() -> void: verify_no_interactions(spy_node)) \
		.is_failed() \
		.has_line(312) \
		.has_message(expected_error)


func test_verify_no_more_interactions() -> void:
	var instance :Node = auto_free(Node.new())
	var spy_node :Variant = spy(instance)

	spy_node.is_ancestor_of(instance)
	spy_node.set_process(false)
	spy_node.set_process(true)
	spy_node.set_process(true)

	
	verify(spy_node, 1).is_ancestor_of(instance)
	verify(spy_node, 2).set_process(true)
	verify(spy_node, 1).set_process(false)

	
	verify_no_more_interactions(spy_node)


func test_verify_no_more_interactions_but_has() -> void:
	var instance :Node = auto_free(Node.new())
	var spy_node :Variant = spy(instance)

	spy_node.is_ancestor_of(instance)
	spy_node.set_process(false)
	spy_node.set_process(true)
	spy_node.set_process(true)

	
	spy_node.is_inside_tree()
	spy_node.is_inside_tree()
	
	spy_node.find_child("mask")
	
	spy_node.find_child("mask", false, false)

	
	verify(spy_node, 1).is_ancestor_of(instance)
	verify(spy_node, 2).set_process(true)
	verify(spy_node, 1).set_process(false)

	
	
	var expected_error :="""
		Expecting no more interactions!
		But found interactions on:
			'is_inside_tree()'	2 time's
			'find_child(mask :String, true :bool, true :bool)'	1 time's
			'find_child(mask :String, false :bool, false :bool)'	1 time's""" \
			.dedent().trim_prefix("\n")
	assert_failure(func() -> void: verify_no_more_interactions(spy_node)) \
		.is_failed() \
		.has_line(367) \
		.has_message(expected_error)


class ClassWithStaticFunctions:

	static func foo() -> void:
		pass

	static func bar() -> void:
		pass


func test_create_spy_static_func_untyped() -> void:
	var instance :Variant = spy(ClassWithStaticFunctions.new())
	assert_object(instance).is_not_null()


func test_spy_snake_case_named_class_by_resource_path() -> void:
	var instance_a :Object = load("res://addons/gdUnit4/test/mocker/resources/snake_case.gd").new()
	var spy_a :Variant = spy(instance_a)
	assert_object(spy_a).is_not_null()

	spy_a.custom_func()
	verify(spy_a).custom_func()
	verify_no_more_interactions(spy_a)

	var instance_b :Object = load("res://addons/gdUnit4/test/mocker/resources/snake_case_class_name.gd").new()
	var spy_b :Variant = spy(instance_b)
	assert_object(spy_b).is_not_null()

	spy_b.custom_func()
	verify(spy_b).custom_func()
	verify_no_more_interactions(spy_b)


func test_spy_snake_case_named_class_by_class() -> void:
	var do_spy :Variant = spy(snake_case_class_name.new())
	assert_object(do_spy).is_not_null()

	do_spy.custom_func()
	verify(do_spy).custom_func()
	verify_no_more_interactions(do_spy)

	
	var spy_tcp_server :Variant = spy(TCPServer.new())
	assert_object(spy_tcp_server).is_not_null()

	spy_tcp_server.is_listening()
	spy_tcp_server.is_connection_available()
	verify(spy_tcp_server).is_listening()
	verify(spy_tcp_server).is_connection_available()
	verify_no_more_interactions(spy_tcp_server)


const Issue = preload("res://addons/gdUnit4/test/resources/issues/gd-166/issue.gd")
const Type = preload("res://addons/gdUnit4/test/resources/issues/gd-166/types.gd")


func test_spy_preload_class_GD_166() -> void:
	var instance :Object = auto_free(Issue.new())
	var spy_instance :Variant = spy(instance)

	spy_instance.type = Type.FOO
	verify(spy_instance, 1)._set_type_name(Type.FOO)
	assert_int(spy_instance.type).is_equal(Type.FOO)
	assert_str(spy_instance.type_name).is_equal("FOO")


var _test_signal_args := Array()
func _emit_ready(a :String, b :String, c :Variant = null) -> void:
	_test_signal_args = [a, b, c]



func test_spy_Node_use_real_func_vararg() -> void:
	
	var instance := Node.new()
	instance.connect("ready", _emit_ready)
	assert_that(_test_signal_args).is_empty()
	var spy_node :Variant = spy(auto_free(instance))
	assert_that(spy_node).is_not_null()

	
	spy_node.emit_signal("ready", "aa", "bb", "cc")
	
	verify(spy_node).emit_signal("ready", "aa", "bb", "cc")
	await get_tree().process_frame
	assert_that(_test_signal_args).is_equal(["aa", "bb", "cc"])

	
	spy_node.emit_signal("ready", "aa", "xxx")
	
	verify(spy_node).emit_signal("ready", "aa", "xxx")
	await get_tree().process_frame
	assert_that(_test_signal_args).is_equal(["aa", "xxx", null])


class ClassWithSignal:
	signal test_signal_a
	signal test_signal_b

	func foo(arg :int) -> void:
		if arg == 0:
			emit_signal("test_signal_a", "aa")
		else:
			emit_signal("test_signal_b", "bb", true)

	func bar(arg :int) -> bool:
		if arg == 0:
			emit_signal("test_signal_a", "aa")
		else:
			emit_signal("test_signal_b", "bb", true)
		return true



func _test_spy_verify_emit_signal() -> void:
	var spy_instance :Variant = spy(ClassWithSignal.new())
	assert_that(spy_instance).is_not_null()

	spy_instance.foo(0)
	verify(spy_instance, 1).emit_signal("test_signal_a", "aa")
	verify(spy_instance, 0).emit_signal("test_signal_b", "bb", true)
	reset(spy_instance)

	spy_instance.foo(1)
	verify(spy_instance, 0).emit_signal("test_signal_a", "aa")
	verify(spy_instance, 1).emit_signal("test_signal_b", "bb", true)
	reset(spy_instance)

	spy_instance.bar(0)
	verify(spy_instance, 1).emit_signal("test_signal_a", "aa")
	verify(spy_instance, 0).emit_signal("test_signal_b", "bb", true)
	reset(spy_instance)

	spy_instance.bar(1)
	verify(spy_instance, 0).emit_signal("test_signal_a", "aa")
	verify(spy_instance, 1).emit_signal("test_signal_b", "bb", true)


func test_spy_func_with_default_build_in_type() -> void:
	var spy_instance :ClassWithDefaultBuildIntTypes = spy(ClassWithDefaultBuildIntTypes.new())
	assert_object(spy_instance).is_not_null()
	
	spy_instance.foo("abc")
	spy_instance.bar("def")
	verify(spy_instance).foo("abc", Color.RED)
	verify(spy_instance).bar("def", Vector3.FORWARD, AABB())
	verify_no_more_interactions(spy_instance)

	
	spy_instance.foo("abc", Color.BLUE)
	spy_instance.bar("def", Vector3.DOWN, AABB(Vector3.ONE, Vector3.ZERO))
	verify(spy_instance).foo("abc", Color.BLUE)
	verify(spy_instance).bar("def", Vector3.DOWN, AABB(Vector3.ONE, Vector3.ZERO))
	verify_no_more_interactions(spy_instance)


func test_spy_scene_by_resource_path() -> void:
	var spy_scene :Variant = spy("res://addons/gdUnit4/test/mocker/resources/scenes/TestScene.tscn")
	assert_object(spy_scene)\
		.is_not_null()\
		.is_not_instanceof(PackedScene)\
		.is_instanceof(Control)
	assert_str(spy_scene.get_script().resource_name).is_equal("SpyTestScene.gd")
	
	assert_bool(GdUnitMemoryObserver.is_marked_auto_free(spy_scene)).is_true()


func test_spy_on_PackedScene() -> void:
	var resource := load("res://addons/gdUnit4/test/mocker/resources/scenes/TestScene.tscn")
	var original_script :Script = resource.get_script()
	assert_object(resource).is_instanceof(PackedScene)

	var spy_scene :Variant = spy(resource)

	assert_object(spy_scene)\
		.is_not_null()\
		.is_not_instanceof(PackedScene)\
		.is_not_same(resource)
	assert_object(spy_scene.get_script())\
		.is_not_null()\
		.is_instanceof(GDScript)\
		.is_not_same(original_script)
	assert_str(spy_scene.get_script().resource_name).is_equal("SpyTestScene.gd")
	
	assert_bool(GdUnitMemoryObserver.is_marked_auto_free(spy_scene)).is_true()


func test_spy_scene_by_instance() -> void:
	var resource := load("res://addons/gdUnit4/test/mocker/resources/scenes/TestScene.tscn")
	var instance :Control = resource.instantiate()
	var original_script :Script = instance.get_script()
	var spy_scene :Variant = spy(instance)

	assert_object(spy_scene)\
		.is_not_null()\
		.is_same(instance)\
		.is_instanceof(Control)
	assert_object(spy_scene.get_script())\
		.is_not_null()\
		.is_instanceof(GDScript)\
		.is_not_same(original_script)
	assert_str(spy_scene.get_script().resource_name).is_equal("SpyTestScene.gd")
	
	assert_bool(GdUnitMemoryObserver.is_marked_auto_free(spy_scene)).is_true()


func test_spy_scene_by_path_fail_has_no_script_attached() -> void:
	var resource := load("res://addons/gdUnit4/test/mocker/resources/scenes/TestSceneWithoutScript.tscn")
	var instance :Control = auto_free(resource.instantiate())

	
	var spy_scene :Variant = spy(instance)
	assert_object(spy_scene).is_null()


func test_spy_scene_initalize() -> void:
	var spy_scene :Variant = spy("res://addons/gdUnit4/test/mocker/resources/scenes/TestScene.tscn")
	assert_object(spy_scene).is_not_null()

	
	add_child(spy_scene)
	
	verify(spy_scene, 1)._ready()
	verify(spy_scene, 1).only_one_time_call()
	assert_object(spy_scene._box1).is_not_null()
	assert_object(spy_scene._box2).is_not_null()
	assert_object(spy_scene._box3).is_not_null()

	
	assert_bool(spy_scene.is_connected("panel_color_change",Callable(spy_scene,"_on_panel_color_changed")))

	
	assert_str(spy_scene._initial_color.to_html()).is_equal(Color.RED.to_html())


class CustomNode extends Node:

	func _ready() -> void:
		
		
		only_one_time_call()

	func only_one_time_call() -> void:
		pass


func test_spy_ready_called_once() -> void:
	var spy_node :Variant = spy(auto_free(CustomNode.new()))

	
	add_child(spy_node)

	
	verify(spy_node, 1)._ready()
	verify(spy_node, 1).only_one_time_call()


func test_spy_with_enum_in_constructor() -> void:
	
	var unit := ClassWithEnumConstructor.new(ClassWithEnumConstructor.MyEnumValue.TWO, [])
	var s  :Variant = spy(unit)
	s.set_value(ClassWithEnumConstructor.MyEnumValue.ONE)
	
	verify(s, 1).set_value(ClassWithEnumConstructor.MyEnumValue.ONE)

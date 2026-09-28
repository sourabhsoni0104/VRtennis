


class_name GdUnitSceneRunner
extends RefCounted

const NO_ARG = GdUnitConstants.NO_ARG




@warning_ignore("unused_parameter")
func simulate_action_pressed(action: String) -> GdUnitSceneRunner:
	return self




@warning_ignore("unused_parameter")
func simulate_action_press(action: String) -> GdUnitSceneRunner:
	return self




@warning_ignore("unused_parameter")
func simulate_action_release(action: String) -> GdUnitSceneRunner:
	return self











@warning_ignore("unused_parameter")
func simulate_key_pressed(key_code: int, shift_pressed := false, ctrl_pressed := false) -> GdUnitSceneRunner:
	await Engine.get_main_loop().process_frame
	return self






@warning_ignore("unused_parameter")
func simulate_key_press(key_code: int, shift_pressed := false, ctrl_pressed := false) -> GdUnitSceneRunner:
	return self






@warning_ignore("unused_parameter")
func simulate_key_release(key_code: int, shift_pressed := false, ctrl_pressed := false) -> GdUnitSceneRunner:
	return self




@warning_ignore("unused_parameter")
func set_mouse_pos(position: Vector2) -> GdUnitSceneRunner:
	return self




@warning_ignore("unused_parameter")
func set_mouse_position(position: Vector2) -> GdUnitSceneRunner:
	return self



func get_mouse_position() -> Vector2:
	return Vector2.ZERO



func get_global_mouse_position() -> Vector2:
	return Vector2.ZERO




@warning_ignore("unused_parameter")
func simulate_mouse_move(position: Vector2) -> GdUnitSceneRunner:
	return self













@warning_ignore("unused_parameter")
func simulate_mouse_move_relative(relative: Vector2, time: float = 1.0, trans_type: Tween.TransitionType = Tween.TRANS_LINEAR) -> GdUnitSceneRunner:
	await Engine.get_main_loop().process_frame
	return self













@warning_ignore("unused_parameter")
func simulate_mouse_move_absolute(position: Vector2, time: float = 1.0, trans_type: Tween.TransitionType = Tween.TRANS_LINEAR) -> GdUnitSceneRunner:
	await Engine.get_main_loop().process_frame
	return self





@warning_ignore("unused_parameter")
func simulate_mouse_button_pressed(button_index: MouseButton, double_click := false) -> GdUnitSceneRunner:
	return self





@warning_ignore("unused_parameter")
func simulate_mouse_button_press(button_index: MouseButton, double_click := false) -> GdUnitSceneRunner:
	return self




@warning_ignore("unused_parameter")
func simulate_mouse_button_release(button_index: MouseButton) -> GdUnitSceneRunner:
	return self






@warning_ignore("unused_parameter")
func simulate_screen_touch_pressed(index: int, position: Vector2, double_tap := false) -> GdUnitSceneRunner:
	return self






@warning_ignore("unused_parameter")
func simulate_screen_touch_press(index: int, position: Vector2, double_tap := false) -> GdUnitSceneRunner:
	return self





@warning_ignore("unused_parameter")
func simulate_screen_touch_release(index: int, double_tap := false) -> GdUnitSceneRunner:
	return self

















@warning_ignore("unused_parameter")
func simulate_screen_touch_drag_relative(index: int, relative: Vector2, time: float = 1.0, trans_type: Tween.TransitionType = Tween.TRANS_LINEAR) -> GdUnitSceneRunner:
	await Engine.get_main_loop().process_frame
	return self

















@warning_ignore("unused_parameter")
func simulate_screen_touch_drag_absolute(index: int, position: Vector2, time: float = 1.0, trans_type: Tween.TransitionType = Tween.TRANS_LINEAR) -> GdUnitSceneRunner:
	await Engine.get_main_loop().process_frame
	return self

















@warning_ignore("unused_parameter")
func simulate_screen_touch_drag_drop(index: int, position: Vector2, drop_position: Vector2, time: float = 1.0, trans_type: Tween.TransitionType = Tween.TRANS_LINEAR) -> GdUnitSceneRunner:
	await Engine.get_main_loop().process_frame
	return self





@warning_ignore("unused_parameter")
func simulate_screen_touch_drag(index: int, position: Vector2) -> GdUnitSceneRunner:
	return self




@warning_ignore("unused_parameter")
func get_screen_touch_drag_position(index: int) -> Vector2:
	return Vector2.ZERO












@warning_ignore("unused_parameter")
func set_time_factor(time_factor: float = 1.0) -> GdUnitSceneRunner:
	return self





@warning_ignore("unused_parameter")
func simulate_frames(frames: int, delta_milli: int = -1) -> GdUnitSceneRunner:
	await Engine.get_main_loop().process_frame
	return self





@warning_ignore("unused_parameter")
func simulate_until_signal(
	signal_name: String,
	arg0: Variant = NO_ARG,
	arg1: Variant = NO_ARG,
	arg2: Variant = NO_ARG,
	arg3: Variant = NO_ARG,
	arg4: Variant = NO_ARG,
	arg5: Variant = NO_ARG,
	arg6: Variant = NO_ARG,
	arg7: Variant = NO_ARG,
	arg8: Variant = NO_ARG,
	arg9: Variant = NO_ARG) -> GdUnitSceneRunner:
	await Engine.get_main_loop().process_frame
	return self






@warning_ignore("unused_parameter")
func simulate_until_object_signal(
	source: Object,
	signal_name: String,
	arg0: Variant = NO_ARG,
	arg1: Variant = NO_ARG,
	arg2: Variant = NO_ARG,
	arg3: Variant = NO_ARG,
	arg4: Variant = NO_ARG,
	arg5: Variant = NO_ARG,
	arg6: Variant = NO_ARG,
	arg7: Variant = NO_ARG,
	arg8: Variant = NO_ARG,
	arg9: Variant = NO_ARG) -> GdUnitSceneRunner:
	await Engine.get_main_loop().process_frame
	return self














func await_input_processed() -> void:
	if scene() != null and scene().process_mode != Node.PROCESS_MODE_DISABLED:
		Input.flush_buffered_events()
	await Engine.get_main_loop().process_frame
	await Engine.get_main_loop().physics_frame












@warning_ignore("unused_parameter")
func await_func(func_name: String, args := []) -> GdUnitFuncAssert:
	return null















@warning_ignore("unused_parameter")
func await_func_on(source: Object, func_name: String, args := []) -> GdUnitFuncAssert:
	return null






@warning_ignore("unused_parameter")
func await_signal(signal_name: String, args := [], timeout := 2000 ) -> void:
	await Engine.get_main_loop().process_frame
	pass







@warning_ignore("unused_parameter")
func await_signal_on(source: Object, signal_name: String, args := [], timeout := 2000 ) -> void:
	pass




func move_window_to_foreground() -> GdUnitSceneRunner:
	return self





func maximize_view() -> GdUnitSceneRunner:
	return self





@warning_ignore("unused_parameter")
func get_property(name: String) -> Variant:
	return null





@warning_ignore("unused_parameter")
func set_property(name: String, value: Variant) -> bool:
	return false






@warning_ignore("unused_parameter")
func invoke(
	name: String,
	arg0: Variant = NO_ARG,
	arg1: Variant = NO_ARG,
	arg2: Variant = NO_ARG,
	arg3: Variant = NO_ARG,
	arg4: Variant = NO_ARG,
	arg5: Variant = NO_ARG,
	arg6: Variant = NO_ARG,
	arg7: Variant = NO_ARG,
	arg8: Variant = NO_ARG,
	arg9: Variant = NO_ARG) -> Variant:
	return null






@warning_ignore("unused_parameter")
func find_child(name: String, recursive: bool = true, owned: bool = false) -> Node:
	return null



func scene() -> Node:
	return null

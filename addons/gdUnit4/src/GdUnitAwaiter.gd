class_name GdUnitAwaiter
extends RefCounted

const GdUnitAssertImpl = preload("res://addons/gdUnit4/src/asserts/GdUnitAssertImpl.gd")







func await_signal_on(source :Object, signal_name :String, args :Array = [], timeout_millis :int = 2000) -> Variant:
	
	var assert_that := GdUnitAssertImpl.new(signal_name)
	var line_number := GdUnitAssertions.get_line_number()
	if not is_instance_valid(source):
		assert_that.report_error(GdAssertMessages.error_await_signal_on_invalid_instance(source, signal_name, args), line_number)
		return await Engine.get_main_loop().process_frame
	
	if not is_instance_valid(source):
		assert_that.report_error(GdAssertMessages.error_await_signal_on_invalid_instance(source, signal_name, args), line_number)
		return await await_idle_frame()
	var awaiter := GdUnitSignalAwaiter.new(timeout_millis)
	var value :Variant = await awaiter.on_signal(source, signal_name, args)
	if awaiter.is_interrupted():
		var failure := "await_signal_on(%s, %s) timed out after %sms" % [signal_name, args, timeout_millis]
		assert_that.report_error(failure, line_number)
	return value







func await_signal_idle_frames(source :Object, signal_name :String, args :Array = [], timeout_millis :int = 2000) -> Variant:
	var line_number := GdUnitAssertions.get_line_number()
	
	if not is_instance_valid(source):
		GdUnitAssertImpl.new(signal_name)\
			.report_error(GdAssertMessages.error_await_signal_on_invalid_instance(source, signal_name, args), line_number)
		return await await_idle_frame()
	var awaiter := GdUnitSignalAwaiter.new(timeout_millis, true)
	var value :Variant = await awaiter.on_signal(source, signal_name, args)
	if awaiter.is_interrupted():
		var failure := "await_signal_idle_frames(%s, %s) timed out after %sms" % [signal_name, args, timeout_millis]
		GdUnitAssertImpl.new(signal_name).report_error(failure, line_number)
	return value







func await_millis(milliSec :int) -> void:
	var timer :Timer = Timer.new()
	timer.set_name("gdunit_await_millis_timer_%d" % timer.get_instance_id())
	Engine.get_main_loop().root.add_child(timer)
	timer.add_to_group("GdUnitTimers")
	timer.set_one_shot(true)
	timer.start(milliSec / 1000.0)
	await timer.timeout
	timer.queue_free()



func await_idle_frame() -> void:
	await Engine.get_main_loop().process_frame

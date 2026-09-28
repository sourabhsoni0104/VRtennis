


class_name GodotGdErrorMonitorTest
extends GdUnitTestSuite


const __source = 'res://addons/gdUnit4/src/monitor/GodotGdErrorMonitor.gd'


const PUSH_WARNING_MESSAGE := """
USER WARNING: Test GodotGdErrorMonitor 'push_warning' reporting
   at: push_warning (core/variant/variant_utility.cpp:1120)
"""
const PUSH_ERROR_MESSAGE := """
USER ERROR: this is an error
   at: push_error (core/variant/variant_utility.cpp:880)
"""
const SCRIPT_ERROR_MESSAGE := """
USER SCRIPT ERROR: Trying to call a function on a previously freed instance.
   at: GdUnitScriptTypeTest.test_xx (res://addons/gdUnit4/test/GdUnitScriptTypeTest.gd:22)
"""


const PUSH_WARNING_MESSAGE_4x4 := """
WARNING: Test GodotGdErrorMonitor 'push_warning' reporting
   at: push_warning (core/variant/variant_utility.cpp:1120)
"""
const PUSH_ERROR_MESSAGE_4x4 := """
ERROR: this is an error
   at: push_error (core/variant/variant_utility.cpp:880)
"""
const SCRIPT_ERROR_MESSAGE_4x4 := """
SCRIPT ERROR: Trying to call a function on a previously freed instance.
   at: GdUnitScriptTypeTest.test_xx (res://addons/gdUnit4/test/GdUnitScriptTypeTest.gd:22)
"""


var _save_is_report_push_errors :bool
var _save_is_report_script_errors :bool


func before() -> void:
	_save_is_report_push_errors = GdUnitSettings.is_report_push_errors()
	_save_is_report_script_errors = GdUnitSettings.is_report_script_errors()
	
	ProjectSettings.set_setting(GdUnitSettings.REPORT_PUSH_ERRORS, false)
	ProjectSettings.set_setting(GdUnitSettings.REPORT_SCRIPT_ERRORS, false)


func after() -> void:
	ProjectSettings.set_setting(GdUnitSettings.REPORT_PUSH_ERRORS, _save_is_report_push_errors)
	ProjectSettings.set_setting(GdUnitSettings.REPORT_SCRIPT_ERRORS, _save_is_report_script_errors)


func write_log(content :String) -> String:
	var log_file := create_temp_file("/test_logs/", "test.log")
	log_file.store_string(content)
	log_file.flush()
	return log_file.get_path_absolute()


func test_scan_for_push_warnings() -> void:
	var monitor := mock(GodotGdErrorMonitor, CALL_REAL_FUNC) as GodotGdErrorMonitor
	if Engine.get_version_info().hex >= 0x40400:
		monitor._godot_log_file = write_log(PUSH_WARNING_MESSAGE_4x4)
	else:
		monitor._godot_log_file = write_log(PUSH_WARNING_MESSAGE)
	monitor._report_enabled = true

	
	await monitor.scan(false)
	assert_array(monitor.to_reports()).is_empty()

	var entry := ErrorLogEntry.new(ErrorLogEntry.TYPE.PUSH_ERROR, -1,
		"Test GodotGdErrorMonitor 'push_warning' reporting",
		"at: push_warning (core/variant/variant_utility.cpp:1120)")
	var expected_report := GodotGdErrorMonitor._to_report(entry)
	monitor._eof = 0
	
	await monitor.scan(true)
	assert_array(monitor.to_reports()).contains_exactly([expected_report])


func test_scan_for_push_errors() -> void:
	var monitor := mock(GodotGdErrorMonitor, CALL_REAL_FUNC) as GodotGdErrorMonitor
	if Engine.get_version_info().hex >= 0x40400:
		monitor._godot_log_file = write_log(PUSH_ERROR_MESSAGE_4x4)
	else:
		monitor._godot_log_file = write_log(PUSH_ERROR_MESSAGE)
	monitor._report_enabled = true

	
	do_return(false).on(monitor)._is_report_push_errors()
	await monitor.scan()
	assert_array(monitor.to_reports()).is_empty()

	
	do_return(true).on(monitor)._is_report_push_errors()

	var entry := ErrorLogEntry.new(ErrorLogEntry.TYPE.PUSH_ERROR, -1,
		"this is an error",
		"at: push_error (core/variant/variant_utility.cpp:880)")
	var expected_report := GodotGdErrorMonitor._to_report(entry)
	monitor._eof = 0
	await monitor.scan()
	assert_array(monitor.to_reports()).contains_exactly([expected_report])


func test_scan_for_script_errors() -> void:
	var monitor := mock(GodotGdErrorMonitor, CALL_REAL_FUNC) as GodotGdErrorMonitor
	if Engine.get_version_info().hex >= 0x40400:
		monitor._godot_log_file = write_log(SCRIPT_ERROR_MESSAGE_4x4)
	else:
		monitor._godot_log_file = write_log(SCRIPT_ERROR_MESSAGE)
	monitor._report_enabled = true

	
	do_return(false).on(monitor)._is_report_script_errors()
	await monitor.scan()
	assert_array(monitor.to_reports()).is_empty()

	
	do_return(true).on(monitor)._is_report_script_errors()

	var entry := ErrorLogEntry.new(ErrorLogEntry.TYPE.PUSH_ERROR, 22,
		"Trying to call a function on a previously freed instance.",
		"at: GdUnitScriptTypeTest.test_xx (res://addons/gdUnit4/test/GdUnitScriptTypeTest.gd:22)")
	var expected_report := GodotGdErrorMonitor._to_report(entry)
	monitor._eof = 0
	await monitor.scan()
	assert_array(monitor.to_reports()).contains_exactly([expected_report])


func test_custom_log_path() -> void:
	
	var log_path :String = ProjectSettings.get_setting("debug/file_logging/log_path")
	
	var custom_log_path := "user://logs/test-run.log"
	FileAccess.open(custom_log_path, FileAccess.WRITE).store_line("test-log")
	ProjectSettings.set_setting("debug/file_logging/log_path", custom_log_path)
	var monitor := GodotGdErrorMonitor.new()

	assert_that(monitor._godot_log_file).is_equal(custom_log_path)
	
	ProjectSettings.set_setting("debug/file_logging/log_path", log_path)


func test_integration_test() -> void:
	var monitor := GodotGdErrorMonitor.new()
	monitor._report_enabled = true
	
	monitor.start()
	monitor.stop()
	await monitor.scan(true)
	assert_array(monitor.to_reports()).is_empty()

	
	monitor.start()
	push_error("Test GodotGdErrorMonitor 'push_error' reporting")
	push_warning("Test GodotGdErrorMonitor 'push_warning' reporting")
	monitor.stop()
	await monitor.scan(true)
	var reports := monitor.to_reports()
	assert_array(reports).has_size(2)
	if not reports.is_empty():
		assert_str(reports[0].message()).contains("Test GodotGdErrorMonitor 'push_error' reporting")
		assert_str(reports[1].message()).contains("Test GodotGdErrorMonitor 'push_warning' reporting")
	else:
		fail("Expect reporting runtime errors")

	
	monitor.start()
	monitor.stop()
	await monitor.scan(true)
	reports = monitor.to_reports()
	assert_array(reports).is_empty()

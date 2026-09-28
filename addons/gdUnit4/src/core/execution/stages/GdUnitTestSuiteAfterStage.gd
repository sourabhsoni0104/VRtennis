

class_name GdUnitTestSuiteAfterStage
extends IGdUnitExecutionStage


const GdUnitTools := preload("res://addons/gdUnit4/src/core/GdUnitTools.gd")


func _execute(context :GdUnitExecutionContext) -> void:
	var test_suite := context.test_suite

	@warning_ignore("redundant_await")
	await test_suite.after()
	
	GdUnitThreadManager.get_current_context().set_assert(null)
	await context.gc()
	var reports := context.build_reports(false)
	fire_event(GdUnitEvent.new()\
		.suite_after(test_suite.get_script().resource_path,\
			test_suite.get_name(),
			context.get_execution_statistics(),
			reports))

	GdUnitFileAccess.clear_tmp()
	
	GdUnitClassDoubler.check_leaked_instances()
	
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)

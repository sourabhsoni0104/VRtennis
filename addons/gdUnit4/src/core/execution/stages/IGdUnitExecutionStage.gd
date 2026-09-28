


class_name IGdUnitExecutionStage
extends RefCounted

var _debug_mode := false








func execute(context :GdUnitExecutionContext) -> void:
	GdUnitThreadManager.get_current_context().set_execution_context(context)
	@warning_ignore("redundant_await")
	await _execute(context)



func fire_event(event :GdUnitEvent) -> void:
	if _debug_mode:
		GdUnitSignals.instance().gdunit_event_debug.emit(event)
	else:
		GdUnitSignals.instance().gdunit_event.emit(event)




func set_debug_mode(debug_mode :bool) -> void:
	_debug_mode = debug_mode



func _execute(_context :GdUnitExecutionContext) -> void:
	@warning_ignore("assert_always_false")
	assert(false, "The execution stage is not implemented")

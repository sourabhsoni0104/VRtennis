class_name GdUnitTestCaseParameterSetTestStage
extends IGdUnitExecutionStage





func _execute(context: GdUnitExecutionContext) -> void:
	await context.test_case.execute_paramaterized(context._test_case_parameter_set)
	await context.gc()

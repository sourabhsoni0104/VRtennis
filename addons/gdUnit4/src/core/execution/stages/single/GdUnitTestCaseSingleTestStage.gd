
class_name GdUnitTestCaseSingleTestStage
extends IGdUnitExecutionStage





func _execute(context :GdUnitExecutionContext) -> void:
	await context.test_case.execute()
	await context.gc()

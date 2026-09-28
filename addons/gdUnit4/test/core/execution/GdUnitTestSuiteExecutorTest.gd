
class_name GdUnitTestSuiteExecutorTest
extends GdUnitTestSuite
@warning_ignore('unused_parameter')
@warning_ignore('return_value_discarded')


const __source = 'res://addons/gdUnit4/src/core/execution/GdUnitTestSuiteExecutor.gd'
const GdUnitTools := preload("res://addons/gdUnit4/src/core/GdUnitTools.gd")


const SUCCEEDED = true
const FAILED = false
const SKIPPED = true
const FLAKY = true
const NOT_SKIPPED = false
const IS_FAILED = true
const IS_ERROR = true
const IS_WARNING = true

var _collected_events: Array[GdUnitEvent] = []
var _saved_flack_check: bool

func before() -> void:
	GdUnitSignals.instance().gdunit_event_debug.connect(_on_gdunit_event_debug)
	
	_saved_flack_check = GdUnitSettings.get_setting(GdUnitSettings.TEST_FLAKY_CHECK, false)
	ProjectSettings.set_setting(GdUnitSettings.TEST_FLAKY_CHECK, false)


func after() -> void:
	GdUnitSignals.instance().gdunit_event_debug.disconnect(_on_gdunit_event_debug)
	ProjectSettings.set_setting(GdUnitSettings.TEST_FLAKY_CHECK, _saved_flack_check)


func after_test() -> void:
	_collected_events.clear()


func _on_gdunit_event_debug(event :GdUnitEvent) -> void:
	_collected_events.append(event)


func _load(resource_path :String) -> GdUnitTestSuite:
	return GdUnitTestResourceLoader.load_test_suite(resource_path) as GdUnitTestSuite


func flating_message(message :String) -> String:
	return GdUnitTools.richtext_normalize(message)


func execute(test_suite :GdUnitTestSuite) -> Array[GdUnitEvent]:
	await GdUnitThreadManager.run("test_executor", func() -> void:
		var executor := GdUnitTestSuiteExecutor.new(true)
		await executor.execute(test_suite))
	return _collected_events


func assert_event_list(events :Array[GdUnitEvent], suite_name :String, test_case_names :Array[String]) -> void:
	var expected_events := Array()
	expected_events.append(tuple(GdUnitEvent.TESTSUITE_BEFORE, suite_name, "before", test_case_names.size()))
	for test_case in test_case_names:
		expected_events.append(tuple(GdUnitEvent.TESTCASE_BEFORE, suite_name, test_case, 0))
		expected_events.append(tuple(GdUnitEvent.TESTCASE_AFTER, suite_name, test_case, 0))
		expected_events.append(tuple(GdUnitEvent.TESTCASE_STATISTICS, suite_name, test_case, 0))
	expected_events.append(tuple(GdUnitEvent.TESTSUITE_AFTER, suite_name, "after", 0))


	var expected_event_count := 2 + test_case_names.size() * 3
	assert_array(events)\
		.override_failure_message("Expecting be %d events emitted, but counts %d." % [expected_event_count, events.size()])\
		.has_size(expected_event_count)

	assert_array(events)\
		.extractv(extr("type"), extr("suite_name"), extr("test_name"), extr("total_count"))\
		.contains_exactly(expected_events)


func assert_test_statistics(events :Array[GdUnitEvent]) -> GdUnitArrayAssert:
	var _events := events.filter(func(event: GdUnitEvent) -> bool:
		return event.type() in [GdUnitEvent.TESTCASE_STATISTICS]
	)
	return assert_array(_events).extractv(extr("test_name"), extr("type"), extr("error_count"), extr("failed_count"), extr("orphan_nodes"))


func assert_test_counters(events :Array[GdUnitEvent]) -> GdUnitArrayAssert:
	var _events := events.filter(func(event: GdUnitEvent) -> bool:
		return event.type() in [GdUnitEvent.TESTSUITE_BEFORE, GdUnitEvent.TESTSUITE_AFTER, GdUnitEvent.TESTCASE_BEFORE, GdUnitEvent.TESTCASE_AFTER]
	)
	return assert_array(_events).extractv(extr("test_name"), extr("type"), extr("error_count"), extr("failed_count"), extr("orphan_nodes"))


func assert_event_states(events :Array[GdUnitEvent]) -> GdUnitArrayAssert:
	var _events := events.filter(func(event: GdUnitEvent) -> bool:
		return event.type() in [GdUnitEvent.TESTSUITE_BEFORE, GdUnitEvent.TESTSUITE_AFTER, GdUnitEvent.TESTCASE_BEFORE, GdUnitEvent.TESTCASE_AFTER]
	)
	return assert_array(_events).extractv(extr("test_name"), extr("is_success"), extr("is_skipped"), extr("is_warning"), extr("is_failed"), extr("is_error"))


func assert_event_reports(events :Array[GdUnitEvent], expected_reports :Array) -> void:
	var _events := events.filter(func(event: GdUnitEvent) -> bool:
		return event.type() != GdUnitEvent.TESTCASE_STATISTICS
	)
	for event_index in _events.size():
		var current :Array = _events[event_index].reports()
		var expected :Array = expected_reports[event_index] if expected_reports.size() > event_index else []
		if expected.is_empty():
			for m in current.size():
				assert_str(flating_message(current[m].message())).is_empty()

		for m in expected.size():
			if m < current.size():
				assert_str(flating_message(current[m].message())).is_equal(expected[m])
			else:
				assert_str("<N/A>").is_equal(expected[m])


func test_execute_success() -> void:
	var test_suite := _load("res://addons/gdUnit4/test/core/resources/testsuites/TestSuiteAllStagesSuccess.resource")
	
	var events := await execute(test_suite)
	assert_event_list(events,\
		"TestSuiteAllStagesSuccess",\
		["test_case1", "test_case2"])
	
	assert_test_counters(events).contains_exactly([
		tuple("before", GdUnitEvent.TESTSUITE_BEFORE, 0, 0, 0),
		tuple("test_case1", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		tuple("test_case1", GdUnitEvent.TESTCASE_AFTER, 0, 0, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_AFTER, 0, 0, 0),
		tuple("after", GdUnitEvent.TESTSUITE_AFTER, 0, 0, 0),
	])
	assert_test_statistics(events).contains_exactly([
		tuple("test_case1", GdUnitEvent.TESTCASE_STATISTICS, 0, 0, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_STATISTICS, 0, 0, 0),
	])
	assert_event_states(events).contains_exactly([
		tuple("before", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case1", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case1", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case2", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case2", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("after", SUCCEEDED, NOT_SKIPPED, false, false, false),
	])
	
	assert_event_reports(events, [
			[], [], [], [], [], []
		])


func test_execute_failure_on_stage_before() -> void:
	var test_suite := _load("res://addons/gdUnit4/test/core/resources/testsuites/TestSuiteFailOnStageBefore.resource")
	
	var events := await execute(test_suite)
	
	assert_event_list(events,\
		"TestSuiteFailOnStageBefore",\
		["test_case1", "test_case2"])
	
	
	assert_test_counters(events).contains_exactly([
		tuple("before", GdUnitEvent.TESTSUITE_BEFORE, 0, 0, 0),
		tuple("test_case1", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		tuple("test_case1", GdUnitEvent.TESTCASE_AFTER, 0, 0, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_AFTER, 0, 0, 0),
		
		tuple("after", GdUnitEvent.TESTSUITE_AFTER, 0, 1, 0),
	])
	assert_test_statistics(events).contains_exactly([
		tuple("test_case1", GdUnitEvent.TESTCASE_STATISTICS, 0, 0, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_STATISTICS, 0, 0, 0),
	])
	assert_event_states(events).contains_exactly([
		tuple("before", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case1", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case1", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case2", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case2", SUCCEEDED, NOT_SKIPPED, false, false, false),
		
		tuple("after", FAILED, NOT_SKIPPED, false, true, false),
	])
	
	assert_event_reports(events, [
			[],
			[],
			[],
			[],
			[],
			["failed on before()"]
		])


func test_execute_failure_on_stage_after() -> void:
	var test_suite := _load("res://addons/gdUnit4/test/core/resources/testsuites/TestSuiteFailOnStageAfter.resource")
	
	var events := await execute(test_suite)
	
	assert_event_list(events,\
		"TestSuiteFailOnStageAfter",\
		["test_case1", "test_case2"])
	
	
	assert_test_counters(events).contains_exactly([
		tuple("before", GdUnitEvent.TESTSUITE_BEFORE, 0, 0, 0),
		tuple("test_case1", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		tuple("test_case1", GdUnitEvent.TESTCASE_AFTER, 0, 0, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_AFTER, 0, 0, 0),
		
		tuple("after", GdUnitEvent.TESTSUITE_AFTER, 0, 1, 0),
	])
	assert_test_statistics(events).contains_exactly([
		tuple("test_case1", GdUnitEvent.TESTCASE_STATISTICS, 0, 0, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_STATISTICS, 0, 0, 0),
	])
	assert_event_states(events).contains_exactly([
		tuple("before", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case1", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case1", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case2", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case2", SUCCEEDED, NOT_SKIPPED, false, false, false),
		
		tuple("after", FAILED, NOT_SKIPPED, false, true, false),
	])
	
	assert_event_reports(events, [
			[],
			[],
			[],
			[],
			[],
			["failed on after()"]
		])


func test_execute_failure_on_stage_before_test() -> void:
	var test_suite := _load("res://addons/gdUnit4/test/core/resources/testsuites/TestSuiteFailOnStageBeforeTest.resource")
	
	var events := await execute(test_suite)
	
	assert_event_list(events,\
		"TestSuiteFailOnStageBeforeTest",\
		["test_case1", "test_case2"])
	
	
	assert_test_counters(events).contains_exactly([
		tuple("before", GdUnitEvent.TESTSUITE_BEFORE, 0, 0, 0),
		tuple("test_case1", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		
		tuple("test_case1", GdUnitEvent.TESTCASE_AFTER, 0, 1, 0),
		
		tuple("test_case2", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_AFTER, 0, 1, 0),
		tuple("after", GdUnitEvent.TESTSUITE_AFTER, 0, 0, 0),
	])
	assert_test_statistics(events).contains_exactly([
		tuple("test_case1", GdUnitEvent.TESTCASE_STATISTICS, 0, 1, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_STATISTICS, 0, 1, 0)
	])
	assert_event_states(events).contains_exactly([
		tuple("before", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case1", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case1", FAILED, NOT_SKIPPED, false, true, false),
		tuple("test_case2", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case2", FAILED, NOT_SKIPPED, false, true, false),
		
		tuple("after", FAILED, NOT_SKIPPED, false, true, false),
	])
	
	assert_event_reports(events, [
			[],
			[],
			
			["failed on before_test()"],
			[],
			
			["failed on before_test()"],
			[]
		])


func test_execute_failure_on_stage_after_test() -> void:
	var test_suite := _load("res://addons/gdUnit4/test/core/resources/testsuites/TestSuiteFailOnStageAfterTest.resource")
	
	var events := await execute(test_suite)
	
	assert_event_list(events,\
		"TestSuiteFailOnStageAfterTest",\
		["test_case1", "test_case2"])
	
	
	assert_test_counters(events).contains_exactly([
		tuple("before", GdUnitEvent.TESTSUITE_BEFORE, 0, 0, 0),
		tuple("test_case1", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		
		tuple("test_case1", GdUnitEvent.TESTCASE_AFTER, 0, 1, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		
		tuple("test_case2", GdUnitEvent.TESTCASE_AFTER, 0, 1, 0),
		tuple("after", GdUnitEvent.TESTSUITE_AFTER, 0, 0, 0),
	])
	assert_test_statistics(events).contains_exactly([
		tuple("test_case1", GdUnitEvent.TESTCASE_STATISTICS, 0, 1, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_STATISTICS, 0, 1, 0)
	])
	assert_event_states(events).contains_exactly([
		tuple("before", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case1", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case1", FAILED, NOT_SKIPPED, false, true, false),
		tuple("test_case2", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case2", FAILED, NOT_SKIPPED, false, true, false),
		
		tuple("after", FAILED, NOT_SKIPPED, false, true, false),
	])
	
	assert_event_reports(events, [
			[],
			[],
			
			["failed on after_test()"],
			[],
			
			["failed on after_test()"],
			[]
		])


func test_execute_failure_on_stage_test_case1() -> void:
	var test_suite := _load("res://addons/gdUnit4/test/core/resources/testsuites/TestSuiteFailOnStageTestCase1.resource")
	
	var events := await execute(test_suite)
	
	assert_event_list(events,\
		"TestSuiteFailOnStageTestCase1",\
		["test_case1", "test_case2"])
	
	assert_test_counters(events).contains_exactly([
		tuple("before", GdUnitEvent.TESTSUITE_BEFORE, 0, 0, 0),
		tuple("test_case1", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		
		tuple("test_case1", GdUnitEvent.TESTCASE_AFTER, 0, 1, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_AFTER, 0, 0, 0),
		tuple("after", GdUnitEvent.TESTSUITE_AFTER, 0, 0, 0),
	])
	assert_test_statistics(events).contains_exactly([
		tuple("test_case1", GdUnitEvent.TESTCASE_STATISTICS, 0, 1, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_STATISTICS, 0, 0, 0),
	])
	assert_event_states(events).contains_exactly([
		tuple("before", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case1", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case1", FAILED, NOT_SKIPPED, false, true, false),
		tuple("test_case2", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case2", SUCCEEDED, NOT_SKIPPED, false, false, false),
		
		tuple("after", FAILED, NOT_SKIPPED, false, true, false),
	])
	
	assert_event_reports(events, [
			[],
			[],
			
			["failed on test_case1()"],
			[],
			[],
			[]
		])


func test_execute_failure_on_multiple_stages() -> void:
	
	var test_suite := _load("res://addons/gdUnit4/test/core/resources/testsuites/TestSuiteFailOnMultipeStages.resource")
	
	var events := await execute(test_suite)
	
	assert_event_list(events,\
		"TestSuiteFailOnMultipeStages",\
		["test_case1", "test_case2"])
	
	assert_test_counters(events).contains_exactly([
		tuple("before", GdUnitEvent.TESTSUITE_BEFORE, 0, 0, 0),
		tuple("test_case1", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		
		tuple("test_case1", GdUnitEvent.TESTCASE_AFTER, 0, 3, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		
		tuple("test_case2", GdUnitEvent.TESTCASE_AFTER, 0, 1, 0),
		
		tuple("after", GdUnitEvent.TESTSUITE_AFTER, 0, 1, 0),
	])
	assert_test_statistics(events).contains_exactly([
		tuple("test_case1", GdUnitEvent.TESTCASE_STATISTICS, 0, 3, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_STATISTICS, 0, 1, 0),
	])
	assert_event_states(events).contains_exactly([
		tuple("before", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case1", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case1", FAILED, NOT_SKIPPED, false, true, false),
		tuple("test_case2", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case2", FAILED, NOT_SKIPPED, false, true, false),
		
		tuple("after", FAILED, NOT_SKIPPED, false, true, false),
	])
	
	assert_event_reports(events, [
			[],
			[],
			
			["failed on before_test()", "failed 1 on test_case1()", "failed 2 on test_case1()"],
			[],
			
			["failed on before_test()"],
			
			["failed on after()"]
		])



func test_execute_failure_and_orphans() -> void:
	
	var test_suite := _load("res://addons/gdUnit4/test/core/resources/testsuites/TestSuiteFailAndOrpahnsDetected.resource")
	
	var events := await execute(test_suite)
	
	assert_event_list(events,\
		"TestSuiteFailAndOrpahnsDetected",\
		["test_case1", "test_case2"])
	
	assert_test_counters(events).contains_exactly([
		tuple("before", GdUnitEvent.TESTSUITE_BEFORE, 0, 0, 0),
		tuple("test_case1", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		
		
		tuple("test_case1", GdUnitEvent.TESTCASE_AFTER, 0, 0, 5),
		tuple("test_case2", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		
		
		tuple("test_case2", GdUnitEvent.TESTCASE_AFTER, 0, 1, 6),
		
		tuple("after", GdUnitEvent.TESTSUITE_AFTER, 0, 0, 1),
	])
	assert_test_statistics(events).contains_exactly([
		tuple("test_case1", GdUnitEvent.TESTCASE_STATISTICS, 0, 0, 5),
		tuple("test_case2", GdUnitEvent.TESTCASE_STATISTICS, 0, 1, 6),
	])
	
	assert_event_states(events).contains_exactly([
		tuple("before", SUCCEEDED, NOT_SKIPPED, !IS_WARNING, !IS_FAILED, !IS_ERROR),
		tuple("test_case1", SUCCEEDED, NOT_SKIPPED, !IS_WARNING, !IS_FAILED, !IS_ERROR),
		
		tuple("test_case1", FAILED, NOT_SKIPPED, IS_WARNING, !IS_FAILED, !IS_ERROR),
		tuple("test_case2", SUCCEEDED, NOT_SKIPPED, !IS_WARNING, !IS_FAILED, !IS_ERROR),
		
		tuple("test_case2", FAILED, NOT_SKIPPED, IS_WARNING, IS_FAILED, !IS_ERROR),
		
		tuple("after", FAILED, NOT_SKIPPED, IS_WARNING, IS_FAILED, !IS_ERROR),
	])
	
	assert_event_reports(events, [
			[],
			[],
			
			["WARNING:\n Detected <2> orphan nodes during test setup! Check before_test() and after_test()!",
			"WARNING:\n Detected <3> orphan nodes during test execution!"],
			[],
			
			["WARNING:\n Detected <2> orphan nodes during test setup! Check before_test() and after_test()!",
			"WARNING:\n Detected <4> orphan nodes during test execution!",
			"faild on test_case2()"],
			
			["WARNING:\n Detected <1> orphan nodes during test suite setup stage! Check before() and after()!"]
		])


func test_execute_failure_and_orphans_report_orphan_disabled() -> void:
	
	var test_suite := _load("res://addons/gdUnit4/test/core/resources/testsuites/TestSuiteFailAndOrpahnsDetected.resource")
	

	ProjectSettings.set_setting(GdUnitSettings.REPORT_ORPHANS, false)
	var events := await execute(test_suite)
	ProjectSettings.set_setting(GdUnitSettings.REPORT_ORPHANS, true)

	
	assert_event_list(events,\
		"TestSuiteFailAndOrpahnsDetected",\
		["test_case1", "test_case2"])
	
	assert_test_counters(events).contains_exactly([
		tuple("before", GdUnitEvent.TESTSUITE_BEFORE, 0, 0, 0),
		tuple("test_case1", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		tuple("test_case1", GdUnitEvent.TESTCASE_AFTER, 0, 0, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		
		tuple("test_case2", GdUnitEvent.TESTCASE_AFTER, 0, 1, 0),
		tuple("after", GdUnitEvent.TESTSUITE_AFTER, 0, 0, 0),
	])
	assert_test_statistics(events).contains_exactly([
		tuple("test_case1", GdUnitEvent.TESTCASE_STATISTICS, 0, 0, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_STATISTICS, 0, 1, 0),
	])
	
	assert_event_states(events).contains_exactly([
		tuple("before", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case1", SUCCEEDED, NOT_SKIPPED, false, false, false),
		
		tuple("test_case1", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case2", SUCCEEDED, NOT_SKIPPED, false, false, false),
		
		tuple("test_case2", FAILED, NOT_SKIPPED, false, true, false),
		
		tuple("after", FAILED, NOT_SKIPPED, false, true, false),
	])
	
	assert_event_reports(events, [
			[],
			[],
			[],
			[],
			
			["faild on test_case2()"],
			[]
		])


func test_execute_error_on_test_timeout() -> void:
	
	var test_suite := _load("res://addons/gdUnit4/test/core/resources/testsuites/TestSuiteErrorOnTestTimeout.resource")
	
	var events := await execute(test_suite)
	
	assert_event_list(events,\
		"TestSuiteErrorOnTestTimeout",\
		["test_case1", "test_case2"])
	
	assert_test_counters(events).contains_exactly([
		tuple("before", GdUnitEvent.TESTSUITE_BEFORE, 0, 0, 0),
		
		tuple("test_case1", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		tuple("test_case1", GdUnitEvent.TESTCASE_AFTER, 1, 0, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_AFTER, 0, 0, 0),
		tuple("after", GdUnitEvent.TESTSUITE_AFTER, 0, 0, 0),
	])
	assert_test_statistics(events).contains_exactly([
		tuple("test_case1", GdUnitEvent.TESTCASE_STATISTICS, 1, 0, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_STATISTICS, 0, 0, 0),
	])
	assert_event_states(events).contains_exactly([
		tuple("before", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case1", SUCCEEDED, NOT_SKIPPED, false, false, false),
		
		tuple("test_case1", FAILED, NOT_SKIPPED, false, false, true),
		tuple("test_case2", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case2", SUCCEEDED, NOT_SKIPPED, false, false, false),
		
		tuple("after", FAILED, NOT_SKIPPED, false, false, true),
	])
	
	assert_event_reports(events, [
			[],
			[],
			
			["Timeout !\n 'Test timed out after 2s 0ms'"],
			[],
			[],
			[]
		])



func test_execute_fuzzed_metrics() -> void:
	var test_suite := _load("res://addons/gdUnit4/test/core/resources/testsuites/TestSuiteFuzzedMetricsTest.resource")

	var events := await execute(test_suite)
	assert_event_states(events).contains([
		tuple("before", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("after", SUCCEEDED, NOT_SKIPPED, false, false, false),
	])
	assert_event_reports(events, [
			[],
			[],
			[],
			[],
			[],
			[]
		])



func test_execute_parameterized_metrics() -> void:
	var test_suite := _load("res://addons/gdUnit4/test/core/resources/testsuites/TestSuiteParameterizedMetricsTest.resource")

	var events := await execute(test_suite)
	assert_event_states(events).contains([
		tuple("before", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("after", SUCCEEDED, NOT_SKIPPED, false, false, false),
	])
	assert_event_reports(events, [
			[],
			[],
			[],
			[],
			[],
			[]
		])


func test_execute_failure_fuzzer_iteration() -> void:
	
	var test_suite := _load("res://addons/gdUnit4/test/core/resources/testsuites/GdUnitFuzzerTest.resource")

	
	var events := await execute(test_suite)

	
	assert_event_list(events, "GdUnitFuzzerTest", [
		"test_multi_yielding_with_fuzzer",
		"test_multi_yielding_with_fuzzer_fail_after_3_iterations"])
	
	assert_test_counters(events).contains_exactly([
		tuple("before", GdUnitEvent.TESTSUITE_BEFORE, 0, 0, 0),
		tuple("test_multi_yielding_with_fuzzer", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		tuple("test_multi_yielding_with_fuzzer", GdUnitEvent.TESTCASE_AFTER, 0, 0, 0),
		tuple("test_multi_yielding_with_fuzzer_fail_after_3_iterations", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		
		tuple("test_multi_yielding_with_fuzzer_fail_after_3_iterations", GdUnitEvent.TESTCASE_AFTER, 0, 1, 0),
		tuple("after", GdUnitEvent.TESTSUITE_AFTER, 0, 0, 0),
	])
	assert_test_statistics(events).contains_exactly([
		tuple("test_multi_yielding_with_fuzzer", GdUnitEvent.TESTCASE_STATISTICS, 0, 0, 0),
		tuple("test_multi_yielding_with_fuzzer_fail_after_3_iterations", GdUnitEvent.TESTCASE_STATISTICS, 0, 1, 0),
	])
	
	assert_event_states(events).contains_exactly([
		tuple("before", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_multi_yielding_with_fuzzer", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_multi_yielding_with_fuzzer", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_multi_yielding_with_fuzzer_fail_after_3_iterations", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_multi_yielding_with_fuzzer_fail_after_3_iterations", FAILED, NOT_SKIPPED, false, true, false),
		tuple("after", FAILED, NOT_SKIPPED, false, true, false),
	])
	
	assert_event_reports(events, [
			[],
			[],
			[],
			[],
			
			["Found an error after '3' test iterations\n Expecting: 'false' but is 'true'"],
			[]
		])


func test_execute_add_child_on_before_GD_106() -> void:
	var test_suite := _load("res://addons/gdUnit4/test/core/resources/testsuites/TestSuiteFailAddChildStageBefore.resource")
	
	var events := await execute(test_suite)
	
	assert_event_list(events,\
		"TestSuiteFailAddChildStageBefore",\
		["test_case1", "test_case2"])
	
	assert_test_counters(events).contains_exactly([
		tuple("before", GdUnitEvent.TESTSUITE_BEFORE, 0, 0, 0),
		tuple("test_case1", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		tuple("test_case1", GdUnitEvent.TESTCASE_AFTER, 0, 0, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_BEFORE, 0, 0, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_AFTER, 0, 0, 0),
		tuple("after", GdUnitEvent.TESTSUITE_AFTER, 0, 0, 0),
	])
	assert_test_statistics(events).contains_exactly([
		tuple("test_case1", GdUnitEvent.TESTCASE_STATISTICS, 0, 0, 0),
		tuple("test_case2", GdUnitEvent.TESTCASE_STATISTICS, 0, 0, 0),
	])
	assert_event_states(events).contains_exactly([
		tuple("before", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case1", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case1", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case2", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case2", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("after", SUCCEEDED, NOT_SKIPPED, false, false, false),
	])
	
	assert_event_reports(events, [
			[], [], [], [], [], []
		])


func test_execute_parameterizied_tests() -> void:
	
	var test_suite := _load("res://addons/gdUnit4/test/core/resources/testsuites/TestSuiteParameterizedTests.resource")
	
	
	var original_mode :Variant = ProjectSettings.get_setting(GdUnitSettings.REPORT_ASSERT_STRICT_NUMBER_TYPE_COMPARE)
	ProjectSettings.set_setting(GdUnitSettings.REPORT_ASSERT_STRICT_NUMBER_TYPE_COMPARE, true)
	var events := await execute(test_suite)
	var suite_name := "TestSuiteParameterizedTests"
	
	assert_array(events).extractv(
		extr("type"), extr("suite_name"), TestCaseNameExtractor.new(), extr("is_error"), extr("is_failed"), extr("orphan_nodes"))\
		.contains([
			tuple(GdUnitEvent.TESTCASE_AFTER, suite_name, "test_dictionary_div_number_types:0", false, true, 0),
			tuple(GdUnitEvent.TESTCASE_AFTER, suite_name, "test_dictionary_div_number_types:1", false, false, 0),
			tuple(GdUnitEvent.TESTCASE_AFTER, suite_name, "test_dictionary_div_number_types:2", false, true, 0),
			tuple(GdUnitEvent.TESTCASE_AFTER, suite_name, "test_dictionary_div_number_types:3", false, false, 0)
		])

	
	ProjectSettings.set_setting(GdUnitSettings.REPORT_ASSERT_STRICT_NUMBER_TYPE_COMPARE, false)
	
	test_suite = _load("res://addons/gdUnit4/test/core/resources/testsuites/TestSuiteParameterizedTests.resource")
	events = await execute(test_suite)
	ProjectSettings.set_setting(GdUnitSettings.REPORT_ASSERT_STRICT_NUMBER_TYPE_COMPARE, original_mode)

	
	assert_array(events).extractv(
		extr("type"), extr("suite_name"), TestCaseNameExtractor.new(), extr("is_error"), extr("is_failed"), extr("orphan_nodes"))\
		.contains([
			tuple(GdUnitEvent.TESTCASE_AFTER, suite_name, "test_dictionary_div_number_types:0", false, false, 0),
			tuple(GdUnitEvent.TESTCASE_AFTER, suite_name, "test_dictionary_div_number_types:1", false, false, 0),
			tuple(GdUnitEvent.TESTCASE_AFTER, suite_name, "test_dictionary_div_number_types:2", false, false, 0),
			tuple(GdUnitEvent.TESTCASE_AFTER, suite_name, "test_dictionary_div_number_types:3", false, false, 0)
		])


func test_execute_test_suite_is_skipped() -> void:
	var test_suite := _load("res://addons/gdUnit4/test/core/resources/testsuites/TestSuiteSkipped.resource")
	
	var events := await execute(test_suite)
	
	assert_event_states(events).contains_exactly([
		tuple("before", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("after", FAILED, SKIPPED, false, false, false),
	])
	assert_event_reports(events, [
			[],
			
			["""
				Entire test-suite is skipped!
				  Tests skipped: '2'
				  Reason: '"do not run this"'
				""".dedent().trim_prefix("\n")]
		])


func test_execute_test_case_is_skipped() -> void:
	var test_suite := _load("res://addons/gdUnit4/test/core/resources/testsuites/TestCaseSkipped.resource")
	
	var events := await execute(test_suite)
	
	assert_event_states(events).contains_exactly([
		tuple("before", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case1", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case1", FAILED, SKIPPED, false, false, false),
		tuple("test_case2", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("test_case2", SUCCEEDED, NOT_SKIPPED, false, false, false),
		tuple("after", SUCCEEDED, NOT_SKIPPED, false, false, false),
	])

	assert_event_reports(events, [
			[],
			[],
			["""
				This test is skipped!
				  Reason: '"do not run this"'
				""".dedent().trim_prefix("\n")],
			[],
			[],
			[]
		])


func test_execute_test_case_is_flaky_and_failed() -> void:
	var test_suite := _load("res://addons/gdUnit4/test/core/resources/testsuites/TestCaseFlaky.resource")
	test_suite._run_with_reries = 5
	
	var events := await execute(test_suite)

	assert_array(events).extractv(extr("test_name"), extr("is_flaky"))\
		.contains([
		tuple("before", false),
		tuple("test_success", false),
		tuple("test_flaky_success", true),
		tuple("test_flaky_fail", true),
		tuple("test_paramaterized_flaky", true),
		tuple("test_fuzzed_flaky_success", true),
		tuple("test_fuzzed_flaky_fail", true),
		tuple("after", true),
	])

	
	assert_array(events)\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains([
		tuple(GdUnitEvent.TESTSUITE_BEFORE, "before", true, false, false),
		
		tuple(GdUnitEvent.TESTSUITE_AFTER, "after", false, true, true)
	])

	assert_array(filter_by_test_case(events, "test_flaky_success"))\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains_exactly([
		
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_flaky_success", false, false, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_flaky_success", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_flaky_success", true, true, false),
	])

	assert_array(filter_by_test_case(events, "test_flaky_fail"))\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains_exactly([
		
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_flaky_fail", false, false, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_flaky_fail", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_flaky_fail", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_flaky_fail", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_flaky_fail", false, true, true),
	])

	assert_array(filter_by_test_case(events, "test_success"))\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains_exactly([
		
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_success", true, false, false),
	])

	
	assert_array(filter_by_test_case(events, "test_paramaterized_flaky:0 [0, 1]"))\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains_exactly([
		
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:0 [0, 1]", true, false, false),
	])
	assert_array(filter_by_test_case(events, "test_paramaterized_flaky:1 [1, 1]"))\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains_exactly([
		
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:1 [1, 1]", true, false, false),
	])
	assert_array(filter_by_test_case(events, "test_paramaterized_flaky:2 [2, 6]"))\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains_exactly([
		
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:2 [2, 6]", false, false, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:2 [2, 6]", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:2 [2, 6]", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:2 [2, 6]", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:2 [2, 6]", false, true, true),
	])
	assert_array(filter_by_test_case(events, "test_paramaterized_flaky:3 [3, 1]"))\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains_exactly([
		
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:3 [3, 1]", true, false, false),
	])
	assert_array(filter_by_test_case(events, "test_paramaterized_flaky:4 [4, 3]"))\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains_exactly([
		
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:4 [4, 3]", false, false, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:4 [4, 3]", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:4 [4, 3]", true, true, false),
	])

	
	assert_array(filter_by_test_case(events, "test_paramaterized_flaky"))\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains_exactly([
		
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky", false, true, true)
	])

	assert_array(filter_by_test_case(events, "test_fuzzed_flaky_success"))\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains_exactly([
		
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_fuzzed_flaky_success", false, false, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_fuzzed_flaky_success", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_fuzzed_flaky_success", true, true, false)
	])

	assert_array(filter_by_test_case(events, "test_fuzzed_flaky_fail"))\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains_exactly([
		
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_fuzzed_flaky_fail", false, false, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_fuzzed_flaky_fail", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_fuzzed_flaky_fail", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_fuzzed_flaky_fail", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_fuzzed_flaky_fail", false, true, true),
	])


func test_execute_test_case_is_flaky_and_success() -> void:
	var test_suite := _load("res://addons/gdUnit4/test/core/resources/testsuites/TestCaseFlaky.resource")
	test_suite._run_with_reries = 6
	
	var events := await execute(test_suite)

	
	assert_array(events)\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains([
		tuple(GdUnitEvent.TESTSUITE_BEFORE, "before", SUCCEEDED, !FLAKY, !IS_FAILED),
		
		tuple(GdUnitEvent.TESTSUITE_AFTER, "after", SUCCEEDED, FLAKY, !IS_FAILED)
	])

	assert_array(filter_by_test_case(events, "test_flaky_success"))\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains_exactly([
		
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_flaky_success", false, false, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_flaky_success", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_flaky_success", true, true, false),
	])

	assert_array(filter_by_test_case(events, "test_flaky_fail"))\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains_exactly([
		
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_flaky_fail", false, false, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_flaky_fail", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_flaky_fail", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_flaky_fail", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_flaky_fail", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_flaky_fail", true, true, false),
	])

	assert_array(filter_by_test_case(events, "test_success"))\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains_exactly([
		
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_success", true, false, false),
	])

	
	assert_array(filter_by_test_case(events, "test_paramaterized_flaky:0 [0, 1]"))\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains_exactly([
		
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:0 [0, 1]", true, false, false),
	])
	assert_array(filter_by_test_case(events, "test_paramaterized_flaky:1 [1, 1]"))\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains_exactly([
		
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:1 [1, 1]", true, false, false),
	])
	assert_array(filter_by_test_case(events, "test_paramaterized_flaky:2 [2, 6]"))\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains_exactly([
		
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:2 [2, 6]", false, false, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:2 [2, 6]", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:2 [2, 6]", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:2 [2, 6]", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:2 [2, 6]", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:2 [2, 6]", true, true, false),
	])
	assert_array(filter_by_test_case(events, "test_paramaterized_flaky:3 [3, 1]"))\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains_exactly([
		
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:3 [3, 1]", true, false, false),
	])
	assert_array(filter_by_test_case(events, "test_paramaterized_flaky:4 [4, 3]"))\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains_exactly([
		
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:4 [4, 3]", false, false, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:4 [4, 3]", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky:4 [4, 3]", true, true, false),
	])
	
	assert_array(filter_by_test_case(events, "test_paramaterized_flaky"))\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains_exactly([
		
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_paramaterized_flaky", true, true, false)
	])

	
	assert_array(filter_by_test_case(events, "test_fuzzed_flaky_success"))\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains_exactly([
		
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_fuzzed_flaky_success", false, false, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_fuzzed_flaky_success", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_fuzzed_flaky_success", true, true, false)
	])

	assert_array(filter_by_test_case(events, "test_fuzzed_flaky_fail"))\
		.extractv(extr("type"), extr("test_name"), extr("is_success"), extr("is_flaky"), extr("is_failed"))\
		.contains_exactly([
		
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_fuzzed_flaky_fail", false, false, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_fuzzed_flaky_fail", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_fuzzed_flaky_fail", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_fuzzed_flaky_fail", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_fuzzed_flaky_fail", false, true, true),
		tuple(GdUnitEvent.TESTCASE_AFTER, "test_fuzzed_flaky_fail", true, true, false),
	])


func filter_by_test_case(events:  Array[GdUnitEvent], test_case_name: String) -> Array[GdUnitEvent]:
	return events.filter(func (event: GdUnitEvent) -> bool:
		return event.test_name() == test_case_name and event.type() == GdUnitEvent.TESTCASE_AFTER
	)


class TestCaseNameExtractor extends GdUnitValueExtractor:
	var r := RegEx.create_from_string("^.*:\\d")

	func extract_value(value :Variant) -> String:
		var m := r.search(value.test_name())
		return m.get_string(0) if m != null else value.test_name()

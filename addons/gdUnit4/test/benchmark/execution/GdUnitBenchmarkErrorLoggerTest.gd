class_name GdUnitBenchmarkErrorLoggerTest
extends GdUnitTestSuite

const SUITE := "res://addons/gdUnit4/test/benchmark/execution/GdUnitBenchmarkErrorLoggerTest.gd"

var _logger: GdUnitBenchmarkErrorLogger


func before() -> void:
	ProjectSettings.set_setting(GdUnitSettings.REPORT_PUSH_ERRORS, false)
	ProjectSettings.set_setting(GdUnitSettings.REPORT_SCRIPT_ERRORS, false)


func before_test() -> void:
	_logger = GdUnitBenchmarkErrorLogger.new()
	OS.add_logger(_logger)


func after_test() -> void:
	OS.remove_logger(_logger)


func test_no_errors() -> void:
	printerr("printed error")
	push_warning("a warning")
	prints("a message")

	assert_bool(_logger.has_errors()).is_false()
	assert_array(_logger.errors()).is_empty()


func test_push_error() -> void:
	push_error("first")
	push_error("second")

	assert_bool(_logger.has_errors()).is_true()
	assert_array(_logger.errors()).contains_exactly([
		"test_push_error() at %s:33: first" % SUITE,
		"test_push_error() at %s:34: second" % SUITE,
	])


func test_script_error() -> void:
	_call_on_null()

	assert_array(_logger.errors()).contains_exactly([
		"_call_on_null() at %s:76: Cannot call method 'queue_free' on a null value." % SUITE,
	])


func test_equal_errors_once() -> void:
	for i in 3:
		push_error("equal")

	assert_array(_logger.errors()).has_size(1)


func test_errors_of_a_thread() -> void:
	var thread := Thread.new()
	thread.start(func() -> void: push_error("in thread"))
	thread.wait_to_finish()

	assert_array(_logger.errors()).has_size(1)
	assert_str(_logger.errors()[0]).ends_with(": in thread")


func test_error_without_script() -> void:
	_logger._log_error("load", "core/io/resource.cpp", 12, "Condition is true.", "", false, Logger.ERROR_TYPE_ERROR, [])
	_logger._log_error("load", "core/io/resource.cpp", 13, "Condition is true.", "File not found.", false, Logger.ERROR_TYPE_ERROR, [])

	assert_array(_logger.errors()).contains_exactly(["Condition is true.", "File not found."])


func _call_on_null() -> void:
	var node: Node = null
	node.queue_free()

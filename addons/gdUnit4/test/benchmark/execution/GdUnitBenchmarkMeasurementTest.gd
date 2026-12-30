class_name GdUnitBenchmarkMeasurementTest
extends GdUnitTestSuite

const MeasuredBenchmark := preload("res://addons/gdUnit4/test/benchmark/resources/execution/MeasuredBenchmark.gd")

var _suite: MeasuredBenchmark
var _logger: GdUnitBenchmarkErrorLogger


func before() -> void:
	ProjectSettings.set_setting(GdUnitSettings.REPORT_PUSH_ERRORS, false)


func before_test() -> void:
	_suite = auto_free(MeasuredBenchmark.new())
	add_child(_suite)
	_logger = GdUnitBenchmarkErrorLogger.new()
	OS.add_logger(_logger)


func after_test() -> void:
	OS.remove_logger(_logger)


func test_warmup_rounds_are_dropped() -> void:
	var result := await _measure("bench_growing")

	assert_array(result.samples()).contains_exactly([3000.0, 4000.0, 5000.0])
	assert_int(result.n).is_equal(1)
	assert_int(_suite.calls).is_equal(5)


func test_stops_at_the_first_round_with_an_error() -> void:
	var result := await _measure("bench_error_in_second_round")

	assert_array(result.samples()).is_empty()
	assert_int(_suite.calls).is_equal(2)


func _measure(function_name: String) -> GdUnitBenchmarkResult:
	var descriptor := GdScriptParser.new().get_function_descriptors(MeasuredBenchmark, [function_name])[0]
	var config := GdUnitBenchmarkConfig.of(MeasuredBenchmark, descriptor)
	var result := GdUnitBenchmarkResult.new()
	await GdUnitBenchmarkMeasurement.new(GdUnitBenchmarkFakeClock.new(), _logger).run(_suite, config, {}, result)
	return result

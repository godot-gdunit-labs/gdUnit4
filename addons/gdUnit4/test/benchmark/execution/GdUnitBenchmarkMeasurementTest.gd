class_name GdUnitBenchmarkMeasurementTest
extends GdUnitTestSuite

const MeasuredBenchmark := preload("res://addons/gdUnit4/test/benchmark/resources/execution/MeasuredBenchmark.gd")
const ASYNC_SUITE := "res://addons/gdUnit4/test/benchmark/resources/execution/AsyncBenchmark.gd"
const AsyncBenchmark := preload("res://addons/gdUnit4/test/benchmark/resources/execution/AsyncBenchmark.gd")
const SignatureBenchmark := preload("res://addons/gdUnit4/test/benchmark/resources/SignatureBenchmark.gd")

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


#region calibration
@warning_ignore("unused_parameter")
func test_calibration(duration_usec: int, n: int, calls: int, test_parameters := [
	[1, 50_000, 111_111 + 5 * 50_000],
	[400, 125, 1111 + 5 * 125],
	[500, 100, 111 + 5 * 100],
	[49_999, 2, 11 + 5 * 2],
	[50_000, 1, 2 + 5],
	[900_000, 1, 2 + 5],
]) -> void:
	_suite.duration_usec = duration_usec

	var result := await _measure("bench_call")

	assert_int(result.n).is_equal(n)
	assert_int(_suite.calls).is_equal(calls)
	assert_array(result.samples()).contains_exactly([duration_usec * 1000.0, duration_usec * 1000.0, duration_usec * 1000.0])


func test_calibration_repeats_a_slow_first_call() -> void:
	_suite.duration_usec = 500

	var result := await _measure("bench_slow_first_call")

	assert_int(result.n).is_equal(100)
	assert_int(_suite.calls).is_equal(1 + 111 + 2 * 100)
	assert_array(result.samples()).contains_exactly([500_000.0])


func test_warmup_rounds_are_dropped() -> void:
	var result := await _measure("bench_growing")

	assert_array(result.samples()).contains_exactly([50_005_000.0, 50_006_000.0, 50_007_000.0])
#endregion


#region overhead
func test_overhead_per_round() -> void:
	_suite.duration_usec = 500

	var result := await _measure("bench_call", GdUnitBenchmarkFakeClock.new(2))

	assert_int(result.n).is_equal(100)
	assert_float(result.overhead_ns).is_equal(20.0)
	assert_array(result.samples()).contains_exactly([500_000.0, 500_000.0, 500_000.0])


func test_overhead_per_call_with_input() -> void:
	_suite.duration_usec = 500

	var result := await _measure("bench_input", GdUnitBenchmarkFakeClock.new(2))

	assert_int(result.n).is_equal(100)
	assert_float(result.overhead_ns).is_equal(2000.0)
	assert_array(result.samples()).contains_exactly([500_000.0])


func test_faster_than_overhead_is_zero() -> void:
	_suite.duration_usec = -100

	var result := await _measure("bench_input", GdUnitBenchmarkFakeClock.new(1000))

	assert_float(result.overhead_ns).is_equal(1_000_000.0)
	assert_array(result.samples()).contains_exactly([0.0])


func test_overhead_copy_is_freed() -> void:
	var orphan_nodes := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)

	await _measure("bench_growing")

	assert_float(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)).is_equal(orphan_nodes)


@warning_ignore("unused_parameter")
func test_overhead_copy_of_signature(function_name: String, test_parameters := [
	["bench_without_arguments"],
	["bench_configuration"],
	["bench_typed_defaults"],
	["bench_untyped"],
	["bench_shadowing"],
	["bench_inner_class"],
	["bench_typed_dictionary"],
	["bench_multi_line"],
]) -> void:
	for warning: String in ["unused_parameter", "untyped_declaration", "shadowed_variable"]:
		ProjectSettings.set_setting("debug/gdscript/warnings/" + warning, 2)
	ProjectSettings.settings_changed.emit()
	var suite: GdUnitBenchmarkSuite = auto_free(SignatureBenchmark.new())
	add_child(suite)

	var result := await _measure(function_name, GdUnitBenchmarkFakeClock.new(50_000), suite)

	assert_array(_logger.errors()).is_empty()
	assert_float(result.overhead_ns).is_equal(50_000_000.0)
	assert_array(result.samples()).is_not_empty()
#endregion


#region input
func test_input_is_passed_and_freed() -> void:
	_suite.duration_usec = 10_000

	var result := await _measure("bench_input")

	assert_array(result.samples()).contains_exactly([10_000_000.0])
	# the overhead rounds call the input function too, but not the benchmark
	assert_array(_suite.received_ids).has_size(1 + 10 + 5)
	assert_array(_suite.input_ids).has_size(1 + 10 + 3 * 5 + 5).contains(_suite.received_ids)
	for instance_id in _suite.input_ids:
		assert_bool(is_instance_id_valid(instance_id)).is_false()
	assert_int(_suite.get_child_count()).is_equal(0)


func test_release() -> void:
	var parent: Node = auto_free(Node.new())
	var node := Node.new()
	parent.add_child(node)
	var object := Object.new()
	var ref_counted := RefCounted.new()

	for value: Variant in [node, object, ref_counted, null, 5, [1]]:
		GdUnitBenchmarkMeasurement.release(value)

	assert_bool(is_instance_valid(node)).is_false()
	assert_int(parent.get_child_count()).is_equal(0)
	assert_bool(is_instance_valid(object)).is_false()
	assert_object(ref_counted).is_not_null()


func test_release_freed_object() -> void:
	var node := Node.new()
	node.free()

	GdUnitBenchmarkMeasurement.release(node)

	assert_bool(_logger.has_errors()).is_false()
#endregion


#region async
@warning_ignore("unused_parameter")
func test_async(function_name: String, n: int, samples: Array, test_parameters := [
	["bench_one_await", 1, [60_000_000.0, 60_000_000.0]],
	["bench_several_awaits", 1, [50_000_000.0, 50_000_000.0]],
	# 5 ms per call on average
	["bench_awaits_every_second_call", 10, [5_000_000.0]],
	["bench_coroutine_without_await", 1, [50_000_000.0]],
	["bench_await_in_lambda", 1, [50_000_000.0]],
]) -> void:
	var result := await _measure(function_name, GdUnitBenchmarkFakeClock.new(), _async_suite())

	assert_array(_logger.errors()).is_empty()
	assert_int(result.n).is_equal(n)
	assert_array(result.samples()).contains_exactly(samples)


func test_async_input_is_freed_after_the_awaited_call() -> void:
	AsyncBenchmark.calls.clear()

	await _measure("bench_input", GdUnitBenchmarkFakeClock.new(), _async_suite())

	assert_array(AsyncBenchmark.calls).contains_exactly(["valid", "valid", "valid"])


func test_error_after_await_stops() -> void:
	var result := await _measure("bench_error_after_await", GdUnitBenchmarkFakeClock.new(), _async_suite())

	assert_array(_logger.errors()).has_size(1)
	assert_array(result.samples()).is_empty()


func test_not_recognized_await_fails() -> void:
	AsyncBenchmark.calls.clear()

	var result := await _measure("bench_not_recognized", GdUnitBenchmarkFakeClock.new(), _async_suite())

	assert_array(_logger.errors()).contains_exactly([
		"bench_not_recognized() at %s:43: An 'await' was not recognized, write its line without a comment." % ASYNC_SUITE,
	])
	assert_array(AsyncBenchmark.calls).contains_exactly(["end"])
	assert_array(result.samples()).is_empty()
#endregion


#region default expressions
func test_default_expressions_never_run() -> void:
	var config := _config(MeasuredBenchmark, "bench_parameters")
	var reads := MeasuredBenchmark.parameter_reads

	await GdUnitBenchmarkMeasurement.new(GdUnitBenchmarkFakeClock.new(), _logger).run(_suite, config, { "size": [1] }, GdUnitBenchmarkResult.new())

	assert_int(_suite.calls).is_equal(5)
	assert_int(MeasuredBenchmark.parameter_reads).is_equal(reads)
#endregion


#region errors
@warning_ignore("unused_parameter")
func test_stops_after_the_round_with_an_error(function_name: String, calls: int, test_parameters := [
	["bench_error_in_probe_call", 1],
	["bench_error_in_calibration", 1 + 10],
	["bench_error_in_second_round", 1 + 2],
]) -> void:
	var result := await _measure(function_name)

	assert_bool(_logger.has_errors()).is_true()
	assert_int(_suite.calls).is_equal(calls)
	assert_array(result.samples()).is_empty()
	assert_int(result.n).is_equal(0)
#endregion


#region real clock
@warning_ignore("unused_parameter")
func test_real_clock(function_name: String, test_parameters := [["bench_fast"], ["bench_fast_input"]]) -> void:
	var result := await _measure(function_name, GdUnitBenchmarkClock.new())

	assert_int(result.n).is_greater(1000)
	assert_float(result.overhead_ns).is_greater(0.0)
	assert_array(result.samples()).has_size(2)
	assert_float(result.statistics().mean).is_between(1.0, 50_000.0)
#endregion


func _measure(
	function_name: String,
	clock: GdUnitBenchmarkClock = GdUnitBenchmarkFakeClock.new(),
	suite: GdUnitBenchmarkSuite = _suite) -> GdUnitBenchmarkResult:

	var result := GdUnitBenchmarkResult.new()
	var suite_script: GDScript = suite.get_script()
	var config := _config(suite_script, function_name)
	await GdUnitBenchmarkMeasurement.new(clock, _logger).run(suite, config, {}, result)
	return result


func _async_suite() -> GdUnitBenchmarkSuite:
	var suite: GdUnitBenchmarkSuite = auto_free(AsyncBenchmark.new())
	add_child(suite)
	return suite


func _config(script: GDScript, function_name: String) -> GdUnitBenchmarkConfig:
	return GdUnitBenchmarkConfig.of(script, GdScriptParser.new().get_function_descriptors(script, [function_name])[0])

class_name GdUnitBenchmarkExecutorTest
extends GdUnitTestSuite

const State := GdUnitBenchmarkResult.State
const RESOURCES := "res://addons/gdUnit4/test/benchmark/resources/"
const LifecycleBenchmark := preload("res://addons/gdUnit4/test/benchmark/resources/execution/LifecycleBenchmark.gd")
const ErrorBenchmark := preload("res://addons/gdUnit4/test/benchmark/resources/execution/ErrorBenchmark.gd")
const AutoFreeBenchmark := preload("res://addons/gdUnit4/test/benchmark/resources/execution/AutoFreeBenchmark.gd")
const AsyncBenchmark := preload("res://addons/gdUnit4/test/benchmark/resources/execution/AsyncBenchmark.gd")
const SkippedSuiteBenchmark := preload("res://addons/gdUnit4/test/benchmark/resources/execution/SkippedSuiteBenchmark.gd")
const LIFECYCLE_SUITE := RESOURCES + "execution/LifecycleBenchmark.gd"
const ERROR_SUITE := RESOURCES + "execution/ErrorBenchmark.gd"

var _events: Array[GdUnitBenchmarkEvent] = []


func before() -> void:
	ProjectSettings.set_setting(GdUnitSettings.REPORT_PUSH_ERRORS, false)
	ProjectSettings.set_setting(GdUnitSettings.REPORT_SCRIPT_ERRORS, false)


func before_test() -> void:
	_events.clear()
	LifecycleBenchmark.calls.clear()
	LifecycleBenchmark.instance_ids.clear()
	ErrorBenchmark.calls.clear()
	ErrorBenchmark.error_in = ""
	AutoFreeBenchmark.instance_ids.clear()
	GdUnitBenchmarkSignals.instance().benchmark_event.connect(_collect_event)


func after_test() -> void:
	GdUnitBenchmarkSignals.instance().benchmark_event.disconnect(_collect_event)


#region lifecycle
func test_lifecycle_order() -> void:
	await _execute(LifecycleBenchmark)

	assert_array(LifecycleBenchmark.calls).contains_exactly([
		"enter size=1", "setup", "setup done", "run", "run", "run", "run", "run", "cleanup", "cleanup done",
		"enter size=2", "setup", "setup done", "run", "run", "run", "run", "run", "cleanup", "cleanup done",
	])


func test_new_instance_per_combination() -> void:
	await _execute(LifecycleBenchmark)

	assert_array(LifecycleBenchmark.instance_ids).has_size(2)
	assert_int(LifecycleBenchmark.instance_ids[0]).is_not_equal(LifecycleBenchmark.instance_ids[1])
	for instance_id in LifecycleBenchmark.instance_ids:
		assert_bool(is_instance_id_valid(instance_id)).is_false()


func test_auto_free_after_cleanup() -> void:
	await _execute(AutoFreeBenchmark)

	assert_bool(AutoFreeBenchmark.valid_in_cleanup).is_true()
	assert_array(AutoFreeBenchmark.instance_ids).has_size(3)
	for instance_id in AutoFreeBenchmark.instance_ids:
		assert_bool(is_instance_id_valid(instance_id)).is_false()


@warning_ignore("unused_parameter")
func test_awaited_calls_end_before_cleanup(benchmark: String, state: State, is_async: bool, calls: Array, test_parameters := [
	["bench_one_await", State.MEASURED, true, ["begin", "end", "begin", "end", "begin", "end", "begin", "end", "cleanup"]],
	["bench_not_recognized", State.FAILED, false, ["end", "cleanup"]],
]) -> void:
	var result := (await _execute(AsyncBenchmark, benchmark))[0]

	assert_int(result.state).is_equal(state)
	assert_bool(result.is_async).is_equal(is_async)
	assert_array(AsyncBenchmark.calls).contains_exactly(calls)


func test_events() -> void:
	var benchmark_cases := GdUnitBenchmarkScanner.discover(LifecycleBenchmark)

	var results := await GdUnitBenchmarkExecutor.new(GdUnitBenchmarkFakeClock.new()).execute(LIFECYCLE_SUITE, benchmark_cases)

	assert_array(_events).extractv(extr("type"), extr("resource_path"), extr("guid")).contains_exactly([
		tuple(GdUnitBenchmarkEvent.Type.SUITE_BEFORE, LIFECYCLE_SUITE, ""),
		tuple(GdUnitBenchmarkEvent.Type.BENCHMARK_BEFORE, LIFECYCLE_SUITE, str(benchmark_cases[0].guid)),
		tuple(GdUnitBenchmarkEvent.Type.BENCHMARK_AFTER, LIFECYCLE_SUITE, str(benchmark_cases[0].guid)),
		tuple(GdUnitBenchmarkEvent.Type.BENCHMARK_BEFORE, LIFECYCLE_SUITE, str(benchmark_cases[1].guid)),
		tuple(GdUnitBenchmarkEvent.Type.BENCHMARK_AFTER, LIFECYCLE_SUITE, str(benchmark_cases[1].guid)),
		tuple(GdUnitBenchmarkEvent.Type.SUITE_AFTER, LIFECYCLE_SUITE, ""),
	])
	assert_object(_events[2].result).is_same(results[0])
	assert_object(_events[4].result).is_same(results[1])
	# five calls of 50 ms per size: two for the calibration, warmup and two rounds
	assert_int(_events[2].elapsed_time).is_equal(250)
	assert_int(_events[4].elapsed_time).is_equal(500)
#endregion


#region results
func test_measured_result() -> void:
	var result := (await _execute(LifecycleBenchmark))[1]

	assert_int(result.state).is_equal(State.MEASURED)
	assert_str(result.resource_path).is_equal(LIFECYCLE_SUITE)
	assert_str(result.benchmark).is_equal("bench_run")
	assert_str(result.display_name).is_equal("bench_run [size=2]")
	assert_dict(result.parameters).is_equal({ "size": 2 })
	assert_bool(result.baseline).is_true()
	assert_int(result.rounds).is_equal(2)
	assert_int(result.warmup).is_equal(1)
	assert_array(result.samples()).contains_exactly([100_000_000.0, 100_000_000.0])
	assert_str(result.error).is_empty()


func test_skipped_function() -> void:
	var result := (await _execute(ErrorBenchmark, "bench_skipped"))[0]

	assert_int(result.state).is_equal(State.SKIPPED)
	assert_array(result.hints).contains_exactly(["Not on this platform"])
	assert_array(ErrorBenchmark.calls).is_empty()


func test_skipped_suite() -> void:
	var benchmark_cases := GdUnitBenchmarkScanner.discover(SkippedSuiteBenchmark)
	var instances := SkippedSuiteBenchmark.instances

	var results := await GdUnitBenchmarkExecutor.new().execute(RESOURCES + "execution/SkippedSuiteBenchmark.gd", benchmark_cases)

	assert_int(results[0].state).is_equal(State.SKIPPED)
	assert_array(results[0].hints).contains_exactly(["No threads on the web"])
	assert_array(results[0].samples()).is_empty()
	# one instance evaluates the skip expression
	assert_int(SkippedSuiteBenchmark.instances - instances).is_equal(1)
#endregion


#region changed since discovery
func test_reordered_parameters_run_the_named_combination() -> void:
	var benchmark_cases := GdUnitBenchmarkScanner.discover(LifecycleBenchmark)
	benchmark_cases[0].attribute_index = 1

	var results := await GdUnitBenchmarkExecutor.new(GdUnitBenchmarkFakeClock.new()).execute(LIFECYCLE_SUITE, [benchmark_cases[0]])

	assert_str(results[0].display_name).is_equal("bench_run [size=1]")
	assert_dict(results[0].parameters).is_equal({ "size": 1 })


func test_removed_combination_fails() -> void:
	var benchmark_cases := GdUnitBenchmarkScanner.discover(LifecycleBenchmark)
	benchmark_cases[1].display_name = "bench_run [size=3]"

	var results := await GdUnitBenchmarkExecutor.new(GdUnitBenchmarkFakeClock.new()).execute(LIFECYCLE_SUITE, benchmark_cases)

	assert_int(results[0].state).is_equal(State.MEASURED)
	_assert_failed(results[1], ["Benchmark 'bench_run [size=3]' not found, its parameter values changed since the discovery."])


func test_removed_benchmark_fails() -> void:

	var results := await GdUnitBenchmarkExecutor.new().execute(LIFECYCLE_SUITE, [GdUnitTestCase.from(LIFECYCLE_SUITE, LIFECYCLE_SUITE, 1, "bench_removed")])

	_assert_failed(results[0], ["Benchmark 'bench_removed()' not found, it changed since the discovery."])
#endregion


#region configuration errors
func test_invalid_configuration_fails() -> void:
	var results := await _execute(_load("InvalidConfigBenchmark.gd"), "bench_int")

	_assert_failed(results[0], ["bench_int() at %sInvalidConfigBenchmark.gd:53: Return type '-> void' required." % RESOURCES])


func test_second_baseline_fails_when_run_alone() -> void:
	var results := await _execute(_load("InvalidConfigBenchmark.gd"), "bench_baseline_b")

	_assert_failed(results[0], [
		"bench_baseline_b() at %sInvalidConfigBenchmark.gd:20: Second baseline, 'bench_baseline_a()' is already the baseline." % RESOURCES,
	])


func test_invalid_parameters_fail_all_combinations() -> void:
	var results := await _execute(_load("ParameterBenchmark.gd"), "bench_wrong_value")

	assert_array(results).extractv(extr("state")).contains_exactly([State.FAILED, State.FAILED, State.FAILED])
	assert_dict(results[1].parameters).is_equal({ "size": "ten" })
	assert_str(results[0].error).contains("Invalid value 'ten' at index 1 of parameter 'size', int expected.")


func test_virtual_methods_fail_all_benchmarks() -> void:
	var results := await _execute(_load("VirtualInheritedBenchmark.gd"))

	assert_array(results).extractv(extr("benchmark"), extr("state")).contains_exactly_in_any_order([
		tuple("bench_sort", State.FAILED), tuple("bench_find", State.FAILED),
	])
	assert_str(results[0].error).contains("Overrides the Godot virtual method '_ready()'")
#endregion


#region errors
@warning_ignore("unused_parameter")
func test_push_error_fails(error_in: String, calls: Array, test_parameters := [
	["member", ["member", "cleanup"]],
	["setup", ["member", "setup", "setup after await", "cleanup"]],
	["setup after await", ["member", "setup", "setup after await", "cleanup"]],
	["body", ["member", "setup", "setup after await", "body", "cleanup"]],
	["cleanup", ["member", "setup", "setup after await", "body", "body", "body", "body", "cleanup"]],
]) -> void:
	ErrorBenchmark.error_in = error_in

	var results := await _execute(ErrorBenchmark, "bench_run")

	_assert_failed(results[0], ["_run() at %s:43: error in %s" % [ERROR_SUITE, error_in]])


func test_script_error_fails() -> void:
	var results := await _execute(ErrorBenchmark, "bench_script_error")

	_assert_failed(results[0], ["bench_script_error() at %s:23: Cannot call method 'queue_free' on a null value." % ERROR_SUITE])
	assert_array(ErrorBenchmark.calls).contains_exactly(["member", "setup", "setup after await", "script error", "cleanup"])


func test_printerr_and_push_warning_pass() -> void:
	var results := await _execute(ErrorBenchmark, "bench_no_error")

	assert_int(results[0].state).is_equal(State.MEASURED)


func test_next_benchmark_runs_after_an_error() -> void:
	ErrorBenchmark.error_in = "body"

	var results := await _execute(ErrorBenchmark)

	assert_array(results).extractv(extr("benchmark"), extr("state")).contains_exactly([
		tuple("bench_run", State.FAILED), tuple("bench_script_error", State.FAILED), tuple("bench_no_error", State.MEASURED),
		tuple("bench_skipped", State.SKIPPED),
	])
#endregion


func _assert_failed(result: GdUnitBenchmarkResult, errors: Array[String]) -> void:
	assert_int(result.state).is_equal(State.FAILED)
	assert_str(result.error).is_equal("\n".join(errors))
	assert_array(result.samples()).is_empty()
	assert_int(result.n).is_equal(0)


#region suite can't be loaded
func test_missing_suite() -> void:
	await _assert_not_loaded("res://test/benchmarks/MissingBenchmark.gd")


func test_suite_with_script_errors() -> void:
	var path := create_temp_dir("benchmark_executor").path_join("BrokenBenchmark.gd")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("extends GdUnitBenchmarkSuite\n\n\nfunc bench_run( -> void:\n\tpass\n")
	file.close()

	await _assert_not_loaded(path)


func _assert_not_loaded(path: String) -> void:
	var benchmark_cases: Array[GdUnitTestCase] = [GdUnitTestCase.from(path, path, 4, "bench_run"), GdUnitTestCase.from(path, path, 8, "bench_other")]

	var results := await GdUnitBenchmarkExecutor.new(GdUnitBenchmarkFakeClock.new()).execute(path, benchmark_cases)

	assert_array(results).has_size(2)
	for result in results:
		assert_int(result.state).is_equal(State.FAILED)
		assert_str(result.resource_path).is_equal(path)
		assert_str(result.error).is_equal("The suite '%s' can't be loaded, it is missing or has script errors." % path)
	assert_array(_events).has_size(6)
#endregion


func _execute(script: GDScript, benchmark := "") -> Array[GdUnitBenchmarkResult]:
	var benchmark_cases := GdUnitBenchmarkScanner.discover(script).filter(
		func(benchmark_case: GdUnitTestCase) -> bool: return benchmark.is_empty() or benchmark_case.test_name == benchmark)
	LifecycleBenchmark.calls.clear()
	ErrorBenchmark.calls.clear()
	AsyncBenchmark.calls.clear()
	return await GdUnitBenchmarkExecutor.new(GdUnitBenchmarkFakeClock.new()).execute(script.resource_path, benchmark_cases)


func _load(file_name: String) -> GDScript:
	return load(RESOURCES + file_name)


func _collect_event(event: GdUnitBenchmarkEvent) -> void:
	_events.append(event)

class_name GdUnitBenchmarkCIRunnerTest
extends GdUnitTestSuite

const Type := GdUnitBenchmarkEvent.Type
const RESOURCES := "res://addons/gdUnit4/test/benchmark/resources/"
const ErrorBenchmark := preload("res://addons/gdUnit4/test/benchmark/resources/execution/ErrorBenchmark.gd")
const ERROR_SUITE := RESOURCES + "execution/ErrorBenchmark.gd"
const MIXED_SUITE := RESOURCES + "mixed/MixedBenchmark.gd"
const SKIPPED_SUITE := RESOURCES + "execution/SkippedSuiteBenchmark.gd"
const SUCCESS := 0
const ERROR := 100

var _report_dir := ""
var _events: Array[GdUnitBenchmarkEvent] = []


func before() -> void:
	ProjectSettings.set_setting(GdUnitSettings.REPORT_PUSH_ERRORS, false)
	ProjectSettings.set_setting(GdUnitSettings.REPORT_SCRIPT_ERRORS, false)


func before_test() -> void:
	_report_dir = create_temp_dir("benchmark_runner")
	_events.clear()
	ErrorBenchmark.error_in = ""
	GdUnitBenchmarkSignals.instance().benchmark_event.connect(_collect_event)


func after_test() -> void:
	GdUnitBenchmarkSignals.instance().benchmark_event.disconnect(_collect_event)
	clean_temp_dir()


#region exit codes
func test_measured() -> void:
	assert_int(await _run(["-a", MIXED_SUITE])).is_equal(SUCCESS)

	assert_array(_reported()).contains_exactly(["MixedBenchmark.bench_a measured"])


func test_skipped() -> void:
	assert_int(await _run(["-a", SKIPPED_SUITE])).is_equal(SUCCESS)

	assert_array(_reported()).contains_exactly(["SkippedSuiteBenchmark.bench_run skipped"])


func test_failed_continues_with_next_benchmarks() -> void:
	assert_int(await _run(["-a", ERROR_SUITE, "-a", MIXED_SUITE])).is_equal(ERROR)

	assert_array(_reported()).contains_exactly([
		"ErrorBenchmark.bench_run measured",
		"ErrorBenchmark.bench_script_error failed",
		"ErrorBenchmark.bench_no_error measured",
		"ErrorBenchmark.bench_skipped skipped",
		"MixedBenchmark.bench_a measured",
	])


func test_script_errors_on_load() -> void:
	var path := _report_dir.path_join("BrokenBenchmark.gd")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("extends GdUnitBenchmarkSuite\n\n\nfunc bench_broken( -> void:\n\tpass\n")
	file.close()

	assert_int(await _run(["-a", path, "-a", MIXED_SUITE])).is_equal(ERROR)

	assert_array(_events).is_empty()
	assert_array(_reports()).is_empty()


@warning_ignore("unused_parameter")
func test_no_run(args: Array, exit_code: int, test_parameters := [
	[["-unknown"], ERROR],
	[["-a"], ERROR],
	[["-a", MIXED_SUITE, "-rc"], ERROR],
	[["-help"], SUCCESS],
	[["-a", MIXED_SUITE, "-help"], SUCCESS],
	[[], SUCCESS],
]) -> void:
	assert_int(await _run(args)).is_equal(exit_code)

	assert_array(_reported()).is_empty()


func test_no_benchmarks() -> void:
	assert_int(await _run(["-a", RESOURCES + "mixed/MixedTestSuite.gd"])).is_equal(SUCCESS)

	assert_array(_reports()).is_empty()
#endregion


#region selection
func test_folder_runs_benchmarks_only() -> void:
	assert_int(await _run(["-a", RESOURCES + "mixed"])).is_equal(SUCCESS)

	assert_array(_reported()).contains_exactly(["MixedBenchmark.bench_a measured"])


func test_suite_added_twice_runs_once() -> void:
	assert_int(await _run(["-a", RESOURCES + "mixed", "-a", MIXED_SUITE])).is_equal(SUCCESS)

	assert_array(_reported()).contains_exactly(["MixedBenchmark.bench_a measured"])


@warning_ignore("unused_parameter")
func test_ignore(pattern: String, benchmarks: Array, test_parameters := [
	["MixedBenchmark", ["bench_run", "bench_script_error", "bench_no_error", "bench_skipped"]],
	["ErrorBenchmark", ["bench_a"]],
	[ERROR_SUITE, ["bench_a"]],
	[RESOURCES + "execution", ["bench_a"]],
	["ErrorBenchmark:bench_run", ["bench_script_error", "bench_no_error", "bench_skipped", "bench_a"]],
	[ERROR_SUITE + ":bench_script_error", ["bench_run", "bench_no_error", "bench_skipped", "bench_a"]],
	["ErrorBenchmark:bench", ["bench_run", "bench_script_error", "bench_no_error", "bench_skipped", "bench_a"]],
	["Unknown", ["bench_run", "bench_script_error", "bench_no_error", "bench_skipped", "bench_a"]],
]) -> void:
	await _run(["-a", ERROR_SUITE, "-a", MIXED_SUITE, "-i", pattern])

	assert_array(_results().map(func(result: GdUnitBenchmarkResult) -> String: return result.benchmark)).contains_exactly(benchmarks)


func test_ignore_inherited_benchmarks_by_suite_path() -> void:
	var suite := RESOURCES + "discovery/ExtendsAbstractBenchmark.gd"

	await _run(["-a", suite, "-i", suite])

	assert_array(_reported()).is_empty()


# gdUnit4-action always adds this option
func test_continue_is_accepted() -> void:
	assert_int(await _run(["--continue", "-a", MIXED_SUITE])).is_equal(SUCCESS)

	assert_array(_reported()).contains_exactly(["MixedBenchmark.bench_a measured"])
#endregion


#region report
func test_report_files() -> void:
	await _run(["-a", MIXED_SUITE, "-a", SKIPPED_SUITE])

	assert_array(_reports()).contains_exactly(["benchmark_1"])
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_report_dir.path_join("benchmark_1/results.json")))
	var results: Array = content["results"]
	assert_array(results.map(func(result: Dictionary) -> String: return result["benchmark"])).contains_exactly(["bench_a", "bench_run"])


func test_report_count() -> void:
	for i in 3:
		await _run(["-a", MIXED_SUITE, "-rc", "2"])

	assert_array(_reports()).contains_exactly_in_any_order(["benchmark_2", "benchmark_3"])


func test_invalid_report_count_uses_default() -> void:
	for i in 2:
		assert_int(await _run(["-a", MIXED_SUITE, "-rc", "0"])).is_equal(SUCCESS)

	assert_array(_reports()).contains_exactly_in_any_order(["benchmark_1", "benchmark_2"])


func test_session_events() -> void:
	await _run(["-a", MIXED_SUITE])

	assert_array(_events.map(func(event: GdUnitBenchmarkEvent) -> Type: return event.type)).contains_exactly([
		Type.SESSION_START, Type.SUITE_BEFORE, Type.BENCHMARK_BEFORE, Type.BENCHMARK_AFTER, Type.SUITE_AFTER, Type.SESSION_CLOSE,
	])
	assert_bool(_events[0].environment.headless).is_equal(DisplayServer.get_name() == "headless")
#endregion


func _run(args: PackedStringArray) -> int:
	var runner: GdUnitBenchmarkCIRunner = auto_free(GdUnitBenchmarkCIRunner.new(GdUnitBenchmarkFakeClock.new(50_000)))
	var cmd_args := PackedStringArray(["-s", "res://addons/gdUnit4/bin/GdUnitCmdTool.gd"])
	if not args.is_empty():
		cmd_args += PackedStringArray([GdUnitBenchmarkCIRunner.OPTION, "-rd", _report_dir]) + args
	return await runner.run(cmd_args)


func _collect_event(event: GdUnitBenchmarkEvent) -> void:
	_events.append(event)


func _results() -> Array[GdUnitBenchmarkResult]:
	var results: Array[GdUnitBenchmarkResult] = []
	for event in _events:
		if event.type == Type.BENCHMARK_AFTER:
			results.append(event.result)
	return results


func _reported() -> Array:
	return _results().map(func(result: GdUnitBenchmarkResult) -> String:
		return "%s.%s %s" % [result.resource_path.get_file().get_basename(), result.benchmark, GdUnitBenchmarkResult.STATE_NAMES[result.state]])


func _reports() -> PackedStringArray:
	return DirAccess.get_directories_at(_report_dir)

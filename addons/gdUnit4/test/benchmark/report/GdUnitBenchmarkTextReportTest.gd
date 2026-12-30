class_name GdUnitBenchmarkTextReportTest
extends GdUnitTestSuite

const Helper := preload("res://addons/gdUnit4/test/benchmark/result/GdUnitBenchmarkTestHelper.gd")


#region report
func test_to_text() -> void:
	var find: GdUnitBenchmarkResult = Helper.result("bench_find", { "size": 10 }, [118.0, 120.0, 122.0], true)
	find.overhead_ns = 86.0
	var sort: GdUnitBenchmarkResult = Helper.result("bench_sort", { "size": 10 }, [388.0, 389.0, 390.0, 389.0, 552.0])

	assert_str(_report([find, sort]).to_text()).is_equal("\n".join([
		"GdUnit4 v7.0.0, Windows 11 (10.0.26200)",
		"AMD Ryzen 9 7950X, 32 logical cores",
		"Godot v4.7.2.stable (editor, debug), headless",
		"",
		"res://test/benchmarks/ArrayBenchmark.gd",
		"| Benchmark | size | Mean         | Error       | StdDev      | Ratio  | RatioSD | N      |",
		"| --------- | ---- | -----------: | ----------: | ----------: | -----: | ------: | -----: |",
		"| find      | 10   |     0.120 µs |   0.0365 µs |   0.0020 µs |   1.00 |    0.00 |   1000 |",
		"| sort      | 10   |     0.389 µs |   0.0053 µs |   0.0008 µs |   3.24 |    0.05 |   1000 |",
		"",
		"Hints",
		"  Outliers",
		"    ArrayBenchmark.sort: size=10 -> 1 outlier was removed (0.552 µs)",
		"  Close to the call overhead",
		"    ArrayBenchmark.find: size=10 -> mean below 2 × call overhead (0.086 µs)",
		"",
		"Legend",
		"  size    : Value of the 'size' parameter",
		"  Mean    : Arithmetic mean of all measurements",
		"  Error   : Half of 99.9% confidence interval",
		"  StdDev  : Standard deviation of all measurements",
		"  Ratio   : Mean divided by the baseline mean ([Current]/[Baseline])",
		"  RatioSD : Standard deviation of Ratio, propagated from both StdDev values",
		"  N       : Calibrated calls per round",
		"  1 µs    : 1 Microsecond (0.000001 sec)",
		"",
	]))


func test_to_text_without_hints() -> void:
	var text := _report([Helper.result("bench_find", {}, [120.0])]).to_text()

	assert_str(text).not_contains("Hints").contains("|   1000 |\n\nLegend\n  Mean   : Arithmetic")


func test_to_text_without_results() -> void:
	assert_str(GdUnitBenchmarkTextReport.new(_environment(), []).to_text()).is_equal("\n".join([
		"GdUnit4 v7.0.0, Windows 11 (10.0.26200)",
		"AMD Ryzen 9 7950X, 32 logical cores",
		"Godot v4.7.2.stable (editor, debug), headless",
		"",
	]))
#endregion


#region header
func test_header_with_debugger() -> void:
	var environment := _environment()
	environment.debugger_active = true

	assert_str(_godot_line(environment)).is_equal("Godot v4.7.2.stable (editor, debug), debugger, headless")


func test_header_of_a_release_template() -> void:
	var environment := _environment()
	environment.editor_build = false
	environment.debug_build = false
	environment.headless = false

	assert_str(_godot_line(environment)).is_equal("Godot v4.7.2.stable (template, release)")


@warning_ignore("unused_parameter")
func test_header_operating_system(os_name: String, version: String, alias: String, text: String, test_parameters := [
	["Windows", "10.0.26200", "11 (build 26200)", "Windows 11 (10.0.26200)"],
	["macOS", "15.0.0", "Sequoia (15.0.0)", "macOS Sequoia (15.0.0)"],
	["Linux", "24.04", "24.04", "Linux 24.04"],
	["Web", "", "", "Web "],
]) -> void:
	var environment := _environment()
	environment.os_name = os_name
	environment.os_version = version
	environment.os_version_alias = alias

	assert_str(GdUnitBenchmarkTextReport.new(environment, []).header().get_slice("\n", 0)).is_equal("GdUnit4 v7.0.0, " + text)
#endregion


#region hints
func test_no_hints() -> void:
	assert_dict(_report([Helper.result("bench_find", {}, [120.0])]).hints()).is_empty()


func test_hint_active_debugger() -> void:
	var environment := _environment()
	environment.debugger_active = true

	assert_dict(GdUnitBenchmarkTextReport.new(environment, []).hints()).is_equal({
		"Debugger": PackedStringArray(["An active debugger makes the measured code about 2 × slower"]),
	})


func test_hint_several_outliers() -> void:
	var samples := [100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 300.0, 400.0]

	_assert_hints([Helper.result("bench_find", {}, samples)], "Outliers", ["ArrayBenchmark.find -> 2 outliers were removed (0.300 µs, 0.400 µs)"])


@warning_ignore("unused_parameter")
func test_hint_close_to_overhead(overhead_ns: float, hints: Array, test_parameters := [
	[60.0, []],
	[60.1, ["ArrayBenchmark.find -> mean below 2 × call overhead (0.060 µs)"]],
]) -> void:
	var result: GdUnitBenchmarkResult = Helper.result("bench_find", {}, [120.0])
	result.overhead_ns = overhead_ns

	_assert_hints([result], "Close to the call overhead", hints)


func test_hint_async() -> void:
	var measured: GdUnitBenchmarkResult = Helper.result("bench_find", {}, [120.0])
	measured.is_async = true
	var failed: GdUnitBenchmarkResult = Helper.failed("bench_sort", {}, "an error")
	failed.is_async = true

	_assert_hints([measured, failed], "Async", ["ArrayBenchmark.find -> the time includes the awaited frames"])


func test_hint_skip_reason() -> void:
	_assert_hints([Helper.skipped("bench_find", { "size": 1, "factor": 0.5 }, "No threads")], "Skipped", ["ArrayBenchmark.find: size=1, factor=0.5 -> No threads"])


func test_hint_errors() -> void:
	_assert_hints([Helper.failed("bench_find", {}, "first\nsecond")], "Errors", ["ArrayBenchmark.find -> first", "ArrayBenchmark.find -> second"])
#endregion


#region legend
func test_legend_shows_columns_and_units_of_all_tables() -> void:
	var fast: GdUnitBenchmarkResult = Helper.result("bench_find", { "size": 1 }, [5.0])
	var slow: GdUnitBenchmarkResult = Helper.result("bench_find", { "text": "a" }, [5_000_000_000.0], true)
	var tables: Array[GdUnitBenchmarkTable] = [GdUnitBenchmarkTable.new([fast]), GdUnitBenchmarkTable.new([slow])]

	assert_array(GdUnitBenchmarkTextReport.new(_environment(), tables).legend().keys()) \
		.contains_exactly(["size", "text", "Mean", "Error", "StdDev", "Ratio", "RatioSD", "N", "1 ns", "1 s"])


func test_legend_without_baseline_and_measured_benchmark() -> void:
	assert_array(_report([Helper.failed("bench_find", {}, "error")]).legend().keys()).contains_exactly(["Mean", "Error", "StdDev", "N"])
#endregion


func _assert_hints(results: Array[GdUnitBenchmarkResult], title: String, hints: Array) -> void:
	assert_array(_report(results).hints().get(title, PackedStringArray())).contains_exactly(hints)


func _godot_line(environment: GdUnitBenchmarkEnvironment) -> String:
	return GdUnitBenchmarkTextReport.new(environment, []).header().get_slice("\n", 2)


func _report(results: Array[GdUnitBenchmarkResult]) -> GdUnitBenchmarkTextReport:
	return GdUnitBenchmarkTextReport.new(_environment(), [GdUnitBenchmarkTable.new(results)])


func _environment() -> GdUnitBenchmarkEnvironment:
	return GdUnitBenchmarkEnvironment.deserialize({
		"gdunit4": "v7.0.0",
		"godot": "v4.7.2.stable",
		"editor": true,
		"debug": true,
		"os": "Windows",
		"os_version": "10.0.26200",
		"os_version_alias": "11 (build 26200)",
		"cpu": "AMD Ryzen 9 7950X",
		"cpu_count": 32,
		"headless": true,
	})

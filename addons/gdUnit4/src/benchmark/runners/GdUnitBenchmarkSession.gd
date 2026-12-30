class_name GdUnitBenchmarkSession
extends RefCounted
## Runs benchmark cases suite by suite and writes the report files, on the command line and for the editor.

## The benchmarks selected in the editor.
const CONFIG_FILE := "res://addons/gdUnit4/GdUnitBenchmarkRunner.cfg"

## The folder of the written report files, empty without a report.
var report_path := ""
var _executor: GdUnitBenchmarkExecutor


func _init(clock := GdUnitBenchmarkClock.new()) -> void:
	_executor = GdUnitBenchmarkExecutor.new(clock)


func run(
	benchmark_cases: Array[GdUnitTestCase],
	report_base_path := GdUnitFileAccess.current_dir() + "reports",
	max_reports := GdUnitConstants.DEFAULT_REPORT_HISTORY_COUNT) -> GdUnitBenchmarkTextReport:

	var signals := GdUnitBenchmarkSignals.instance()
	var environment := GdUnitBenchmarkEnvironment.current()
	var tables: Array[GdUnitBenchmarkTable] = []
	signals.benchmark_event.emit(GdUnitBenchmarkEvent.session_start(environment))
	for suite_path in _suite_paths(benchmark_cases):
		var suite_cases := benchmark_cases.filter(
			func(benchmark_case: GdUnitTestCase) -> bool: return benchmark_case.suite_resource_path == suite_path)
		print("Run Benchmark Suite: %s" % suite_path)
		tables.append(GdUnitBenchmarkTable.new(await _executor.execute(suite_path, suite_cases)))
	var report := GdUnitBenchmarkTextReport.new(environment, tables)
	report_path = GdUnitBenchmarkReportFiles.write(report, report_base_path, max_reports)
	signals.benchmark_event.emit(GdUnitBenchmarkEvent.session_close())
	return report


static func _suite_paths(benchmark_cases: Array[GdUnitTestCase]) -> PackedStringArray:
	var paths := PackedStringArray()
	for benchmark_case in benchmark_cases:
		if not paths.has(benchmark_case.suite_resource_path):
			@warning_ignore("return_value_discarded")
			paths.append(benchmark_case.suite_resource_path)
	return paths

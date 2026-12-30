class_name GdUnitBenchmarkCIRunner
extends Node
## Runs benchmarks on the command line, prints the text report and writes the report files.[br]
## [codeblock]
## runtest --gdunit-benchmark -a <directory|path of benchmark suite>
## [/codeblock]

const GdUnitTools := preload("res://addons/gdUnit4/src/core/GdUnitTools.gd")
const GdUnitTestSessionRunner := preload("res://addons/gdUnit4/src/core/runners/GdUnitTestSessionRunner.gd")
## Starts benchmarks instead of tests. Godot consumes its own option [code]--benchmark[/code], a script never receives it.
const OPTION := "--gdunit-benchmark"

var _clock: GdUnitBenchmarkClock
var _console := GdUnitCSIMessageWriter.new()
var _cmd_options := CmdOptions.new([
		CmdOption.new(
			OPTION,
			"",
			"Runs benchmarks instead of tests."
		),
		CmdOption.new(
			"-a, --add",
			"-a <directory|path of benchmark suite>",
			"Adds the given benchmark suite or directory to the execution pipeline.",
			TYPE_STRING
		),
		CmdOption.new(
			"-i, --ignore",
			"-i <suite_name|suite_name:benchmark_name>",
			"Adds the given benchmark suite or benchmark to the ignore list.",
			TYPE_STRING
		),
		CmdOption.new(
			"-rd, --report-directory",
			"-rd <directory>",
			"Specifies the output directory in which the reports are to be written. The default is res://reports/.",
			TYPE_STRING
		),
		CmdOption.new(
			"-rc, --report-count",
			"-rc <count>",
			"Specifies how many reports are saved before they are deleted. The default is %d." % GdUnitConstants.DEFAULT_REPORT_HISTORY_COUNT,
			TYPE_INT
		),
		CmdOption.new(
			"-c, --continue",
			"",
			"Has no effect, a benchmark run always continues after a failure."
		),
		CmdOption.new(
			"-help",
			"",
			"Shows this help message."
		),
	])


func _init(clock := GdUnitBenchmarkClock.new()) -> void:
	_clock = clock


func _ready() -> void:
	# the root accepts no benchmark suites while it adds this node
	await get_tree().process_frame
	var exit_code := await run(OS.get_cmdline_args())
	GdUnitTools.dispose_all()
	await get_tree().process_frame
	get_tree().quit(exit_code)


## Runs the benchmarks selected by the command line arguments and returns the exit code.
func run(args: PackedStringArray) -> int:
	var parsed := CmdArgumentParser.new(_cmd_options, "GdUnitCmdTool.gd").parse(args)
	if parsed.is_error():
		_console.prints_error(parsed.error_message())
		print(_help())
		return GdUnitTestSessionRunner.RETURN_ERROR
	var arguments := _arguments_by_command(parsed)
	if arguments.is_empty() or arguments.has("-help"):
		print(_help())
		return GdUnitTestSessionRunner.RETURN_SUCCESS

	var paths: PackedStringArray = arguments.get("-a", PackedStringArray())
	var ignored: PackedStringArray = arguments.get("-i", PackedStringArray())
	var script_errors := GdUnitScriptErrorCollector.new()
	var suites := _scan(paths)
	OS.remove_logger(script_errors)
	if script_errors.has_errors():
		_console.prints_error("Script errors were detected, abort benchmark run!")
		for error in script_errors.errors():
			print("  %s" % error)
		return GdUnitTestSessionRunner.RETURN_ERROR

	var report := await _execute(suites, ignored)
	if report.tables.is_empty():
		_console.prints_warning("No benchmarks found, abort benchmark run!")
		return GdUnitTestSessionRunner.RETURN_SUCCESS
	print("\n" + report.to_text())
	_write_files(report, arguments)
	return GdUnitTestSessionRunner.RETURN_ERROR if _has_failures(report) else GdUnitTestSessionRunner.RETURN_SUCCESS


func _scan(paths: PackedStringArray) -> Array[GDScript]:
	var suites: Array[GDScript] = []
	var scanner := GdUnitTestSuiteScanner.new()
	for path in paths:
		for script in scanner.scan(path):
			if GdUnitBenchmarkScanner.is_benchmark_suite(script) and not suites.has(script):
				suites.append(script)
	return suites


func _execute(suites: Array[GDScript], ignored: PackedStringArray) -> GdUnitBenchmarkTextReport:
	var signals := GdUnitBenchmarkSignals.instance()
	var environment := GdUnitBenchmarkEnvironment.current()
	var executor := GdUnitBenchmarkExecutor.new(_clock)
	var tables: Array[GdUnitBenchmarkTable] = []
	signals.benchmark_event.emit(GdUnitBenchmarkEvent.session_start(environment))
	for suite in suites:
		var benchmark_cases := GdUnitBenchmarkScanner.discover(suite).filter(
			func(benchmark_case: GdUnitTestCase) -> bool: return not _is_ignored(benchmark_case, ignored))
		if benchmark_cases.is_empty():
			continue
		print("Run Benchmark Suite: %s" % suite.resource_path)
		tables.append(GdUnitBenchmarkTable.new(await executor.execute(suite, benchmark_cases)))
	signals.benchmark_event.emit(GdUnitBenchmarkEvent.session_close())
	return GdUnitBenchmarkTextReport.new(environment, tables)


func _write_files(report: GdUnitBenchmarkTextReport, arguments: Dictionary[String, PackedStringArray]) -> void:
	var base_path := GdUnitFileAccess.current_dir() + "reports"
	if arguments.has("-rd"):
		base_path = ProjectSettings.globalize_path(arguments["-rd"][0])
	var max_reports := GdUnitConstants.DEFAULT_REPORT_HISTORY_COUNT
	if arguments.has("-rc"):
		max_reports = arguments["-rc"][0].to_int()
		if max_reports < 1:
			_console.prints_error("Invalid report history count '%s' set back to default %d"
				% [arguments["-rc"][0], GdUnitConstants.DEFAULT_REPORT_HISTORY_COUNT])
			max_reports = GdUnitConstants.DEFAULT_REPORT_HISTORY_COUNT
	var report_path := GdUnitBenchmarkReportFiles.write(report, base_path, max_reports)
	if not report_path.is_empty():
		print("Open HTML Report at: %s" % GdUnitFileAccess.as_file_uri(report_path.path_join("report.html")))


func _help() -> String:
	var lines := PackedStringArray([
		"Usage:",
		"  runtest %s -a <directory|path of benchmark suite>" % OPTION,
		"  runtest %s -a <directory> -i <suite_name|suite_name:benchmark_name>" % OPTION,
		"",
		"Options:",
	])
	for option in _cmd_options.options():
		@warning_ignore("return_value_discarded")
		lines.append(option.describe())
	return "\n".join(lines)


static func _arguments_by_command(parsed: GdUnitResult) -> Dictionary[String, PackedStringArray]:
	var arguments: Dictionary[String, PackedStringArray] = {}
	if not parsed.is_empty():
		for command: CmdCommand in parsed.value():
			arguments[command.name()] = command.arguments()
	return arguments


static func _is_ignored(benchmark_case: GdUnitTestCase, ignored: PackedStringArray) -> bool:
	for pattern in ignored:
		var parts := pattern.trim_prefix("res://").split(":")
		var is_suite := benchmark_case.suite_name == parts[0] or benchmark_case.suite_resource_path.contains(parts[0])
		if is_suite and (parts.size() == 1 or parts[1] == benchmark_case.test_name):
			return true
	return false


static func _has_failures(report: GdUnitBenchmarkTextReport) -> bool:
	return report.tables.any(func(table: GdUnitBenchmarkTable) -> bool:
		return table.results.any(func(result: GdUnitBenchmarkResult) -> bool:
			return result.state == GdUnitBenchmarkResult.State.FAILED))

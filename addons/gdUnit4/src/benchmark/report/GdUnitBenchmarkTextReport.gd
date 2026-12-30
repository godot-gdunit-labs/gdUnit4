class_name GdUnitBenchmarkTextReport
extends RefCounted
## The text report of a benchmark run: header, one table per suite, hints and legend.

const COLUMN_LEGENDS := {
	GdUnitBenchmarkTable.COLUMN_MEAN: "Arithmetic mean of all measurements",
	GdUnitBenchmarkTable.COLUMN_ERROR: "Half of 99.9% confidence interval",
	GdUnitBenchmarkTable.COLUMN_STDDEV: "Standard deviation of all measurements",
	GdUnitBenchmarkTable.COLUMN_RATIO: "Mean divided by the baseline mean ([Current]/[Baseline])",
	GdUnitBenchmarkTable.COLUMN_RATIO_SD: "Standard deviation of Ratio, propagated from both StdDev values",
	GdUnitBenchmarkTable.COLUMN_N: "Calibrated calls per round",
}
const UNIT_LEGENDS := {
	"ns": "1 Nanosecond (0.000000001 sec)",
	"µs": "1 Microsecond (0.000001 sec)",
	"ms": "1 Millisecond (0.001 sec)",
	"s": "1 Second (1 sec)",
}
const DEBUGGER := "Debugger"
const OUTLIERS := "Outliers"
const OVERHEAD := "Close to the call overhead"
const ASYNC := "Async"
const SKIPPED := "Skipped"
const ERRORS := "Errors"
const RESULT_HINTS: Array[String] = [OUTLIERS, OVERHEAD, ASYNC, SKIPPED, ERRORS]
const OVERHEAD_FACTOR := 2

var environment: GdUnitBenchmarkEnvironment
var tables: Array[GdUnitBenchmarkTable] = []


func _init(run_environment: GdUnitBenchmarkEnvironment, suite_tables: Array[GdUnitBenchmarkTable]) -> void:
	environment = run_environment
	tables = suite_tables


func to_text() -> String:
	var sections: Array[String] = [results_text()]
	if not hints().is_empty():
		sections.append("Hints\n" + hints_text().indent("  "))
	if not tables.is_empty():
		sections.append("Legend\n" + legend_text().indent("  "))
	return "\n\n".join(sections) + "\n"


## The header and the tables, without hints and legend.
func results_text() -> String:
	var sections: Array[String] = [header()]
	for table in tables:
		sections.append("%s\n%s" % [table.resource_path, table.to_text()])
	return "\n\n".join(sections)


func header() -> String:
	var build := "%s, %s" % ["editor" if environment.editor_build else "template", "debug" if environment.debug_build else "release"]
	var godot := "Godot %s (%s)" % [environment.godot_version, build]
	if environment.debugger_active:
		godot += ", debugger"
	if environment.headless:
		godot += ", headless"
	return "\n".join([
		"GdUnit4 %s, %s" % [environment.gdunit4_version, _os_text()],
		"%s, %d logical cores" % [environment.processor_name, environment.processor_count],
		godot,
	])


## The hints by title, only titles with hints.
func hints() -> Dictionary[String, PackedStringArray]:
	var hints_by_title: Dictionary[String, PackedStringArray] = {}
	if environment.debugger_active:
		hints_by_title[DEBUGGER] = PackedStringArray(["An active debugger makes the measured code about 2 × slower"])
	for title in RESULT_HINTS:
		var lines := PackedStringArray()
		for table in tables:
			for result in table.results:
				for hint in hints_of(title, table, result):
					@warning_ignore("return_value_discarded")
					lines.append("%s -> %s" % [_name_of(table, result), hint])
		if not lines.is_empty():
			hints_by_title[title] = lines
	return hints_by_title


## The shown parameters, columns and units with their meaning.
func legend() -> Dictionary[String, String]:
	var meanings: Dictionary[String, String] = {}
	for table in tables:
		for parameter_name in table.parameter_names:
			meanings[parameter_name] = "Value of the '%s' parameter" % parameter_name
	for column: String in COLUMN_LEGENDS:
		if tables.any(func(table: GdUnitBenchmarkTable) -> bool: return table.columns().has(column)):
			meanings[column] = COLUMN_LEGENDS[column]
	for unit: String in UNIT_LEGENDS:
		if tables.any(func(table: GdUnitBenchmarkTable) -> bool: return table.unit == unit):
			meanings["1 " + unit] = UNIT_LEGENDS[unit]
	return meanings


func hints_text() -> String:
	var lines := PackedStringArray()
	var hints_by_title := hints()
	for title in hints_by_title:
		@warning_ignore("return_value_discarded")
		lines.append(title)
		for hint in hints_by_title[title]:
			@warning_ignore("return_value_discarded")
			lines.append("  " + hint)
	return "\n".join(lines)


func legend_text() -> String:
	var meanings := legend()
	var width := 0
	for name in meanings:
		width = maxi(width, name.length())
	var lines := PackedStringArray()
	for name in meanings:
		@warning_ignore("return_value_discarded")
		lines.append("%s : %s" % [name.rpad(width), meanings[name]])
	return "\n".join(lines)


static func hints_of(title: String, table: GdUnitBenchmarkTable, result: GdUnitBenchmarkResult) -> PackedStringArray:
	match title:
		OUTLIERS:
			return _outlier_hint(table, result.statistics().outliers)
		OVERHEAD when result.statistics().mean < OVERHEAD_FACTOR * result.overhead_ns:
			return ["mean below %d × call overhead (%s)" % [OVERHEAD_FACTOR, table.format_time(result.overhead_ns)]]
		ASYNC when result.is_async and result.state == GdUnitBenchmarkResult.State.MEASURED:
			return ["the time includes the awaited frames"]
		SKIPPED when result.state == GdUnitBenchmarkResult.State.SKIPPED:
			return result.hints
		ERRORS:
			return result.error.split("\n", false)
	return []


func _os_text() -> String:
	# Windows and macOS give an alias like '11 (build 26200)', other systems the version again
	var alias := environment.os_version_alias.get_slice(" (", 0)
	if alias.is_empty() or alias == environment.os_version:
		return "%s %s" % [environment.os_name, environment.os_version]
	return "%s %s (%s)" % [environment.os_name, alias, environment.os_version]


static func _name_of(table: GdUnitBenchmarkTable, result: GdUnitBenchmarkResult) -> String:
	var name := "%s.%s" % [table.suite_name(), GdUnitBenchmarkTable.benchmark_name(result)]
	return name if result.parameters.is_empty() else "%s: %s" % [name, GdUnitBenchmarkTable.parameters_text(result)]


static func _outlier_hint(table: GdUnitBenchmarkTable, outliers: PackedFloat64Array) -> PackedStringArray:
	if outliers.is_empty():
		return []
	var times := PackedStringArray()
	for outlier in outliers:
		@warning_ignore("return_value_discarded")
		times.append(table.format_time(outlier))
	return ["%d %s removed (%s)" % [outliers.size(), "outlier was" if outliers.size() == 1 else "outliers were", ", ".join(times)]]

class_name GdUnitBenchmarkTable
extends RefCounted
## The result table of a benchmark suite, one row per benchmark and parameter combination.

const UNITS := { "s": 1e9, "ms": 1e6, "µs": 1e3, "ns": 1.0 }
## The smallest mean is shown with at least this value, so three decimals give three significant digits.
const SMALLEST_VALUE := 0.1
const MAX_PARAMETER_LENGTH := 40
const NA := "NA"
const SKIPPED := "skipped"
const NO_BASELINE := "?"
const COLUMN_BENCHMARK := "Benchmark"
const COLUMN_MEAN := "Mean"
const COLUMN_ERROR := "Error"
const COLUMN_STDDEV := "StdDev"
const COLUMN_RATIO := "Ratio"
const COLUMN_RATIO_SD := "RatioSD"
const COLUMN_N := "N"
const MIN_WIDTHS := {
	COLUMN_MEAN: 12,
	COLUMN_ERROR: 11,
	COLUMN_STDDEV: 11,
	COLUMN_RATIO: 6,
	COLUMN_RATIO_SD: 7,
	COLUMN_N: 6,
}

var resource_path := ""
## The results in row order, equal parameter values next to each other.
var results: Array[GdUnitBenchmarkResult] = []
## The time unit of the table, empty without a measured benchmark.
var unit := ""
var parameter_names := PackedStringArray()
var has_baseline := false


func _init(suite_results: Array[GdUnitBenchmarkResult]) -> void:
	var smallest_mean := INF
	for result in suite_results:
		resource_path = result.resource_path
		has_baseline = has_baseline or result.baseline
		for parameter_name: String in result.parameters:
			if not parameter_names.has(parameter_name):
				@warning_ignore("return_value_discarded")
				parameter_names.append(parameter_name)
		if result.state == GdUnitBenchmarkResult.State.MEASURED:
			unit = "ns"
			if result.statistics().mean > 0:
				smallest_mean = minf(smallest_mean, result.statistics().mean)
	if is_finite(smallest_mean):
		unit = unit_of(smallest_mean)
	_add_results(suite_results)


func suite_name() -> String:
	return resource_path.get_file().get_basename()


func columns() -> PackedStringArray:
	var names := PackedStringArray([COLUMN_BENCHMARK]) + parameter_names + PackedStringArray([COLUMN_MEAN, COLUMN_ERROR, COLUMN_STDDEV])
	if has_baseline:
		names += PackedStringArray([COLUMN_RATIO, COLUMN_RATIO_SD])
	return names + PackedStringArray([COLUMN_N])


## Returns whether the column holds values, they are right aligned.
func is_value_column(index: int) -> bool:
	return index > parameter_names.size()


func row(result: GdUnitBenchmarkResult) -> PackedStringArray:
	var cells := PackedStringArray([benchmark_name(result)])
	for parameter_name in parameter_names:
		@warning_ignore("return_value_discarded")
		cells.append(_parameter_text(result, parameter_name))
	return cells + _value_cells(result)


## The table in Markdown format with aligned columns.
func to_text() -> String:
	var names := columns()
	var rows: Array[PackedStringArray] = [names]
	for result in results:
		var cells := row(result)
		for index in cells.size():
			cells[index] = cells[index].replace("|", "\\|")
		rows.append(cells)
	var widths: Array[int] = []
	for index in names.size():
		var width: int = MIN_WIDTHS.get(names[index], 0) if is_value_column(index) else 0
		for cells in rows:
			width = maxi(width, cells[index].length())
		widths.append(width)
	var separators := PackedStringArray()
	for index in names.size():
		@warning_ignore("return_value_discarded")
		separators.append("-".repeat(widths[index] - 1) + ":" if is_value_column(index) else "-".repeat(widths[index]))
	var lines := PackedStringArray()
	for row_index in rows.size():
		var cells := PackedStringArray()
		for index in names.size():
			# the names of the value columns are left aligned
			var right_aligned := row_index > 0 and is_value_column(index)
			@warning_ignore("return_value_discarded")
			cells.append(rows[row_index][index].lpad(widths[index]) if right_aligned else rows[row_index][index].rpad(widths[index]))
		@warning_ignore("return_value_discarded")
		lines.append("| %s |" % " | ".join(cells))
	@warning_ignore("return_value_discarded")
	lines.insert(1, "| %s |" % " | ".join(separators))
	return "\n".join(lines)


## The time in the unit of the table.
func format_time(time_ns: float, decimals := 3) -> String:
	if GdUnitBenchmarkStatistics.is_na(time_ns):
		return NA
	var factor: float = UNITS[unit]
	return "%.*f %s" % [decimals, time_ns / factor, unit]


## The time unit to show the mean with three significant digits.
static func unit_of(mean: float) -> String:
	for unit_name: String in UNITS:
		var factor: float = UNITS[unit_name]
		if mean / factor >= SMALLEST_VALUE:
			return unit_name
	return "ns"


static func benchmark_name(result: GdUnitBenchmarkResult) -> String:
	return result.benchmark.trim_prefix(GdUnitBenchmarkScanner.BENCHMARK_PREFIX)


## The parameter values of a result, e.g. [code]size=10, factor=0.5[/code].
static func parameters_text(result: GdUnitBenchmarkResult) -> String:
	var texts := PackedStringArray()
	for parameter_name: String in result.parameters:
		@warning_ignore("return_value_discarded")
		texts.append("%s=%s" % [parameter_name, _parameter_text(result, parameter_name)])
	return ", ".join(texts)


func _add_results(suite_results: Array[GdUnitBenchmarkResult]) -> void:
	var groups: Dictionary[Dictionary, Array] = {}
	for result in suite_results:
		var values := {}
		for parameter_name: String in result.parameters:
			values[parameter_name] = GdUnitBenchmarkParameters.value_text(result.parameters[parameter_name])
		var group: Array = groups.get_or_add(values, [])
		group.append(result)
	for group: Array in groups.values():
		var baseline := GdUnitBenchmarkStatistics.new()
		for result: GdUnitBenchmarkResult in group:
			if result.baseline:
				baseline = result.statistics()
		for result: GdUnitBenchmarkResult in group:
			result.ratio = result.statistics().ratio(baseline)
			result.ratio_sd = result.statistics().ratio_sd(baseline)
			results.append(result)


func _value_cells(result: GdUnitBenchmarkResult) -> PackedStringArray:
	if result.state != GdUnitBenchmarkResult.State.MEASURED:
		var cells := PackedStringArray()
		@warning_ignore("return_value_discarded")
		cells.resize(columns().size() - parameter_names.size() - 1)
		cells.fill(SKIPPED if result.state == GdUnitBenchmarkResult.State.SKIPPED else NA)
		return cells
	var statistics := result.statistics()
	var times := PackedStringArray([format_time(statistics.mean), format_time(statistics.error, 4), format_time(statistics.stddev, 4)])
	if has_baseline:
		times += PackedStringArray([_ratio_text(result.ratio, NO_BASELINE), _ratio_text(result.ratio_sd, NO_BASELINE if is_nan(result.ratio) else NA)])
	return times + PackedStringArray([str(result.n)])


static func _ratio_text(ratio: float, na_text: String) -> String:
	return na_text if GdUnitBenchmarkStatistics.is_na(ratio) else "%.2f" % ratio


static func _parameter_text(result: GdUnitBenchmarkResult, parameter_name: String) -> String:
	if not result.parameters.has(parameter_name):
		return ""
	var text := GdUnitBenchmarkParameters.value_text(result.parameters[parameter_name]).replace("\n", " ")
	return text if text.length() <= MAX_PARAMETER_LENGTH else text.left(MAX_PARAMETER_LENGTH - 1) + "…"

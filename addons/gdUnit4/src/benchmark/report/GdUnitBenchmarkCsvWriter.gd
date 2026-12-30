class_name GdUnitBenchmarkCsvWriter
extends RefCounted
## Writes the results of a benchmark run as CSV, one line per benchmark and parameter combination.[br]
## Times are nanoseconds with full precision.

const PARAMETER_PREFIX := "parameter_"


static func write(file: FileAccess, report: GdUnitBenchmarkTextReport) -> void:
	var parameter_names := PackedStringArray()
	for table in report.tables:
		for parameter_name in table.parameter_names:
			if not parameter_names.has(parameter_name):
				@warning_ignore("return_value_discarded")
				parameter_names.append(parameter_name)
	var columns := PackedStringArray(["suite", "benchmark"])
	for parameter_name in parameter_names:
		@warning_ignore("return_value_discarded")
		columns.append(PARAMETER_PREFIX + parameter_name)
	columns += PackedStringArray([
		"state", "mean_ns", "error_ns", "stddev_ns", "median_ns", "min_ns", "max_ns", "ratio", "ratio_sd", "n", "rounds", "overhead_ns", "error",
	])
	@warning_ignore("return_value_discarded")
	file.store_csv_line(columns)
	for table in report.tables:
		for result in table.results:
			@warning_ignore("return_value_discarded")
			file.store_csv_line(_cells(result, parameter_names))


static func _cells(result: GdUnitBenchmarkResult, parameter_names: PackedStringArray) -> PackedStringArray:
	var cells := PackedStringArray([result.resource_path, result.benchmark])
	for parameter_name in parameter_names:
		@warning_ignore("return_value_discarded")
		cells.append(GdUnitBenchmarkParameters.value_text(result.parameters.get(parameter_name, "")))
	@warning_ignore("return_value_discarded")
	cells.append(GdUnitBenchmarkResult.STATE_NAMES[result.state])
	var statistics := result.statistics()
	for value: float in [
		statistics.mean, statistics.error, statistics.stddev, statistics.median, statistics.minimum, statistics.maximum, result.ratio, result.ratio_sd]:
		@warning_ignore("return_value_discarded")
		cells.append(_number(value))
	return cells + PackedStringArray([str(result.n), str(result.rounds), _number(result.overhead_ns), result.error])


static func _number(value: float) -> String:
	return "" if GdUnitBenchmarkStatistics.is_na(value) else str(value)

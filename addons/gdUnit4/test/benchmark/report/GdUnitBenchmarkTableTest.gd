class_name GdUnitBenchmarkTableTest
extends GdUnitTestSuite

const Helper := preload("res://addons/gdUnit4/test/benchmark/result/GdUnitBenchmarkTestHelper.gd")


#region text
func test_to_text() -> void:
	var table := GdUnitBenchmarkTable.new([
		Helper.result("bench_find", { "size": 10 }, [118.0, 120.0, 122.0], true),
		Helper.result("bench_find", { "size": 10_000 }, [12_200.0, 12_300.0, 12_400.0], true),
		Helper.result("bench_sort", { "size": 10 }, [388.0, 389.0, 390.0]),
		Helper.result("bench_sort", { "size": 10_000 }, [960_000.0, 964_000.0, 968_000.0]),
	])

	assert_str(table.to_text()).is_equal("\n".join([
		"| Benchmark | size  | Mean         | Error       | StdDev      | Ratio  | RatioSD | N      |",
		"| --------- | ----- | -----------: | ----------: | ----------: | -----: | ------: | -----: |",
		"| find      | 10    |     0.120 µs |   0.0365 µs |   0.0020 µs |   1.00 |    0.00 |   1000 |",
		"| sort      | 10    |     0.389 µs |   0.0182 µs |   0.0010 µs |   3.24 |    0.05 |   1000 |",
		"| find      | 10000 |    12.300 µs |   1.8244 µs |   0.1000 µs |   1.00 |    0.00 |   1000 |",
		"| sort      | 10000 |   964.000 µs |  72.9748 µs |   4.0000 µs |  78.37 |    0.72 |   1000 |",
	]))


func test_to_text_without_parameters_and_baseline() -> void:
	var table := GdUnitBenchmarkTable.new([Helper.result("bench_a_long_benchmark_name", {}, [5.0, 6.0, 7.0])])

	assert_str(table.to_text()).is_equal("\n".join([
		"| Benchmark             | Mean         | Error       | StdDev      | N      |",
		"| --------------------- | -----------: | ----------: | ----------: | -----: |",
		"| a_long_benchmark_name |     6.000 ns |  18.2437 ns |   1.0000 ns |   1000 |",
	]))


func test_to_text_failed_and_skipped() -> void:
	var table := GdUnitBenchmarkTable.new([
		Helper.result("bench_a", {}, [6.0, 6.0], true),
		Helper.failed("bench_b", {}, "an error"),
		Helper.skipped("bench_c", {}, "a reason"),
	])

	assert_array(_values(table)).contains_exactly([
		["a", "6.000 ns", "0.0000 ns", "0.0000 ns", "1.00", "0.00", "1000"],
		["b", "NA", "NA", "NA", "NA", "NA", "NA"],
		["c", "skipped", "skipped", "skipped", "skipped", "skipped", "skipped"],
	])


func test_wide_values_widen_the_column() -> void:
	var lines := GdUnitBenchmarkTable.new([Helper.result("bench_a", {}, [1.0]), Helper.result("bench_b", {}, [123_456_789.0])]).to_text().split("\n")

	assert_str(lines[3]).contains("| 123456789.000 ns |")
	assert_array(Array(lines).map(func(line: String) -> int: return line.length())).contains_exactly([69, 69, 69, 69])


func test_no_results() -> void:
	var table := GdUnitBenchmarkTable.new([])

	assert_array(table.results).is_empty()
	assert_str(table.unit).is_empty()
	assert_array(table.columns()).contains_exactly(["Benchmark", "Mean", "Error", "StdDev", "N"])
#endregion


#region unit
@warning_ignore("unused_parameter")
func test_unit(means: Array, unit: String, text: String, test_parameters := [
	[[0.5], "ns", "0.500 ns"],
	[[99.0], "ns", "99.000 ns"],
	[[100.0], "µs", "0.100 µs"],
	[[99_000.0], "µs", "99.000 µs"],
	[[100_000.0], "ms", "0.100 ms"],
	[[100_000_000.0], "s", "0.100 s"],
	[[90.0, 5_000_000.0], "ns", "90.000 ns"],
	# a mean of zero does not decide the unit
	[[5_000_000.0, 0.0], "ms", "5.000 ms"],
	[[0.0], "ns", "0.000 ns"],
]) -> void:
	var results: Array[GdUnitBenchmarkResult] = []
	for mean: float in means:
		results.append(Helper.result("bench_a", {}, [mean]))

	var table := GdUnitBenchmarkTable.new(results)

	assert_str(table.unit).is_equal(unit)
	assert_str(table.row(results[0])[1]).is_equal(text)


func test_no_unit_without_measured_benchmark() -> void:
	assert_str(GdUnitBenchmarkTable.new([Helper.failed("bench_a", {}, "error")]).unit).is_empty()
#endregion


#region baseline
func test_ratio_with_equal_parameters_only() -> void:
	var table := GdUnitBenchmarkTable.new([
		Helper.result("bench_a", { "size": 1 }, [100.0, 100.0], true),
		Helper.result("bench_b", { "size": 1 }, [150.0, 150.0]),
		Helper.result("bench_b", { "size": 2 }, [150.0, 150.0]),
		Helper.result("bench_b", {}, [150.0, 150.0]),
	])

	assert_array(_ratios(table)).contains_exactly([["1.00", "0.00"], ["1.50", "0.00"], ["?", "?"], ["?", "?"]])
	assert_float(table.results[1].ratio).is_equal(1.5)
	assert_bool(is_nan(table.results[2].ratio)).is_true()


func test_ratio_with_equal_object_parameters() -> void:
	var table := GdUnitBenchmarkTable.new([
		Helper.result("bench_a", { "list": RefCounted.new() }, [100.0, 100.0], true),
		Helper.result("bench_b", { "list": RefCounted.new() }, [150.0, 150.0]),
	])

	assert_array(_ratios(table)).contains_exactly([["1.00", "0.00"], ["1.50", "0.00"]])


func test_ratio_with_failed_baseline() -> void:
	var baseline := Helper.failed("bench_a", {}, "error")
	baseline.baseline = true

	assert_array(_ratios(GdUnitBenchmarkTable.new([baseline, Helper.result("bench_b", {}, [150.0, 150.0])]))) \
		.contains_exactly([["NA", "NA"], ["?", "?"]])


func test_single_round_has_no_spread() -> void:
	var table := GdUnitBenchmarkTable.new([Helper.result("bench_a", {}, [6.0], true)])

	assert_array(_values(table)).contains_exactly([["a", "6.000 ns", "NA", "NA", "1.00", "NA", "1000"]])
#endregion


#region parameters
func test_parameter_columns_of_all_benchmarks() -> void:
	var table := GdUnitBenchmarkTable.new([
		Helper.result("bench_a", { "size": 1 }, [1.0]),
		Helper.result("bench_b", { "factor": 0.5, "size": 1 }, [1.0]),
	])

	assert_array(table.columns()).contains_exactly(["Benchmark", "size", "factor", "Mean", "Error", "StdDev", "N"])
	assert_array(Array(table.row(table.results[0])).slice(0, 3)).contains_exactly(["a", "1", ""])
	assert_array(Array(table.row(table.results[1])).slice(0, 3)).contains_exactly(["b", "1", "0.5"])


@warning_ignore("unused_parameter")
func test_parameter_text(value: Variant, text: String, test_parameters := [
	["a|b", "a|b"],
	["two\nlines", "two lines"],
	[RefCounted.new(), "<RefCounted>"],
	["a".repeat(40), "a".repeat(40)],
	["a".repeat(41), "a".repeat(39) + "…"],
]) -> void:
	var result: GdUnitBenchmarkResult = Helper.result("bench_a", { "value": value }, [1.0])

	assert_str(GdUnitBenchmarkTable.new([result]).row(result)[1]).is_equal(text)
	assert_str(GdUnitBenchmarkTable.parameters_text(result)).is_equal("value=" + text)


func test_to_text_escapes_the_column_separator() -> void:
	var lines := GdUnitBenchmarkTable.new([Helper.result("bench_a", { "value": "a|b" }, [1.0])]).to_text().split("\n")

	assert_str(lines[2]).starts_with("| a         | a\\|b  | ")
	assert_str(lines[1]).starts_with("| --------- | ----- | ")
#endregion


func _values(table: GdUnitBenchmarkTable) -> Array:
	return table.results.map(func(result: GdUnitBenchmarkResult) -> Array: return Array(table.row(result)))


func _ratios(table: GdUnitBenchmarkTable) -> Array:
	return table.results.map(func(result: GdUnitBenchmarkResult) -> Array: return Array(table.row(result)).slice(-3, -1))

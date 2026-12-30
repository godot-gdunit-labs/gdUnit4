class_name GdUnitBenchmarkMarkdownWriterTest
extends GdUnitTestSuite

const Helper := preload("res://addons/gdUnit4/test/benchmark/result/GdUnitBenchmarkTestHelper.gd")


func test_write() -> void:
	var result: GdUnitBenchmarkResult = Helper.result("bench_find", { "size": 10 }, [118.0, 120.0, 122.0])
	result.is_async = true

	assert_str(_write([[result]])).is_equal("\n".join([
		"# Benchmark report",
		"",
		"```text",
		"GdUnit4 v7.0.0, Windows 11 (10.0.26200)",
		"AMD Ryzen 9 7950X, 32 logical cores",
		"Godot v4.7.2.stable (editor, debug), headless",
		"```",
		"",
		"## res://test/benchmarks/ArrayBenchmark.gd",
		"",
		"| Benchmark | size | Mean         | Error       | StdDev      | N      |",
		"| --------- | ---- | -----------: | ----------: | ----------: | -----: |",
		"| find      | 10   |     0.120 µs |   0.0365 µs |   0.0020 µs |   1000 |",
		"",
		"## Hints",
		"",
		"```text",
		"Async",
		"  ArrayBenchmark.find: size=10 -> the time includes the awaited frames",
		"```",
		"",
		"## Legend",
		"",
		"```text",
		"size   : Value of the 'size' parameter",
		"Mean   : Arithmetic mean of all measurements",
		"Error  : Half of 99.9% confidence interval",
		"StdDev : Standard deviation of all measurements",
		"N      : Calibrated calls per round",
		"1 µs   : 1 Microsecond (0.000001 sec)",
		"```",
		"",
	]))


func test_write_without_hints() -> void:
	assert_str(_write([[Helper.result("bench_find", {}, [120.0])]])).contains("## Legend").not_contains("## Hints")


func test_write_without_results() -> void:
	assert_str(_write([])).ends_with("headless\n```\n")


func _write(suites: Array[Array]) -> String:
	return Helper.written(GdUnitBenchmarkMarkdownWriter.write, Helper.report(suites))

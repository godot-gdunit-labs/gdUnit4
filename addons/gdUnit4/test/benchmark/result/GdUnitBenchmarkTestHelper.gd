class_name GdUnitBenchmarkTestHelper
extends RefCounted


static func json_round_trip(serialized: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(serialized, "", false, true))


static func result(benchmark: String, parameters: Dictionary, samples: Array, baseline := false) -> GdUnitBenchmarkResult:
	var benchmark_result := GdUnitBenchmarkResult.new()
	benchmark_result.resource_path = "res://test/benchmarks/ArrayBenchmark.gd"
	benchmark_result.benchmark = benchmark
	benchmark_result.parameters = parameters
	benchmark_result.baseline = baseline
	benchmark_result.n = 1000
	benchmark_result.set_samples(PackedFloat64Array(samples))
	return benchmark_result


static func failed(benchmark: String, parameters: Dictionary, error: String) -> GdUnitBenchmarkResult:
	var benchmark_result := result(benchmark, parameters, [])
	benchmark_result.state = GdUnitBenchmarkResult.State.FAILED
	benchmark_result.error = error
	return benchmark_result


static func skipped(benchmark: String, parameters: Dictionary, reason: String) -> GdUnitBenchmarkResult:
	var benchmark_result := result(benchmark, parameters, [])
	benchmark_result.state = GdUnitBenchmarkResult.State.SKIPPED
	benchmark_result.hints = [reason]
	return benchmark_result


static func environment() -> GdUnitBenchmarkEnvironment:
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


static func report(suites: Array[Array]) -> GdUnitBenchmarkTextReport:
	var tables: Array[GdUnitBenchmarkTable] = []
	for suite_results in suites:
		var results: Array[GdUnitBenchmarkResult] = []
		results.assign(suite_results)
		tables.append(GdUnitBenchmarkTable.new(results))
	return GdUnitBenchmarkTextReport.new(environment(), tables)


static func written(writer: Callable, benchmark_report: GdUnitBenchmarkTextReport) -> String:
	var path := GdUnitFileAccess.create_temp_dir("benchmark_writer").path_join("report")
	var file := FileAccess.open(path, FileAccess.WRITE)
	writer.call(file, benchmark_report)
	file.close()
	return FileAccess.get_file_as_string(path)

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

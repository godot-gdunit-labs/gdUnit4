class_name GdUnitBenchmarkScanner
extends RefCounted
## Identifies benchmark suites and the benchmark cases discovered from them.

const METADATA_BENCHMARK := "benchmark"


## Returns whether the script extends [GdUnitBenchmarkSuite], directly or over other scripts.
static func is_benchmark_suite(script: Script) -> bool:
	var base := script
	while base != null:
		base = base.get_base_script()
		if base == GdUnitBenchmarkSuite:
			return true
	return false


static func is_benchmark_case(test_case: GdUnitTestCase) -> bool:
	return test_case.metadata.get(METADATA_BENCHMARK, false)


## Returns the test cases a test run may execute.
static func without_benchmarks(test_cases: Array[GdUnitTestCase]) -> Array[GdUnitTestCase]:
	return test_cases.filter(func(test_case: GdUnitTestCase) -> bool: return not is_benchmark_case(test_case))

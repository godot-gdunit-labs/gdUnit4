class_name GdUnitBenchmarkScannerTest
extends GdUnitTestSuite

const RESOURCES := "res://addons/gdUnit4/test/benchmark/resources/"


#region benchmark suite
func test_is_benchmark_suite() -> void:
	assert_bool(GdUnitBenchmarkScanner.is_benchmark_suite(_load("VirtualBenchmark.gd"))).is_true()


func test_is_benchmark_suite_over_two_levels() -> void:
	assert_bool(GdUnitBenchmarkScanner.is_benchmark_suite(_load("VirtualInheritedBenchmark.gd"))).is_true()


func test_base_class_is_no_benchmark_suite() -> void:
	assert_bool(GdUnitBenchmarkScanner.is_benchmark_suite(GdUnitBenchmarkSuite)).is_false()


func test_other_scripts_are_no_benchmark_suite() -> void:
	assert_bool(GdUnitBenchmarkScanner.is_benchmark_suite(_load("mixed/MixedTestSuite.gd"))).is_false()
	assert_bool(GdUnitBenchmarkScanner.is_benchmark_suite(GdUnitBenchmarkConfig)).is_false()
	assert_bool(GdUnitBenchmarkScanner.is_benchmark_suite(null)).is_false()
#endregion


#region benchmark case
func test_is_benchmark_case() -> void:
	assert_bool(GdUnitBenchmarkScanner.is_benchmark_case(_benchmark_case())).is_true()
	assert_bool(GdUnitBenchmarkScanner.is_benchmark_case(_test_case())).is_false()


func test_is_benchmark_case_after_saving_the_runner_config() -> void:
	var path := create_temp_dir("benchmark_scanner").path_join("runner.cfg")
	GdUnitRunnerConfig.new().add_test_cases([_benchmark_case(), _test_case()]).save_config(path)

	var runner_config := GdUnitRunnerConfig.new()
	runner_config.load_config(path)

	assert_array(runner_config.test_cases().map(GdUnitBenchmarkScanner.is_benchmark_case)).contains_exactly([true, false])


func test_without_benchmarks() -> void:
	var test_case := _test_case()

	assert_array(GdUnitBenchmarkScanner.without_benchmarks([_benchmark_case(), test_case, _benchmark_case()])).contains_exactly([test_case])
	assert_array(GdUnitBenchmarkScanner.without_benchmarks([_benchmark_case()])).is_empty()
#endregion


func _load(file_name: String) -> GDScript:
	return load(RESOURCES + file_name)


func _test_case() -> GdUnitTestCase:
	var path := RESOURCES + "mixed/MixedTestSuite.gd"
	return GdUnitTestCase.from(path, path, 4, "test_a")


func _benchmark_case() -> GdUnitTestCase:
	var path := RESOURCES + "mixed/MixedBenchmark.gd"
	var benchmark_case := GdUnitTestCase.from(path, path, 4, "bench_a")
	benchmark_case.metadata = { "benchmark": true }
	return benchmark_case

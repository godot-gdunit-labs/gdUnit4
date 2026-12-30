class_name GdUnitBenchmarkScannerTest
extends GdUnitTestSuite

const RESOURCES := "res://addons/gdUnit4/test/benchmark/resources/"
const BY_CLASS_NAME := RESOURCES + "discovery/ByClassNameBenchmark.gd"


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


#region discover
func test_discover_by_class_name() -> void:
	assert_array(_discover("discovery/ByClassNameBenchmark.gd")) \
		.extractv(extr("test_name"), extr("display_name"), extr("attribute_index"), extr("line_number"), extr("source_file")) \
		.contains_exactly([
			tuple("bench_find", "bench_find [size=10, factor=0.5]", 0, 7, BY_CLASS_NAME),
			tuple("bench_find", "bench_find [size=100, factor=0.5]", 1, 7, BY_CLASS_NAME),
			tuple("bench_plain", "bench_plain", -1, 11, BY_CLASS_NAME),
		])


func test_discover_by_path() -> void:
	assert_array(_discover("discovery/ByPathBenchmark.gd")).extractv(extr("display_name")).contains_exactly(["bench_by_path"])


func test_discover_over_two_levels() -> void:
	var path := RESOURCES + "discovery/TwoLevelsBenchmark.gd"

	assert_array(_discover("discovery/TwoLevelsBenchmark.gd")) \
		.extractv(extr("display_name"), extr("suite_resource_path"), extr("source_file"), extr("line_number")) \
		.contains_exactly_in_any_order([
			tuple("bench_plain", path, path, 4),
			tuple("bench_two_levels", path, path, 8),
			tuple("bench_find [size=10, factor=0.5]", path, BY_CLASS_NAME, 7),
			tuple("bench_find [size=100, factor=0.5]", path, BY_CLASS_NAME, 7),
		])


func test_discover_unique_qualified_names() -> void:
	assert_array(_discover("discovery/ByClassNameBenchmark.gd")).extractv(extr("fully_qualified_name")).contains_exactly([
		"addons.gdUnit4.test.benchmark.resources.discovery.ByClassNameBenchmark.bench_find.bench_find [size=10, factor=0.5]",
		"addons.gdUnit4.test.benchmark.resources.discovery.ByClassNameBenchmark.bench_find.bench_find [size=100, factor=0.5]",
		"addons.gdUnit4.test.benchmark.resources.discovery.ByClassNameBenchmark.bench_plain",
	])


func test_discover_marks_benchmark_cases() -> void:
	for benchmark_case in _discover("discovery/ByClassNameBenchmark.gd"):
		assert_dict(benchmark_case.metadata).is_equal({ "benchmark": true })


func test_discover_with_invalid_parameters() -> void:
	assert_array(_discover("ParameterBenchmark.gd")).extractv(extr("display_name")).contains([
		"bench_no_dictionary", "bench_empty_list", "bench_wrong_value [size=10]", "bench_wrong_value [size=ten]", "bench_wrong_value [size=2.5]",
	])


func test_discover_abstract_suite() -> void:
	assert_array(_discover("discovery/AbstractBenchmark.gd")).is_empty()
	assert_array(_discover("discovery/ExtendsAbstractBenchmark.gd")).extractv(extr("display_name")).contains_exactly(["bench_shared"])


func test_discover_without_benchmarks() -> void:
	assert_array(GdUnitBenchmarkScanner.discover(GdUnitBenchmarkSuite)).is_empty()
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


func _discover(file_name: String) -> Array[GdUnitTestCase]:
	return GdUnitBenchmarkScanner.discover(_load(file_name))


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

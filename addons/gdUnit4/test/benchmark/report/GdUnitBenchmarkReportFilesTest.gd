class_name GdUnitBenchmarkReportFilesTest
extends GdUnitTestSuite

const Helper := preload("res://addons/gdUnit4/test/benchmark/result/GdUnitBenchmarkTestHelper.gd")
const FILES := [".gdignore", "report.csv", "report.html", "report.md", "results.json"]

var _base_path := ""


func before_test() -> void:
	_base_path = create_temp_dir("benchmark_reports").path_join("reports")


func after_test() -> void:
	clean_temp_dir()


func test_write_files() -> void:
	var report_path := _write(20)

	assert_str(report_path).is_equal(_base_path.path_join("benchmark_1"))
	var dir := DirAccess.open(report_path)
	dir.include_hidden = true
	assert_array(dir.get_files()).contains_exactly_in_any_order(FILES)
	assert_str(FileAccess.get_file_as_string(report_path.path_join("report.md"))).starts_with("# Benchmark report")
	assert_str(FileAccess.get_file_as_string(report_path.path_join("report.html"))).starts_with("<!DOCTYPE html>")
	assert_str(FileAccess.get_file_as_string(report_path.path_join("report.csv"))).starts_with("suite,benchmark,")
	assert_str(FileAccess.get_file_as_string(report_path.path_join("results.json"))).starts_with("{")


func test_reports_count_up() -> void:
	assert_int(GdUnitBenchmarkReportFiles.last_index(_base_path)).is_equal(0)

	for index in 3:
		assert_str(_write(20).get_file()).is_equal("benchmark_%d" % (index + 1))

	assert_int(GdUnitBenchmarkReportFiles.last_index(_base_path)).is_equal(3)


@warning_ignore("unused_parameter")
func test_report_history(max_reports: int, reports: Array, test_parameters := [
	[1, ["benchmark_12"]],
	[3, ["benchmark_10", "benchmark_11", "benchmark_12"]],
	[20, ["benchmark_2", "benchmark_9", "benchmark_10", "benchmark_11", "benchmark_12"]],
]) -> void:
	for index: int in [2, 9, 10, 11]:
		_make_dir("benchmark_%d" % index)

	_write(max_reports)

	assert_array(DirAccess.get_directories_at(_base_path)).contains_exactly_in_any_order(reports)


func test_other_folders_are_kept() -> void:
	for dir_name: String in ["report_1", "benchmark_data", "benchmark_", "benchmark_1_copy"]:
		_make_dir(dir_name)

	for i in 3:
		_write(1)

	assert_array(DirAccess.get_directories_at(_base_path)) \
		.contains_exactly_in_any_order(["report_1", "benchmark_data", "benchmark_", "benchmark_1_copy", "benchmark_3"])


func test_folder_can_not_be_created() -> void:
	var file := FileAccess.open(_base_path, FileAccess.WRITE)
	file.close()

	assert_error(func() -> void: assert_str(_write(20)).is_empty()) \
		.is_push_error("Can't create the benchmark report folder '%s/benchmark_1': Can't create" % _base_path)


func _make_dir(dir_name: String) -> void:
	assert_int(DirAccess.make_dir_recursive_absolute(_base_path.path_join(dir_name))).is_equal(OK)


func _write(max_reports: int) -> String:
	return GdUnitBenchmarkReportFiles.write(Helper.report([[Helper.result("bench_find", {}, [120.0])]]), _base_path, max_reports)

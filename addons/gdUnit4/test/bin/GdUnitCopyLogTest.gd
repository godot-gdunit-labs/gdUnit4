class_name GdUnitCopyLogTest
extends GdUnitTestSuite

const CopyLog := preload("res://addons/gdUnit4/bin/GdUnitCopyLog.gd")
const LOG_FILE := "godot_report_log.html"

var _report_dir := ""


func before_test() -> void:
	_report_dir = create_temp_dir("copy_log/reports")
	for report: String in ["report_1", "report_2", "benchmark_2", "benchmark_10"]:
		assert_int(DirAccess.make_dir_recursive_absolute(_report_dir.path_join(report))).is_equal(OK)
	for report: String in ["report_1", "report_2"]:
		_store(_report_dir.path_join(report).path_join("index.html"), "<a href='${log_report}'>${godot_log_file}</a>")
	var log_path := create_temp_dir("copy_log/logs").path_join("godot.log")
	_store(log_path, "the log content")
	GdUnitSettings.set_log_path(log_path)


func after_test() -> void:
	clean_temp_dir()


func test_test_run_logs_into_latest_test_report() -> void:
	_copy_log(["-a", "res://test", "-rd", _report_dir])

	assert_array(_logs()).contains_exactly(["report_2"])
	assert_str(_read("report_2".path_join(LOG_FILE))).contains("the log content")
	assert_str(_read("report_2/index.html")).contains("report_2/" + LOG_FILE).contains("copy_log/logs/godot.log").not_contains("${")
	assert_str(_read("report_1/index.html")).contains("${log_report}")


func test_benchmark_run_logs_into_latest_benchmark_report() -> void:
	_copy_log([GdUnitBenchmarkCIRunner.OPTION, "-a", "res://test", "-rd", _report_dir])

	assert_array(_logs()).contains_exactly(["benchmark_10"])
	assert_str(_read("benchmark_10".path_join(LOG_FILE))).contains("the log content")


func test_log_disabled() -> void:
	ProjectSettings.set_setting(GdUnitSettings.STDOUT_ENABLE_TO_FILE, false)

	_copy_log([GdUnitBenchmarkCIRunner.OPTION, "-rd", _report_dir])

	assert_str(_read("benchmark_10".path_join(LOG_FILE))).contains("No logging available!")


@warning_ignore("unused_parameter")
func test_without_reports(args: Array, test_parameters := [
	[["-a", "res://test"]],
	[[GdUnitBenchmarkCIRunner.OPTION, "-a", "res://test"]],
]) -> void:
	var empty_dir := create_temp_dir("copy_log/empty")

	_copy_log(args + ["-rd", empty_dir])

	assert_array(DirAccess.get_directories_at(empty_dir)).is_empty()
	assert_array(DirAccess.get_files_at(empty_dir)).is_empty()


func _copy_log(args: PackedStringArray) -> void:
	var copy_log := CopyLog.new()
	copy_log._debug_cmd_args = PackedStringArray(["-s", "res://addons/gdUnit4/bin/GdUnitCopyLog.gd"]) + args
	assert_bool(copy_log._process(0)).is_true()
	copy_log.free()


func _logs() -> Array:
	return Array(DirAccess.get_directories_at(_report_dir)).filter(
		func(report: String) -> bool: return FileAccess.file_exists(_report_dir.path_join(report).path_join(LOG_FILE)))


func _read(file: String) -> String:
	return FileAccess.get_file_as_string(_report_dir.path_join(file))


func _store(path: String, content: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(content)
	file.close()

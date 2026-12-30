class_name GdUnitBenchmarkReportFiles
extends RefCounted
## The report files of a benchmark run in numbered folders.

const DIR_PREFIX := "benchmark_"


## Writes the report files into the next folder below [param base_path] and deletes the oldest folders above [param max_reports].[br]
## Returns the path of the folder, empty if it can't be created.
static func write(report: GdUnitBenchmarkTextReport, base_path: String, max_reports: int) -> String:
	var index := last_index(base_path) + 1
	var report_path := path_of(base_path, index)
	var error := DirAccess.make_dir_recursive_absolute(report_path)
	if error != OK:
		push_error("Can't create the benchmark report folder '%s': %s" % [report_path, error_string(error)])
		return ""
	# Godot would import the CSV file as a translation
	_write_file(report_path.path_join(".gdignore"), func(_file: FileAccess) -> void: pass)
	_write_file(report_path.path_join("report.md"), GdUnitBenchmarkMarkdownWriter.write.bind(report))
	_write_file(report_path.path_join("report.html"), GdUnitBenchmarkHtmlWriter.write.bind(report))
	_write_file(report_path.path_join("report.csv"), GdUnitBenchmarkCsvWriter.write.bind(report))
	_write_file(report_path.path_join("results.json"), GdUnitBenchmarkJsonWriter.write.bind(report))
	for old_index in _indices(base_path):
		if old_index <= index - max_reports:
			GdUnitFileAccess.delete_directory(path_of(base_path, old_index))
	return report_path


## The index of the latest report folder, [code]0[/code] without one.
static func last_index(base_path: String) -> int:
	var indices := _indices(base_path)
	return 0 if indices.is_empty() else indices.max()


static func path_of(base_path: String, index: int) -> String:
	return base_path.path_join("%s%d" % [DIR_PREFIX, index])


# only numbered folders, a folder like 'benchmark_data' is not a report
static func _indices(base_path: String) -> Array[int]:
	var indices: Array[int] = []
	if not DirAccess.dir_exists_absolute(base_path):
		return indices
	for dir_name in DirAccess.get_directories_at(base_path):
		var index := dir_name.trim_prefix(DIR_PREFIX)
		if dir_name.begins_with(DIR_PREFIX) and index.is_valid_int():
			indices.append(index.to_int())
	return indices


static func _write_file(path: String, writer: Callable) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Can't write the benchmark report '%s': %s" % [path, error_string(FileAccess.get_open_error())])
		return
	writer.call(file)

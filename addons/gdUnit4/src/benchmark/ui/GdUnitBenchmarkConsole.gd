@tool
class_name GdUnitBenchmarkConsole
extends Control
## Shows the text report of the last benchmark run, the tables grow with every result.

var _report: GdUnitBenchmarkTextReport
var _suite_results: Array[GdUnitBenchmarkResult] = []

@onready var _output: RichTextLabel = %output


func _ready() -> void:
	GdUnitFonts.init_fonts(_output)
	_output.add_theme_font_override("normal_font", _output.get_theme_font("output_source", "EditorFonts"))
	GdUnitBenchmarkSignals.instance().benchmark_event.connect(_on_benchmark_event)


func _on_benchmark_event(event: GdUnitBenchmarkEvent) -> void:
	match event.type:
		GdUnitBenchmarkEvent.Type.SESSION_START:
			_report = GdUnitBenchmarkTextReport.new(event.environment, [])
			_output.scroll_following = true
			_output.text = _report.results_text()
		GdUnitBenchmarkEvent.Type.SUITE_BEFORE:
			_suite_results = []
		GdUnitBenchmarkEvent.Type.BENCHMARK_AFTER when _report != null:
			_add_result(event.result)
			_output.text = _report.results_text()
		GdUnitBenchmarkEvent.Type.SESSION_CLOSE when _report != null:
			_output.scroll_following = false
			_output.text = _report.to_text()
			_output.scroll_to_line(_last_table_line())
			_report = null
			_suite_results = []


func _add_result(result: GdUnitBenchmarkResult) -> void:
	if not _suite_results.is_empty():
		_report.tables.pop_back()
	_suite_results.append(result)
	_report.tables.append(GdUnitBenchmarkTable.new(_suite_results))


func _last_table_line() -> int:
	if _report.tables.is_empty():
		return 0
	return _report.results_text().count("\n") - _report.tables[-1].to_text().count("\n") - 1

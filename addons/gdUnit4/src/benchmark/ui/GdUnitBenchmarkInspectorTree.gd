@tool
class_name GdUnitBenchmarkInspectorTree
extends RefCounted
## Shows the states and results of benchmarks on the items of the inspector tree.
## They are kept apart from the test states, so a benchmark never counts as a test result.

const STATE := GdUnitInspectorTreeConstants.STATE
const META_STATE := "gdunit_benchmark_state"
const META_RESULT := "gdunit_benchmark_result"
const RESULT_STATES: Dictionary[GdUnitBenchmarkResult.State, STATE] = {
	GdUnitBenchmarkResult.State.MEASURED: STATE.SUCCESS,
	GdUnitBenchmarkResult.State.FAILED: STATE.ERROR,
	GdUnitBenchmarkResult.State.SKIPPED: STATE.SKIPPED,
}

var _icons: Dictionary[STATE, Texture2D] = {}


func set_initial(item: TreeItem) -> void:
	item.remove_meta(META_RESULT)
	_set_state(item, STATE.INITIAL)


func set_running(item: TreeItem) -> void:
	_set_state(item, STATE.RUNNING)
	_update_suite(item.get_parent())


func set_result(item: TreeItem, result: GdUnitBenchmarkResult) -> void:
	item.set_meta(META_RESULT, result)
	if result.state == GdUnitBenchmarkResult.State.SKIPPED:
		_set_text(item, "(skipped)")
	_set_state(item, RESULT_STATES[result.state])
	_update_suite(item.get_parent())


## Marks a benchmark that got no result until the end of the run.
func abort_running(item: TreeItem) -> void:
	if get_state(item) != STATE.RUNNING:
		return
	_set_text(item, "(aborted)")
	_set_state(item, STATE.ABORDED)
	_update_suite(item.get_parent())


static func get_state(item: TreeItem) -> STATE:
	return item.get_meta(META_STATE, STATE.INITIAL)


## The timings and hints of a benchmark, empty without a result.
static func reports_of(item: TreeItem) -> Array[GdUnitReport]:
	if not item.has_meta(META_RESULT):
		return []
	var result: GdUnitBenchmarkResult = item.get_meta(META_RESULT)
	var table := GdUnitBenchmarkTable.new(_results_of(item.get_parent()))
	table.unit = GdUnitBenchmarkTable.unit_of(result.statistics().mean)
	var sections := PackedStringArray(["[b]%s[/b]" % _colored(result.display_name, GdUnitEditorColorTheme.function_definition_color)])
	if result.state == GdUnitBenchmarkResult.State.MEASURED:
		@warning_ignore("return_value_discarded")
		sections.append(_timings(table, result))
	for title in GdUnitBenchmarkTextReport.RESULT_HINTS:
		var hints := GdUnitBenchmarkTextReport.hints_of(title, table, result)
		if not hints.is_empty():
			var color := GdUnitEditorColorTheme.state_error if title == GdUnitBenchmarkTextReport.ERRORS else GdUnitEditorColorTheme.state_warning
			@warning_ignore("return_value_discarded")
			sections.append("%s\n[indent]%s[/indent]" % [_colored(title, color), _escape("\n".join(hints))])
	return [GdUnitReport.new().create(GdUnitReport.SUCCESS, -1, "\n\n".join(sections))]


static func _timings(table: GdUnitBenchmarkTable, result: GdUnitBenchmarkResult) -> String:
	var columns := table.columns()
	var cells := table.row(result)
	var rows := PackedStringArray()
	for index in columns.size():
		if table.is_value_column(index):
			@warning_ignore("return_value_discarded")
			rows.append("[cell padding=0,0,24,0][hint=\"%s\"]%s[/hint][/cell][cell][right]%s[/right][/cell]" % [
				GdUnitBenchmarkTextReport.COLUMN_LEGENDS[columns[index]], columns[index], _colored(cells[index], GdUnitEditorColorTheme.value_color)])
	return "[table=2]%s[/table]" % "".join(rows)


static func _colored(text: String, color: Color) -> String:
	return "[color=#%s]%s[/color]" % [color.to_html(), _escape(text)]


static func _escape(text: String) -> String:
	return text.replace("[", "[lb]")


func _update_suite(suite: TreeItem) -> void:
	var suite_state := STATE.INITIAL
	for item in suite.get_children():
		var state := get_state(item)
		if state == STATE.RUNNING:
			suite_state = state
			break
		if state > suite_state:
			suite_state = state
	_set_state(suite, suite_state)


func _set_text(item: TreeItem, text: String) -> void:
	item.set_text(1, text)
	item.set_text_alignment(1, HORIZONTAL_ALIGNMENT_RIGHT)


func _set_state(item: TreeItem, state: STATE) -> void:
	item.set_meta(META_STATE, state)
	item.set_icon(0, _icon_of(state))
	item.set_custom_color(0, _color_of(state))
	item.set_custom_color(1, _color_of(state))


func _icon_of(state: STATE) -> Texture2D:
	if state == STATE.RUNNING:
		return GdUnitUiTools.get_state_icon(state)
	if not _icons.has(state):
		_icons[state] = GdUnitUiTools.get_icon("Timer", _color_of(state))
	return _icons[state]


static func _color_of(state: STATE) -> Color:
	match state:
		STATE.RUNNING, STATE.SUCCESS:
			return GdUnitEditorColorTheme.state_success
		STATE.SKIPPED:
			return GdUnitEditorColorTheme.state_skipped
		STATE.ERROR, STATE.ABORDED:
			return GdUnitEditorColorTheme.state_error
	return GdUnitEditorColorTheme.state_initial


static func _results_of(suite: TreeItem) -> Array[GdUnitBenchmarkResult]:
	var results: Array[GdUnitBenchmarkResult] = []
	for item in suite.get_children():
		if item.has_meta(META_RESULT):
			results.append(item.get_meta(META_RESULT))
	return results

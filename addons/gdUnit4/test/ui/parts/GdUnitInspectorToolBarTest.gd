class_name GdUnitInspectorToolBarTest
extends GdUnitTestSuite

const GdUnitInspectorTreeMainPanel := preload("res://addons/gdUnit4/src/ui/parts/GdUnitInspectorTreeMainPanel.gd")
const GdUnitInspectorToolBar := preload("res://addons/gdUnit4/src/ui/parts/GdUnitInspectorToolBar.gd")
const SUITE := "res://dir_a/ArrayTest.gd"
const BENCHMARK_SUITE := "res://dir_a/ArrayBenchmark.gd"

var _panel: Control
var _inspector: GdUnitInspectorTreeMainPanel
var _tool_bar: GdUnitInspectorToolBar
var _handler: GdUnitCommandHandler
var _editor_handler: Variant


func before_test() -> void:
	# the tool bar uses the handler of the editor
	_editor_handler = Engine.get_meta("GdUnitCommandHandler") if Engine.has_meta("GdUnitCommandHandler") else null
	_handler = GdUnitCommandHandler.new()
	Engine.set_meta("GdUnitCommandHandler", _handler)

	_panel = Control.new()
	var header := Control.new()
	_panel.add_child(header)
	_tool_bar = (load("res://addons/gdUnit4/src/ui/parts/GdUnitInspectorToolBar.tscn") as PackedScene).instantiate()
	header.add_child(_tool_bar)
	_inspector = (load("res://addons/gdUnit4/src/ui/parts/GdUnitInspectorTreeMainPanel.tscn") as PackedScene).instantiate()
	_inspector.disable_test_recovery()
	_panel.add_child(_inspector)
	add_child(_panel)

	_inspector.on_test_case_discover_added(GdUnitTestCase.from(SUITE, SUITE, 5, "test_foo"))
	var benchmark_case := GdUnitTestCase.from(BENCHMARK_SUITE, BENCHMARK_SUITE, 5, "bench_find")
	benchmark_case.metadata = { GdUnitBenchmarkScanner.METADATA_BENCHMARK: true }
	_inspector.on_test_case_discover_added(benchmark_case)


func after_test() -> void:
	_inspector.cleanup_tree()
	_panel.free()
	_handler.free()
	Engine.remove_meta("GdUnitCommandHandler")
	if _editor_handler != null:
		Engine.set_meta("GdUnitCommandHandler", _editor_handler)
	# the tree items are freed deferred
	await await_idle_frame()


func test_run_buttons_by_selection() -> void:
	assert_array(_disabled_run_buttons()).is_equal([true, true])

	_select("ArrayTest")
	assert_array(_disabled_run_buttons()).is_equal([false, false])

	_select("ArrayBenchmark")
	assert_array(_disabled_run_buttons()).is_equal([false, true])


func test_run_buttons_during_a_benchmark_run() -> void:
	_select("ArrayBenchmark")

	GdUnitBenchmarkSignals.instance().benchmark_event.emit(GdUnitBenchmarkEvent.session_start(null))
	assert_array(_disabled_run_buttons()).is_equal([true, true])

	GdUnitBenchmarkSignals.instance().benchmark_event.emit(GdUnitBenchmarkEvent.session_close())
	assert_array(_disabled_run_buttons()).is_equal([false, true])


func _select(suite_name: String) -> void:
	var folder := _inspector._tree_root.get_child(0)
	_inspector._find_tree_item(folder, suite_name).select(0)
	_inspector._on_tree_item_selected()


func _disabled_run_buttons() -> Array[bool]:
	return [_tool_bar._button_run.disabled, _tool_bar._button_run_debug.disabled]

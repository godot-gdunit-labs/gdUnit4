class_name GdUnitBenchmarkInspectorTreeTest
extends GdUnitTestSuite

const GdUnitInspectorTreeMainPanel := preload("res://addons/gdUnit4/src/ui/parts/GdUnitInspectorTreeMainPanel.gd")
const GdUnitInspectorToolBar := preload("res://addons/gdUnit4/src/ui/parts/GdUnitInspectorToolBar.gd")
const Helper := preload("res://addons/gdUnit4/test/benchmark/result/GdUnitBenchmarkTestHelper.gd")
const STATE := GdUnitInspectorTreeConstants.STATE
const TREE := GdUnitInspectorTreeConstants.TreeViewMode.TREE
const FLAT := GdUnitInspectorTreeConstants.TreeViewMode.FLAT
const TEST_SUITE := "res://dir_a/dir_b/ArrayTest.gd"
const BENCHMARK_SUITE := "res://dir_a/dir_b/ArrayBenchmark.gd"
const OTHER_BENCHMARK_SUITE := "res://dir_c/StringBenchmark.gd"

var _inspector: GdUnitInspectorTreeMainPanel
var _test_foo := GdUnitTestCase.from(TEST_SUITE, TEST_SUITE, 5, "test_foo")
var _test_bar := GdUnitTestCase.from(TEST_SUITE, TEST_SUITE, 9, "test_bar")
var _find_10 := _benchmark_case(BENCHMARK_SUITE, "bench_find", 0, "bench_find [size=10]")
var _find_1000 := _benchmark_case(BENCHMARK_SUITE, "bench_find", 1, "bench_find [size=1000]")
var _sort := _benchmark_case(BENCHMARK_SUITE, "bench_sort", -1, "bench_sort")
var _split := _benchmark_case(OTHER_BENCHMARK_SUITE, "bench_split", -1, "bench_split")


func before_test() -> void:
	_inspector = (load("res://addons/gdUnit4/src/ui/parts/GdUnitInspectorTreeMainPanel.tscn") as PackedScene).instantiate()
	_inspector.disable_test_recovery()
	add_child(_inspector)


func after_test() -> void:
	_inspector.cleanup_tree()
	_inspector.free()
	# the tree items are freed deferred
	await await_idle_frame()


#region discovery
func test_discovered_items(view_mode: GdUnitInspectorTreeConstants.TreeViewMode, expected: Array, _test_parameters := [
	[TREE, [
		"(0/2) dir_a",
		"  (0/2) dir_b",
		"    (0/2) ArrayTest",
		"      test_foo",
		"      test_bar",
		"    ArrayBenchmark",
		"      bench_find [size=10]",
		"      bench_find [size=1000]",
		"      bench_sort",
		"dir_c",
		"  StringBenchmark",
		"    bench_split",
	]],
	[FLAT, [
		"(0/2) dir_a/dir_b",
		"  (0/2) ArrayTest",
		"    test_foo",
		"    test_bar",
		"  ArrayBenchmark",
		"    bench_find [size=10]",
		"    bench_find [size=1000]",
		"    bench_sort",
		"dir_c",
		"  StringBenchmark",
		"    bench_split",
	]],
]) -> void:
	_discover(view_mode)

	assert_array(_items()).is_equal(expected)


func test_change_the_view_mode() -> void:
	_discover(TREE)
	var tree_items := _items()
	_discover(FLAT)
	var flat_items := _items()

	_inspector.restructure_tree(_inspector._tree_root, TREE)
	assert_array(_items()).contains_exactly_in_any_order(tree_items)
	_inspector.restructure_tree(_inspector._tree_root, FLAT)
	assert_array(_items()).contains_exactly_in_any_order(flat_items)


func test_combinations_with_equal_names(view_mode: GdUnitInspectorTreeConstants.TreeViewMode, _test_parameters := [[TREE], [FLAT]]) -> void:
	_inspector._current_tree_view_mode = view_mode
	_inspector.init_tree()
	for index in 2:
		_inspector.on_test_case_discover_added(_benchmark_case(BENCHMARK_SUITE, "bench_find", index, "bench_find [value=<RefCounted>]"))

	assert_array(_inspector.collect_test_cases(_inspector._tree_root)).has_size(2)


func test_delete_a_benchmark() -> void:
	_discover(TREE)

	_inspector.on_test_case_discover_deleted(_find_10)

	assert_array(_items())\
		.not_contains(["      bench_find [size=10]"])\
		.contains(["    ArrayBenchmark", "      bench_sort", "(0/2) dir_a"])
#endregion


#region selection
func test_collect_test_cases() -> void:
	_discover(TREE)

	assert_array(_inspector.collect_test_cases(_item(_find_10))).contains_exactly([_find_10])
	assert_array(_inspector.collect_test_cases(_item(_find_10).get_parent())).contains_exactly([_find_10, _find_1000, _sort])
	assert_array(_inspector.collect_test_cases(_item(_find_10).get_parent().get_parent()))\
		.contains_exactly_in_any_order([_test_foo, _test_bar, _find_10, _find_1000, _sort])


func test_context_menu_commands() -> void:
	_discover(TREE)
	var menu := _inspector._context_menu

	menu.update_test_items(_inspector.is_benchmark_item(_item(_sort)))
	assert_array(_disabled_run_items(menu)).is_equal([false, true, true])

	menu.update_test_items(_inspector.is_benchmark_item(_item(_sort).get_parent()))
	assert_array(_disabled_run_items(menu)).is_equal([false, true, true])

	menu.update_test_items(_inspector.is_benchmark_item(_item(_test_foo)))
	assert_array(_disabled_run_items(menu)).is_equal([false, false, false])

	menu.disable_items()
	menu.update_test_items(_inspector.is_benchmark_item(_item(_test_foo)))
	assert_array(_disabled_run_items(menu)).is_equal([true, true, true])
#endregion


#region run
func test_run() -> void:
	_discover(TREE)
	var suite := _item(_find_10).get_parent()

	_emit(GdUnitBenchmarkEvent.session_start(Helper.environment()))
	_emit(GdUnitBenchmarkEvent.benchmark_before(BENCHMARK_SUITE, _find_10.guid))
	assert_array(_states([_find_10, _find_1000, _sort])).is_equal([STATE.RUNNING, STATE.INITIAL, STATE.INITIAL])
	assert_int(GdUnitBenchmarkInspectorTree.get_state(suite)).is_equal(STATE.RUNNING)
	assert_bool(suite.collapsed).is_false()

	_emit(GdUnitBenchmarkEvent.benchmark_after(BENCHMARK_SUITE, _find_10.guid, Helper.result("bench_find", { "size": 10 }, [118.0, 120.0, 122.0]), 1200))

	_emit(GdUnitBenchmarkEvent.benchmark_before(BENCHMARK_SUITE, _find_1000.guid))
	_emit(GdUnitBenchmarkEvent.benchmark_after(BENCHMARK_SUITE, _find_1000.guid, Helper.skipped("bench_find", { "size": 1000 }, "too slow")))
	assert_int(GdUnitBenchmarkInspectorTree.get_state(suite)).is_equal(STATE.SUCCESS)

	_emit(GdUnitBenchmarkEvent.benchmark_before(BENCHMARK_SUITE, _sort.guid))
	_emit(GdUnitBenchmarkEvent.benchmark_after(BENCHMARK_SUITE, _sort.guid, Helper.failed("bench_sort", {}, "error in setup"), 300))
	_emit(GdUnitBenchmarkEvent.benchmark_before(OTHER_BENCHMARK_SUITE, _split.guid))
	_emit(GdUnitBenchmarkEvent.session_close())

	assert_array(_states([_find_10, _find_1000, _sort, _split])).is_equal([STATE.SUCCESS, STATE.SKIPPED, STATE.ERROR, STATE.ABORDED])
	assert_array(_times([_find_10, _find_1000, _sort, _split])).is_equal(["1s 200ms", "(skipped)", "300ms", "(aborted)"])
	assert_int(GdUnitBenchmarkInspectorTree.get_state(suite)).is_equal(STATE.ERROR)
	assert_int(GdUnitBenchmarkInspectorTree.get_state(_item(_split).get_parent())).is_equal(STATE.ABORDED)
	assert_bool(_inspector.is_processing()).is_false()


func test_total_run_time() -> void:
	_discover(TREE)
	var result: GdUnitBenchmarkResult = Helper.result("bench_find", { "size": 10 }, [118.0, 120.0, 122.0])
	var suite := _item(_find_10).get_parent()

	_emit(GdUnitBenchmarkEvent.session_start(Helper.environment()))
	_emit(GdUnitBenchmarkEvent.benchmark_after(BENCHMARK_SUITE, _find_10.guid, result, 1200))
	_emit(GdUnitBenchmarkEvent.benchmark_after(BENCHMARK_SUITE, _sort.guid, Helper.failed("bench_sort", {}, "error in setup"), 300))
	assert_array(_times([_find_10, _find_1000, _sort])).is_equal(["1s 200ms", "", "300ms"])
	assert_str(suite.get_text(1)).is_equal("1s 500ms")
	assert_str(suite.get_parent().get_text(1)).is_equal("1s 500ms")

	# the next run sums up its own benchmarks only
	_emit(GdUnitBenchmarkEvent.session_start(Helper.environment()))
	assert_str(suite.get_text(1)).is_empty()
	assert_str(suite.get_parent().get_text(1)).is_empty()
	_emit(GdUnitBenchmarkEvent.benchmark_after(BENCHMARK_SUITE, _sort.guid, result, 400))
	assert_array(_times([_find_10, _find_1000, _sort])).is_equal(["", "", "400ms"])
	assert_str(suite.get_text(1)).is_equal("400ms")


func test_total_run_time_is_not_cut_off() -> void:
	_discover(TREE)
	_emit(GdUnitBenchmarkEvent.benchmark_before(BENCHMARK_SUITE, _sort.guid))
	_emit(GdUnitBenchmarkEvent.benchmark_after(BENCHMARK_SUITE, _sort.guid, Helper.result("bench_sort", {}, [120.0]), 3_723_004))
	await await_idle_frame()

	var tree := _inspector._tree
	assert_str(_item(_sort).get_text(1)).is_equal("1h 2min 3s 4ms")
	var text_width := tree.get_theme_font("font").get_string_size("1h 2min 3s 4ms", HORIZONTAL_ALIGNMENT_LEFT, -1, tree.get_theme_font_size("font_size")).x
	assert_int(tree.get_column_width(1)).is_greater(int(text_width))


func test_report_of_a_benchmark() -> void:
	_discover(TREE)
	var find: GdUnitBenchmarkResult = Helper.result("bench_find", { "size": 10 }, [118.0, 120.0, 122.0], true)
	find.display_name = _find_10.display_name
	find.overhead_ns = 86.0
	# the slower benchmark is shown in its own time unit
	var sort: GdUnitBenchmarkResult = Helper.result("bench_sort", { "size": 10 }, [28_118_000.0, 28_120_000.0, 28_122_000.0])
	sort.display_name = _sort.display_name
	_emit(GdUnitBenchmarkEvent.benchmark_after(BENCHMARK_SUITE, _find_10.guid, find))
	_emit(GdUnitBenchmarkEvent.benchmark_after(BENCHMARK_SUITE, _sort.guid, sort))

	assert_str(_shown_report(_item(_find_10)))\
		.starts_with("bench_find [size=10]")\
		.contains("Mean0.120 µs")\
		.contains("Error0.0365 µs")\
		.contains("StdDev0.0020 µs")\
		.contains("Ratio1.00")\
		.contains("N1000")\
		.contains("Close to the call overhead\n\tmean below 2 × call overhead (0.086 µs)")
	assert_str(_shown_report(_item(_sort)))\
		.starts_with("bench_sort")\
		.contains("Mean28.120 ms")\
		.contains("Ratio234333.33")\
		.not_contains("Close to the call overhead")


func test_report_of_a_benchmark_without_timings() -> void:
	_discover(TREE)
	var failed: GdUnitBenchmarkResult = Helper.failed("bench_find", {}, "ArrayBenchmark.gd:12: Invalid access to index '[b]0[/b]'")
	failed.display_name = _find_10.display_name
	var skipped: GdUnitBenchmarkResult = Helper.skipped("bench_sort", {}, "too slow")
	skipped.display_name = _sort.display_name
	_emit(GdUnitBenchmarkEvent.benchmark_after(BENCHMARK_SUITE, _find_10.guid, failed))
	_emit(GdUnitBenchmarkEvent.benchmark_after(BENCHMARK_SUITE, _sort.guid, skipped))

	assert_str(_shown_report(_item(_find_10))).is_equal("bench_find [size=10]\n\nErrors\n\tArrayBenchmark.gd:12: Invalid access to index '[b]0[/b]'")
	assert_str(_shown_report(_item(_sort))).is_equal("bench_sort\n\nSkipped\n\ttoo slow")
	assert_str(_shown_report(_item(_split))).is_empty()
	assert_str(_shown_report(_item(_sort).get_parent())).is_empty()


func test_benchmark_run_keeps_the_test_results() -> void:
	_discover(TREE)
	_run_tests()
	var counters := []
	_inspector.test_counters_changed.connect(func(index: int, _total: int, _state: STATE) -> void: counters.append(index))
	_emit(GdUnitBenchmarkEvent.session_start(Helper.environment()))
	_emit(GdUnitBenchmarkEvent.benchmark_before(BENCHMARK_SUITE, _sort.guid))
	_emit(GdUnitBenchmarkEvent.benchmark_after(BENCHMARK_SUITE, _sort.guid, Helper.failed("bench_sort", {}, "error in setup")))
	_emit(GdUnitBenchmarkEvent.session_close())

	assert_array(_items()).contains(["(2/2) dir_a", "  (2/2) dir_b", "    (2/2) ArrayTest", "    ArrayBenchmark", "dir_c"])
	assert_bool(_inspector.is_state_success(_item(_test_foo))).is_true()
	assert_object(_inspector._on_select_next_item_by_state(STATE.ERROR)).is_null()
	assert_array(counters).is_empty()


func test_test_run_keeps_the_benchmark_results() -> void:
	_discover(TREE)
	_emit(GdUnitBenchmarkEvent.session_start(Helper.environment()))
	_emit(GdUnitBenchmarkEvent.benchmark_after(BENCHMARK_SUITE, _find_10.guid, Helper.result("bench_find", { "size": 10 }, [118.0, 120.0]), 1200))
	_emit(GdUnitBenchmarkEvent.benchmark_after(OTHER_BENCHMARK_SUITE, _split.guid, Helper.result("bench_split", {}, [118.0, 120.0]), 700))
	_emit(GdUnitBenchmarkEvent.session_close())

	_inspector.reset_tree_state(_inspector._tree_root)
	_run_tests()

	assert_array(_times([_find_10, _split])).is_equal(["1s 200ms", "700ms"])
	assert_array(_states([_find_10, _sort])).is_equal([STATE.SUCCESS, STATE.INITIAL])
	# the folder without tests
	assert_str(_item(_split).get_parent().get_parent().get_text(1)).is_equal("700ms")


func test_next_run_resets_the_results() -> void:
	_discover(TREE)
	_emit(GdUnitBenchmarkEvent.session_start(Helper.environment()))
	_emit(GdUnitBenchmarkEvent.benchmark_after(BENCHMARK_SUITE, _sort.guid, Helper.failed("bench_sort", {}, "error in setup")))
	_emit(GdUnitBenchmarkEvent.session_close())

	_emit(GdUnitBenchmarkEvent.session_start(Helper.environment()))

	assert_str(_item(_sort).get_text(1)).is_empty()
	assert_int(GdUnitBenchmarkInspectorTree.get_state(_item(_sort))).is_equal(STATE.INITIAL)
	assert_int(GdUnitBenchmarkInspectorTree.get_state(_item(_sort).get_parent())).is_equal(STATE.INITIAL)
	assert_array(GdUnitBenchmarkInspectorTree.reports_of(_item(_sort))).is_empty()
	assert_bool(_inspector.is_processing()).is_true()
#endregion


static func _benchmark_case(suite_path: String, function: String, index: int, display_name: String) -> GdUnitTestCase:
	var benchmark_case := GdUnitTestCase.from(suite_path, suite_path, 5, function, index)
	benchmark_case.display_name = display_name
	benchmark_case._build_fully_qualified_name(suite_path)
	benchmark_case.metadata = { GdUnitBenchmarkScanner.METADATA_BENCHMARK: true }
	return benchmark_case


func _discover(view_mode: GdUnitInspectorTreeConstants.TreeViewMode) -> void:
	_inspector._current_tree_view_mode = view_mode
	_inspector.init_tree()
	for test_case: GdUnitTestCase in [_test_foo, _test_bar, _find_10, _find_1000, _sort, _split]:
		_inspector.on_test_case_discover_added(test_case)


func _run_tests() -> void:
	for test_case: GdUnitTestCase in [_test_foo, _test_bar]:
		_inspector.update_test_case(GdUnitEvent.new().test_before(test_case.guid))
		_inspector.update_test_case(GdUnitEvent.new().test_after(test_case.guid, test_case.test_name))


func _emit(event: GdUnitBenchmarkEvent) -> void:
	GdUnitBenchmarkSignals.instance().benchmark_event.emit(event)


func _item(test_case: GdUnitTestCase) -> TreeItem:
	return _inspector._find_tree_item_by_id(_inspector._tree_root, test_case.guid)


func _items(parent := _inspector._tree_root, indent := "") -> Array[String]:
	var items: Array[String] = []
	for item in parent.get_children():
		items.append(indent + item.get_text(0))
		items.append_array(_items(item, indent + "  "))
	return items


func _times(test_cases: Array) -> Array:
	return test_cases.map(func(test_case: GdUnitTestCase) -> String: return _item(test_case).get_text(1))


func _states(test_cases: Array) -> Array:
	return test_cases.map(func(test_case: GdUnitTestCase) -> STATE: return GdUnitBenchmarkInspectorTree.get_state(_item(test_case)))


func _shown_report(item: TreeItem) -> String:
	item.select(0)
	_inspector._on_tree_item_selected()
	var reports := _inspector._report_panel.report_list.get_children()
	if reports.is_empty():
		return ""
	return (reports[0] as RichTextLabel).get_parsed_text()


func _disabled_run_items(menu: GdUnitInspectorContextMenu) -> Array[bool]:
	return [
		menu.is_item_disabled(GdUnitInspectorContextMenu.CONTEXT_MENU_RUN_ID),
		menu.is_item_disabled(GdUnitInspectorContextMenu.CONTEXT_MENU_DEBUG_ID),
		menu.is_item_disabled(GdUnitInspectorContextMenu.CONTEXT_MENU_RERUN_UNTIL_ID),
	]

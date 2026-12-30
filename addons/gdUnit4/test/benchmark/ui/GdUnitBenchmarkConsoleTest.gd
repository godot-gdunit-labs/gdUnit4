class_name GdUnitBenchmarkConsoleTest
extends GdUnitTestSuite

const Helper := preload("res://addons/gdUnit4/test/benchmark/result/GdUnitBenchmarkTestHelper.gd")
const SUITE_A := "res://test/benchmarks/ArrayBenchmark.gd"
const SUITE_B := "res://test/benchmarks/StringBenchmark.gd"

var _console: GdUnitBenchmarkConsole


func before_test() -> void:
	_console = auto_free((load("res://addons/gdUnit4/src/benchmark/ui/GdUnitBenchmarkConsole.tscn") as PackedScene).instantiate())
	add_child(_console)


func test_run() -> void:
	var find: GdUnitBenchmarkResult = Helper.result("bench_find", { "size": 10 }, [118.0, 120.0, 122.0], true)
	var sort: GdUnitBenchmarkResult = Helper.result("bench_sort", { "size": 10 }, [388.0, 389.0, 390.0])
	var split: GdUnitBenchmarkResult = Helper.failed("bench_split", {}, "error in setup")
	split.resource_path = SUITE_B

	_emit(GdUnitBenchmarkEvent.session_start(Helper.environment()))
	assert_str(_text()).is_equal(Helper.report([]).results_text())

	_emit(GdUnitBenchmarkEvent.suite_before(SUITE_A))
	_emit(GdUnitBenchmarkEvent.benchmark_after(SUITE_A, GdUnitGUID.new(), find))
	assert_str(_text()).is_equal(Helper.report([[find]]).results_text())

	_emit(GdUnitBenchmarkEvent.benchmark_after(SUITE_A, GdUnitGUID.new(), sort))
	assert_str(_text()).is_equal(Helper.report([[find, sort]]).results_text())

	_emit(GdUnitBenchmarkEvent.suite_after(SUITE_A))
	_emit(GdUnitBenchmarkEvent.suite_before(SUITE_B))
	_emit(GdUnitBenchmarkEvent.benchmark_after(SUITE_B, GdUnitGUID.new(), split))
	assert_str(_text()).is_equal(Helper.report([[find, sort], [split]]).results_text())\
		.not_contains("Legend")

	_emit(GdUnitBenchmarkEvent.session_close())
	assert_str(_text()).is_equal(Helper.report([[find, sort], [split]]).to_text())\
		.contains("Legend")\
		.contains("error in setup")


func test_shows_the_last_table_after_the_run() -> void:
	_console.size = Vector2(600, 60)
	var split: GdUnitBenchmarkResult = Helper.result("bench_split", {}, [118.0, 120.0])
	split.resource_path = SUITE_B

	_emit(GdUnitBenchmarkEvent.session_start(Helper.environment()))
	_emit(GdUnitBenchmarkEvent.suite_before(SUITE_A))
	_emit(GdUnitBenchmarkEvent.benchmark_after(SUITE_A, GdUnitGUID.new(), Helper.result("bench_find", {}, [118.0, 120.0])))
	_emit(GdUnitBenchmarkEvent.suite_before(SUITE_B))
	_emit(GdUnitBenchmarkEvent.benchmark_after(SUITE_B, GdUnitGUID.new(), split))
	_emit(GdUnitBenchmarkEvent.session_close())
	await await_idle_frame()

	var line := _text().split("\n").find(SUITE_B)
	assert_int(line).is_greater(0)
	assert_float(_console._output.get_v_scroll_bar().value).is_equal_approx(_console._output.get_line_offset(line), 1.0)


func test_next_run_replaces_the_last_one() -> void:
	_emit(GdUnitBenchmarkEvent.session_start(Helper.environment()))
	_emit(GdUnitBenchmarkEvent.suite_before(SUITE_A))
	_emit(GdUnitBenchmarkEvent.benchmark_after(SUITE_A, GdUnitGUID.new(), Helper.result("bench_find", {}, [118.0, 120.0])))
	_emit(GdUnitBenchmarkEvent.session_close())

	_emit(GdUnitBenchmarkEvent.session_start(Helper.environment()))

	assert_str(_text()).is_equal(Helper.report([]).results_text())


# a stopped runner may leave events in the connection
func test_results_after_the_session_are_ignored() -> void:
	_emit(GdUnitBenchmarkEvent.session_start(Helper.environment()))
	_emit(GdUnitBenchmarkEvent.session_close())
	var text := _text()

	_emit(GdUnitBenchmarkEvent.benchmark_after(SUITE_A, GdUnitGUID.new(), Helper.result("bench_find", {}, [118.0, 120.0])))
	_emit(GdUnitBenchmarkEvent.session_close())

	assert_str(_text()).is_equal(text)


func _emit(event: GdUnitBenchmarkEvent) -> void:
	GdUnitBenchmarkSignals.instance().benchmark_event.emit(event)


func _text() -> String:
	return _console._output.get_parsed_text()

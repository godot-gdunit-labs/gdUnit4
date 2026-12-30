class_name GdUnitCommandBenchmarkSessionTest
extends GdUnitTestSuite

var _command: GdUnitCommandBenchmarkSession
var _closed := 0


func before_test() -> void:
	_command = auto_free(GdUnitCommandBenchmarkSession.new())
	_closed = 0
	GdUnitBenchmarkSignals.instance().benchmark_event.connect(_count_session_close)


func after_test() -> void:
	GdUnitBenchmarkSignals.instance().benchmark_event.disconnect(_count_session_close)


func test_stopped_run_closes_the_session_once() -> void:
	_command._is_session_open = true
	_command.is_running = true

	await _command.stop()
	await _command.stop()

	assert_int(_closed).is_equal(1)
	assert_bool(_command.is_running).is_false()


func test_session_closed_by_the_runner_is_not_closed_again() -> void:
	_command._is_session_open = true
	GdUnitBenchmarkSignals.instance().benchmark_event.emit(GdUnitBenchmarkEvent.session_close())
	_command.is_running = true

	await _command.stop()

	assert_int(_closed).is_equal(1)


func test_is_session_active_without_a_runner_process() -> void:
	_command.is_running = true

	assert_bool(_command.is_session_active()).is_false()


func test_is_runner_lost_on_the_second_check() -> void:
	assert_bool(_command.is_runner_lost()).is_false()
	assert_bool(_command.is_runner_lost()).is_false()

	_command.is_running = true
	assert_bool(_command.is_runner_lost()).is_false()
	assert_bool(_command.is_runner_lost()).is_true()


# the runner process reads the cases of the editor
func test_cases_survive_the_runner_configuration() -> void:
	var path := create_temp_dir("benchmark_session").path_join("runner.cfg")
	var suite: GDScript = load("res://addons/gdUnit4/test/benchmark/resources/execution/LifecycleBenchmark.gd")
	var benchmark_cases := GdUnitBenchmarkScanner.discover(suite)
	GdUnitRunnerConfig.new().add_test_cases(benchmark_cases).save_config(path)

	var config := GdUnitRunnerConfig.new()
	config.load_config(path)
	var results := await GdUnitBenchmarkSession.new(GdUnitBenchmarkFakeClock.new(50_000)).run(config.test_cases(), create_temp_dir("benchmark_session/reports"), 1)

	assert_array(results.tables[0].results).extractv(extr("display_name")).contains_exactly(
		benchmark_cases.map(func(benchmark_case: GdUnitTestCase) -> String: return benchmark_case.display_name))


func _count_session_close(event: GdUnitBenchmarkEvent) -> void:
	if event.type == GdUnitBenchmarkEvent.Type.SESSION_CLOSE:
		_closed += 1

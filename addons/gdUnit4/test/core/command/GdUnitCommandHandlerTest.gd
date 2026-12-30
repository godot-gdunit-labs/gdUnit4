@warning_ignore_start("unsafe_method_access")
# GdUnit generated TestSuite
extends GdUnitTestSuite

var _handler: GdUnitCommandHandler
var _benchmark_session: TestBenchmarkSession


func before_test() -> void:
	_handler = GdUnitCommandHandler.new()
	_handler._benchmark_session.free()
	_benchmark_session = TestBenchmarkSession.new()
	_handler._benchmark_session = _benchmark_session


func after_test() -> void:
	_handler.free()


func test_command_shortcut() -> void:
	assert_str(_handler.command_shortcut(GdUnitCommandInspectorRunTests.ID).get_as_text()).is_equal("Alt+F5")
	assert_str(_handler.command_shortcut(GdUnitCommandInspectorDebugTests.ID).get_as_text()).is_equal("Alt+F6")
	assert_str(_handler.command_shortcut(GdUnitCommandRunTestsOverall.ID).get_as_text()).is_equal("Alt+F7")
	assert_str(_handler.command_shortcut(GdUnitCommandStopTestSession.ID).get_as_text()).is_equal("Alt+F8")
	assert_str(_handler.command_shortcut(GdUnitCommandScriptEditorRunTests.ID).get_as_text()).is_equal("Ctrl+Alt+F5")
	assert_str(_handler.command_shortcut(GdUnitCommandScriptEditorDebugTests.ID).get_as_text()).is_equal("Ctrl+Alt+F6")
	assert_str(_handler.command_shortcut(GdUnitCommandScriptEditorCreateTest.ID).get_as_text()).is_equal("Ctrl+Alt+F10")
	assert_str(_handler.command_shortcut(GdUnitCommandFileSystemRunTests.ID).get_as_text()).is_equal("Alt+Shift+F5")
	assert_str(_handler.command_shortcut(GdUnitCommandFileSystemDebugTests.ID).get_as_text()).is_equal("Alt+Shift+F6")


#region sessions
func test_commands_are_disabled_during_a_run() -> void:
	var session := _register_session()
	assert_bool(_handler.is_command_disabled(GdUnitCommandRunTestsOverall.ID)).is_false()

	await _handler.command_execute(session.id)

	for command_id: String in [
		GdUnitCommandRunTestsOverall.ID,
		GdUnitCommandInspectorRunTests.ID,
		GdUnitCommandInspectorRerunTestsUntilFailure.ID,
		GdUnitCommandFileSystemDebugTests.ID,
		GdUnitCommandScriptEditorRunTests.ID]:
		assert_bool(_handler.is_command_disabled(command_id)).append_failure_message(command_id).is_true()
	assert_bool(_handler.is_command_disabled(GdUnitCommandStopTestSession.ID)).is_false()
	assert_bool(_handler.is_command_disabled(GdUnitCommandInspectorTreeCollapse.ID)).is_false()


func test_running_session_is_not_replaced() -> void:
	var session := _register_session()
	var other_session := _register_session("Other Session")
	_handler._register_command(TestCommand.new())
	await _handler.command_execute(session.id)

	await _handler.command_execute(other_session.id)
	await _handler.command_execute(TestCommand.ID)

	assert_object(_handler._running_command).is_same(session)
	assert_int(other_session.executed).is_zero()


func test_commands_are_disabled_while_starting() -> void:
	var session := _register_session()
	session.is_delayed = true

	_handler.command_execute(session.id)
	assert_bool(session.is_running).is_false()
	assert_bool(_handler.is_command_disabled(GdUnitCommandRunTestsOverall.ID)).is_true()

	session.discovered.emit()
	assert_bool(session.is_running).is_true()
	assert_bool(_handler.is_command_disabled(GdUnitCommandRunTestsOverall.ID)).is_true()


func test_stop_while_starting() -> void:
	var session := _register_session()
	session.is_delayed = true
	session.selected_benchmarks = [_benchmark_case()]
	_handler.command_execute(session.id)

	await _handler.command_execute(GdUnitCommandStopTestSession.ID)
	session.discovered.emit()

	assert_bool(session.is_running).is_false()
	assert_bool(_handler.is_command_disabled(GdUnitCommandRunTestsOverall.ID)).is_false()
	assert_array(_benchmark_session.executed_cases).is_empty()


func test_command_without_tests_starts_no_run() -> void:
	var session := _register_session()
	session.has_tests = false

	await _handler.command_execute(session.id)

	assert_bool(_handler.is_command_disabled(GdUnitCommandRunTestsOverall.ID)).is_false()
	assert_array(_benchmark_session.executed_cases).is_empty()


func test_file_system_shortcut_without_paths() -> void:
	assert_error(func() -> void: _handler.command_execute(GdUnitCommandFileSystemRunTests.ID)).is_success()

	assert_bool(_handler.is_command_disabled(GdUnitCommandRunTestsOverall.ID)).is_false()


func test_benchmarks_only() -> void:
	var session := _register_session()
	session.has_tests = false
	session.selected_benchmarks = [_benchmark_case()]

	await _handler.command_execute(session.id)

	assert_array(_benchmark_session.executed_cases).contains_same_exactly(session.selected_benchmarks)
	assert_bool(_handler.is_command_disabled(GdUnitCommandRunTestsOverall.ID)).is_true()
	await _handler.command_execute(GdUnitCommandStopTestSession.ID)
	assert_bool(_benchmark_session.is_running).is_false()


func test_benchmarks_run_after_the_tests() -> void:
	var session := _register_session()
	session.selected_benchmarks = [_benchmark_case()]
	await _handler.command_execute(session.id)
	assert_array(_benchmark_session.executed_cases).is_empty()

	await _handler._on_event(GdUnitSessionClose.new())

	assert_bool(session.is_running).is_false()
	assert_array(_benchmark_session.executed_cases).contains_same_exactly(session.selected_benchmarks)
	assert_object(_handler._running_command).is_same(_benchmark_session)


func test_stopped_tests_run_no_benchmarks() -> void:
	var session := _register_session()
	session.selected_benchmarks = [_benchmark_case()]
	await _handler.command_execute(session.id)

	await _handler.command_execute(GdUnitCommandStopTestSession.ID)
	await _handler._on_event(GdUnitSessionClose.new())

	assert_array(_benchmark_session.executed_cases).is_empty()


func test_failed_command_runs_no_benchmarks_of_the_last_selection() -> void:
	var session := _register_session()
	session.has_tests = false
	session.selected_benchmarks = [_benchmark_case()]
	await _handler.command_execute(session.id)
	await _handler.command_execute(GdUnitCommandStopTestSession.ID)
	_benchmark_session.executed_cases.clear()

	session.is_failing = true
	await _handler.command_execute(session.id)

	assert_array(_benchmark_session.executed_cases).is_empty()


func test_debug_runs_no_benchmarks() -> void:
	var session: TestSessionCommand = auto_free(TestSessionCommand.new(GdUnitCommandInspectorDebugTests.ID))
	session.benchmark_cases = [_benchmark_case()]

	await _handler._run_benchmarks_of(session)

	assert_array(_benchmark_session.executed_cases).is_empty()


func test_selection_without_tests_starts_no_runner() -> void:
	var session: TestSessionCommand = auto_free(TestSessionCommand.new())
	var benchmark_case := _benchmark_case()

	session.execute_selection([benchmark_case])

	assert_array(session.benchmark_cases).contains_same_exactly([benchmark_case])
	assert_bool(session.is_running).is_false()
	assert_int(session._current_runner_process_id).is_equal(-1)


func test_shortcut_runs_over_the_handler() -> void:
	# the shortcut uses the handler of the editor
	var editor_handler: Variant = Engine.get_meta("GdUnitCommandHandler") if Engine.has_meta("GdUnitCommandHandler") else null
	Engine.set_meta("GdUnitCommandHandler", _handler)
	var session := _register_session()
	add_child(session)
	var key: InputEventKey = session.shortcut.events[0]

	session._shortcut_input(key)
	assert_object(_handler._running_command).is_same(session)
	assert_int(session.executed).is_equal(1)

	session.is_running = false
	key.pressed = false
	session._shortcut_input(key)
	assert_int(session.executed).is_equal(1)

	remove_child(session)
	Engine.remove_meta("GdUnitCommandHandler")
	if editor_handler != null:
		Engine.set_meta("GdUnitCommandHandler", editor_handler)


func _register_session(command_id := "Test Session") -> TestSessionCommand:
	var command := TestSessionCommand.new(command_id)
	_handler._register_command(command)
	return command


func _benchmark_case() -> GdUnitTestCase:
	var suite: GDScript = load("res://addons/gdUnit4/test/benchmark/resources/mixed/MixedBenchmark.gd")
	return GdUnitBenchmarkScanner.discover(suite)[0]
#endregion


## actually needs to comment out, it produces a lot of leaked instances
func _test_check_test_run_stopped_manually() -> void:
	var inspector: GdUnitCommandHandler = mock(GdUnitCommandHandler, CALL_REAL_FUNC)

	# simulate no test is running
	do_return(false).on(inspector).is_test_running_but_stop_pressed()
	inspector.check_test_run_stopped_manually()
	verify(inspector, 0).cmd_stop(any_int())

	# simulate the test runner was manually stopped by the editor
	do_return(true).on(inspector).is_test_running_but_stop_pressed()
	inspector.check_test_run_stopped_manually()
	verify(inspector, 1).cmd_stop()


class TestCommand extends GdUnitBaseCommand:
	const ID := "Test Command"

	func _init() -> void:
		super(ID)

	func execute(..._parameters: Array) -> void:
		pass

	func _do_stop() -> void:
		pass


class TestSessionCommand extends GdUnitCommandTestSession:
	signal discovered

	var is_delayed := false
	var has_tests := true
	var is_failing := false
	var selected_benchmarks: Array[GdUnitTestCase] = []
	var executed := 0

	func _init(command_id := "Test Session") -> void:
		super(command_id, GdUnitShortcut.ShortCut.RUN_TESTCASE)

	func is_session_active() -> bool:
		return is_running

	func execute(..._parameters: Array) -> void:
		executed += 1
		if is_delayed:
			await discovered
		if is_failing:
			return
		benchmark_cases = selected_benchmarks
		is_running = has_tests

	func execute_selection(selection: Array[GdUnitTestCase]) -> void:
		super.execute(selection, false)

	func _do_stop() -> void:
		pass


class TestBenchmarkSession extends GdUnitCommandBenchmarkSession:
	var executed_cases: Array[GdUnitTestCase] = []

	func is_session_active() -> bool:
		return is_running

	func execute(...parameters: Array) -> void:
		is_running = true
		executed_cases = parameters[0]

	func _do_stop() -> void:
		pass

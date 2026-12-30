class_name GdUnitCommandBenchmarkSession
extends GdUnitBaseCommand
## Runs the benchmarks selected in the editor in an own process.

const RUNNER_SCENE := "res://addons/gdUnit4/src/benchmark/runners/GdUnitBenchmarkRunner.tscn"

var _process_id := -1
var _is_session_open := false
var _is_runner_ended := false


func _init() -> void:
	super("Run Benchmarks")
	GdUnitBenchmarkSignals.instance().benchmark_event.connect(_on_benchmark_event)


func is_session_active() -> bool:
	return is_running and OS.is_process_running(_process_id)


## Whether the runner ended without closing the session, e.g. by a crash.[br]
## True on the second check, its last events may still be on the way on the first one.
func is_runner_lost() -> bool:
	var was_runner_ended := _is_runner_ended
	_is_runner_ended = is_running and not OS.is_process_running(_process_id)
	return was_runner_ended and _is_runner_ended


func execute(...parameters: Array) -> void:
	GdUnitScriptEditorControls.save_all_open_script()
	var benchmark_cases: Array[GdUnitTestCase] = parameters[0]
	var server_port: int = Engine.get_meta("gdunit_server_port")
	var result := GdUnitRunnerConfig.new() \
		.set_server_port(server_port) \
		.add_test_cases(benchmark_cases) \
		.save_config(GdUnitBenchmarkSession.CONFIG_FILE)
	if result.is_error():
		push_error(result.error_message())
		return
	is_running = true
	_is_session_open = true
	_is_runner_ended = false
	_process_id = OS.create_process(OS.get_executable_path(), ["--no-window", "--path", ProjectSettings.globalize_path("res://"), RUNNER_SCENE])


func _do_stop() -> void:
	# the next run may start during the wait
	var process_id := _process_id
	_process_id = -1
	if _is_session_open:
		_kill(process_id)
		GdUnitBenchmarkSignals.instance().benchmark_event.emit(GdUnitBenchmarkEvent.session_close())
		return
	# a runner that closed the session ends by itself
	await (Engine.get_main_loop() as SceneTree).create_timer(.5).timeout
	_kill(process_id)


static func _kill(process_id: int) -> void:
	if process_id == -1 or not OS.is_process_running(process_id):
		return
	var error := OS.kill(process_id)
	if error != OK:
		push_error("Failed to stop the GdUnit4 benchmark runner (pid: %d): %s" % [process_id, error_string(error)])


func _on_benchmark_event(event: GdUnitBenchmarkEvent) -> void:
	if event.type != GdUnitBenchmarkEvent.Type.SESSION_CLOSE:
		return
	_is_session_open = false
	if is_running:
		GdUnitCommandHandler.instance().command_execute(GdUnitCommandStopTestSession.ID)

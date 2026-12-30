class_name GdUnitCommandHandler
extends Node

var _commnand_mappings: Dictionary[String, GdUnitBaseCommand] = {}
var _running_command: GdUnitBaseCommand = null
var _benchmark_session := GdUnitCommandBenchmarkSession.new()
var _is_starting := false
var _wait_time := 0.0


func _init() -> void:
	GdUnitSignals.instance().gdunit_event.connect(_on_event)
	GdUnitSignals.instance().gdunit_client_disconnected.connect(_on_client_disconnected)
	GdUnitSignals.instance().gdunit_settings_changed.connect(_on_settings_changed)

	_register_command(GdUnitCommandStopTestSession.new())
	_register_command(GdUnitCommandInspectorRunTests.new())
	_register_command(GdUnitCommandInspectorDebugTests.new())
	_register_command(GdUnitCommandInspectorRerunTestsUntilFailure.new())
	_register_command(GdUnitCommandInspectorTreeCollapse.new())
	_register_command(GdUnitCommandInspectorTreeExpand.new())
	_register_command(GdUnitCommandScriptEditorRunTests.new())
	_register_command(GdUnitCommandScriptEditorDebugTests.new())
	_register_command(GdUnitCommandScriptEditorCreateTest.new())
	_register_command(GdUnitCommandFileSystemRunTests.new())
	_register_command(GdUnitCommandFileSystemDebugTests.new())
	_register_command(GdUnitCommandRunTestsOverall.new())

	# schedule discover tests if enabled and running inside the editor
	if Engine.is_editor_hint() and GdUnitSettings.is_test_discover_enabled():
		var timer: SceneTreeTimer = (Engine.get_main_loop() as SceneTree).create_timer(5)
		@warning_ignore("return_value_discarded")
		timer.timeout.connect(cmd_discover_tests)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for command: GdUnitBaseCommand in _commnand_mappings.values():
			if Engine.is_editor_hint():
				EditorInterface.get_command_palette().remove_command("GdUnit4/" + command.id)
			command.free()
		_commnand_mappings.clear()
		_benchmark_session.free()


func _process(delta: float) -> void:
	_wait_time += delta
	if _wait_time < 0.500:
		return
	_wait_time = 0

	# Do stop test execution when the user has stoped the test runner manually by hit the Godot editor stop button
	if is_debug_command_running() and not EditorInterface.is_playing_scene():
		if GdUnitSettings.is_verbose_assert_warnings():
			print_debug("Test Runner scene was stopped manually, force stopping the current test run!")
		command_execute(GdUnitCommandStopTestSession.ID)
	elif _running_command == _benchmark_session and _benchmark_session.is_runner_lost():
		command_execute(GdUnitCommandStopTestSession.ID)


static func instance() -> GdUnitCommandHandler:
	return GdUnitSingleton.instance("GdUnitCommandHandler", func() -> GdUnitCommandHandler: return GdUnitCommandHandler.new())


func is_debug_command_running() -> bool:
	if (_running_command != null
		and _running_command.is_running
		and _running_command.id in [GdUnitCommandScriptEditorDebugTests.ID, GdUnitCommandInspectorDebugTests.ID, GdUnitCommandInspectorRerunTestsUntilFailure.ID]):
		return true
	return false


## Only one run at a time, either tests or benchmarks.
func is_command_disabled(command_id: String) -> bool:
	return _is_session(_commnand_mappings[command_id]) and _is_session_running()


func command_icon(command_id: String) -> Texture2D:
	if not _commnand_mappings.has(command_id):
		push_error("GdUnitCommandHandler:command_icon(): No command id '%s' is registered." % command_id)
		print_stack()
		return
	return _commnand_mappings[command_id].icon


func command_shortcut(command_id: String) -> Shortcut:
	if not _commnand_mappings.has(command_id):
		push_error("GdUnitCommandHandler:command_shortcut(): No command id '%s' is registered." % command_id)
		print_stack()
		return
	return _commnand_mappings[command_id].shortcut


func command_execute(...parameters: Array) -> void:
	if parameters.is_empty():
		push_error("Invalid arguments used on CommandHandler:execute()! Expecting [<command_id, args...>]")
		print_stack()
		return

	var command_id: String = parameters.pop_front()
	if not _commnand_mappings.has(command_id):
		push_error("GdUnitCommandHandler:command_execute(): No command id '%s' is registered." % command_id)
		print_stack()
		return

	if command_id == GdUnitCommandStopTestSession.ID:
		var stopped_command := _running_command
		_running_command = null
		if stopped_command != null:
			await stopped_command.stop()
		return

	if is_command_disabled(command_id):
		return
	var command := _commnand_mappings[command_id]
	if _is_session(command):
		await _start_session(command, parameters)
	else:
		await command.callv("execute", parameters)


func _start_session(command: GdUnitBaseCommand, parameters: Array) -> void:
	_running_command = command
	if command is GdUnitCommandTestSession:
		(command as GdUnitCommandTestSession).benchmark_cases = []
	# the other sessions are running when their runner starts, without a selection it never does
	if command is GdUnitCommandInspectorRerunTestsUntilFailure:
		command.is_running = true
	_is_starting = true
	await command.callv("execute", parameters)
	_is_starting = false
	if _running_command != command:
		# stopped while starting
		await command.stop()
	elif not command.is_running:
		await _run_benchmarks_of(command)


## Runs the benchmarks of a selection after its tests. There is no debug run for benchmarks.
func _run_benchmarks_of(command: GdUnitBaseCommand) -> void:
	if (
		not command is GdUnitCommandTestSession
		or command.id in [GdUnitCommandInspectorDebugTests.ID, GdUnitCommandFileSystemDebugTests.ID, GdUnitCommandScriptEditorDebugTests.ID]
		or _is_session_running()
		):
		return
	var test_session: GdUnitCommandTestSession = command
	if not test_session.benchmark_cases.is_empty():
		await _start_session(_benchmark_session, [test_session.benchmark_cases])


func _is_session_running() -> bool:
	return _running_command != null and (_is_starting or _running_command.is_session_active())


static func _is_session(command: GdUnitBaseCommand) -> bool:
	return command is GdUnitCommandTestSession or command is GdUnitCommandInspectorRerunTestsUntilFailure


func _register_command(command: GdUnitBaseCommand) -> void:
	# first verify the command is not already registerd
	if _commnand_mappings.has(command.id):
		push_error("GdUnitCommandHandler:_register_command(): Command with id '%s' is already registerd!" % command.id)
		return

	_commnand_mappings[command.id] = command
	if Engine.is_editor_hint():
		EditorInterface.get_base_control().add_child(command)
		var shortcut := command.shortcut.get_as_text() if command.shortcut else "None"
		EditorInterface.get_command_palette().add_command(command.id, "GdUnit4/" + command.id, command_execute.bind(command.id), shortcut)


func cmd_discover_tests() -> void:
	await GdUnitTestDiscoverer.run()


# ###############################################################################
# signals handles
# ###############################################################################
func _on_event(event: GdUnitEvent) -> void:
	if event.type() == GdUnitEvent.SESSION_CLOSE and _running_command is GdUnitCommandTestSession:
		var ended_command := _running_command
		await command_execute(GdUnitCommandStopTestSession.ID)
		await _run_benchmarks_of(ended_command)


func _on_settings_changed(property: GdUnitProperty) -> void:
	for command: GdUnitBaseCommand in _commnand_mappings.values():
		command.update_shortcut()

	if property.name() == GdUnitSettings.TEST_DISCOVER_ENABLED:
		var timer: SceneTreeTimer = (Engine.get_main_loop() as SceneTree).create_timer(3)
		@warning_ignore("return_value_discarded")
		timer.timeout.connect(cmd_discover_tests)


# ###############################################################################
# Network stuff
# ###############################################################################
func _on_client_disconnected(_client_id: int) -> void:
	if (_running_command != null
		and _running_command.id != GdUnitCommandInspectorRerunTestsUntilFailure.ID):
		command_execute(GdUnitCommandStopTestSession.ID)

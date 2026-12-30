extends Node
## Runs the benchmarks selected in the editor in an own process and sends the events to the editor.

const GdUnitTools := preload("res://addons/gdUnit4/src/core/GdUnitTools.gd")

@onready var _client: GdUnitTcpClient = $GdUnitTcpClient


func _ready() -> void:
	DisplayServer.window_set_title("GdUnit4 Benchmark Runner")
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
	var config := GdUnitRunnerConfig.new()
	var result := config.load_config(GdUnitBenchmarkSession.CONFIG_FILE)
	if not result.is_success():
		push_error("Can't load the benchmark runner configuration '%s'." % GdUnitBenchmarkSession.CONFIG_FILE)
		get_tree().quit(1)
		return
	_client.connection_failed.connect(_on_connection_failed)
	result = _client.start("127.0.0.1", config.server_port())
	if result.is_error():
		_on_connection_failed(result.error_message())
		return
	await _client.connection_succeeded
	await _run(config.test_cases())


func _run(benchmark_cases: Array[GdUnitTestCase]) -> void:
	GdUnitBenchmarkSignals.instance().benchmark_event.connect(_on_benchmark_event)
	await GdUnitBenchmarkSession.new().run(benchmark_cases)
	GdUnitTools.dispose_all()
	await get_tree().process_frame
	get_tree().quit()


func _on_benchmark_event(event: GdUnitBenchmarkEvent) -> void:
	_client.send(RPCGdUnitBenchmarkEvent.of(event))


func _on_connection_failed(message: String) -> void:
	push_error(message)
	get_tree().quit(1)

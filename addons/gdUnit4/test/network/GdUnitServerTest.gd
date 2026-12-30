class_name GdUnitServerTest
extends GdUnitTestSuite

const Helper := preload("res://addons/gdUnit4/test/benchmark/result/GdUnitBenchmarkTestHelper.gd")
const GdUnitServer := preload("res://addons/gdUnit4/src/network/GdUnitServer.tscn")
const META_PORT := "gdunit_server_port"
const RESOURCE_PATH := "res://test/benchmarks/ArrayBenchmark.gd"

var _client: GdUnitTcpClient
var _tcp_server: GdUnitTcpServer
var _port_before: Variant
var _events: Array[GdUnitBenchmarkEvent] = []


func before_test() -> void:
	_port_before = Engine.get_meta(META_PORT) if Engine.has_meta(META_PORT) else null
	_events.clear()
	GdUnitBenchmarkSignals.instance().benchmark_event.connect(_collect_event)
	var server: Node = auto_free(GdUnitServer.instantiate())
	add_child(server)
	_tcp_server = server.get_node("TcpServer")
	var port: int = Engine.get_meta(META_PORT)
	_client = auto_free(GdUnitTcpClient.new())
	add_child(_client)
	assert_bool(_client.start("127.0.0.1", port).is_success()).is_true()
	await _wait_until(_client.is_client_connected)


func after_test() -> void:
	GdUnitBenchmarkSignals.instance().benchmark_event.disconnect(_collect_event)
	# a null value removes the entry
	Engine.set_meta(META_PORT, _port_before)


func test_benchmark_events_are_emitted_in_order() -> void:
	var result: GdUnitBenchmarkResult = Helper.result("bench_find", { "size": 10 }, [118.0, 120.0])
	var sent: Array[GdUnitBenchmarkEvent] = [
		GdUnitBenchmarkEvent.session_start(Helper.environment()),
		GdUnitBenchmarkEvent.suite_before(RESOURCE_PATH),
		GdUnitBenchmarkEvent.benchmark_after(RESOURCE_PATH, GdUnitGUID.new(), result),
	]

	for event in sent:
		_client.send(RPCGdUnitBenchmarkEvent.of(event))
	await _wait_until(func() -> bool: return _events.size() == sent.size())

	assert_array(_events.map(_serialized)).contains_exactly(sent.map(_serialized))
	assert_int(_tcp_server.get_child_count()).is_equal(1)


func test_session_close_disconnects_the_client() -> void:
	_client.send(RPCGdUnitBenchmarkEvent.of(GdUnitBenchmarkEvent.session_close()))
	await _wait_until(func() -> bool: return _tcp_server.get_child_count() == 0)

	assert_array(_events).contains_exactly([GdUnitBenchmarkEvent.session_close()])
	assert_int(_tcp_server.get_child_count()).is_equal(0)


func _serialized(event: GdUnitBenchmarkEvent) -> Dictionary:
	return event.serialize()


func _collect_event(event: GdUnitBenchmarkEvent) -> void:
	_events.append(event)


func _wait_until(condition: Callable) -> void:
	for frame in 500:
		if condition.call():
			return
		await get_tree().process_frame
	fail("The condition was not reached in time")

class_name GdUnitBenchmarkEvent
extends RefCounted

enum Type {
	SESSION_START,
	SUITE_BEFORE,
	BENCHMARK_BEFORE,
	BENCHMARK_AFTER,
	SUITE_AFTER,
	SESSION_CLOSE,
}

var type := Type.SESSION_START
var resource_path := ""
var guid := ""
var environment: GdUnitBenchmarkEnvironment
var result: GdUnitBenchmarkResult
## The total run time of the benchmark in milliseconds, with setup, calibration and all rounds.
var elapsed_time := 0


func _init(event_type := Type.SESSION_START, p_resource_path := "", test_guid := "") -> void:
	type = event_type
	resource_path = p_resource_path
	guid = test_guid


static func session_start(session_environment: GdUnitBenchmarkEnvironment) -> GdUnitBenchmarkEvent:
	var event := GdUnitBenchmarkEvent.new(Type.SESSION_START)
	event.environment = session_environment
	return event


static func suite_before(p_resource_path: String) -> GdUnitBenchmarkEvent:
	return GdUnitBenchmarkEvent.new(Type.SUITE_BEFORE, p_resource_path)


static func benchmark_before(p_resource_path: String, test_guid: GdUnitGUID) -> GdUnitBenchmarkEvent:
	return GdUnitBenchmarkEvent.new(Type.BENCHMARK_BEFORE, p_resource_path, str(test_guid))


static func benchmark_after(
	p_resource_path: String,
	test_guid: GdUnitGUID,
	benchmark_result: GdUnitBenchmarkResult,
	p_elapsed_time := 0) -> GdUnitBenchmarkEvent:

	var event := GdUnitBenchmarkEvent.new(Type.BENCHMARK_AFTER, p_resource_path, str(test_guid))
	event.result = benchmark_result
	event.elapsed_time = p_elapsed_time
	return event


static func suite_after(p_resource_path: String) -> GdUnitBenchmarkEvent:
	return GdUnitBenchmarkEvent.new(Type.SUITE_AFTER, p_resource_path)


static func session_close() -> GdUnitBenchmarkEvent:
	return GdUnitBenchmarkEvent.new(Type.SESSION_CLOSE)


func serialize() -> Dictionary:
	var serialized := {
		"type": type,
		"resource_path": resource_path,
		"guid": guid,
	}
	if environment != null:
		serialized["environment"] = environment.serialize()
	if result != null:
		serialized["result"] = result.serialize()
		serialized["elapsed_time"] = elapsed_time
	return serialized


static func deserialize(serialized: Dictionary) -> GdUnitBenchmarkEvent:
	var event_type: int = serialized.get("type", Type.SESSION_START)
	var path: String = serialized.get("resource_path", "")
	var test_guid: String = serialized.get("guid", "")
	var event := GdUnitBenchmarkEvent.new(clampi(event_type, Type.SESSION_START, Type.SESSION_CLOSE) as Type, path, test_guid)
	if serialized.has("environment"):
		var serialized_environment: Dictionary = serialized["environment"]
		event.environment = GdUnitBenchmarkEnvironment.deserialize(serialized_environment)
	if serialized.has("result"):
		var serialized_result: Dictionary = serialized["result"]
		event.result = GdUnitBenchmarkResult.deserialize(serialized_result)
		event.elapsed_time = serialized.get("elapsed_time", 0)
	return event

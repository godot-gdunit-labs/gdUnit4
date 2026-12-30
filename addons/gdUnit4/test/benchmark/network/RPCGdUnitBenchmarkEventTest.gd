class_name RPCGdUnitBenchmarkEventTest
extends GdUnitTestSuite

const Helper := preload("res://addons/gdUnit4/test/benchmark/result/GdUnitBenchmarkTestHelper.gd")
const RESOURCE_PATH := "res://test/benchmarks/ArrayBenchmark.gd"


func test_round_trip_session_start() -> void:
	var event := GdUnitBenchmarkEvent.session_start(Helper.environment())

	assert_that(_round_trip(event)).is_equal(event)


func test_round_trip_result() -> void:
	var result: GdUnitBenchmarkResult = Helper.result("bench_find", { "size": 10, "count": 2.5, "a": "text" }, [118.123456789012, 120.0, 0.1 + 0.2])

	var restored := _round_trip(GdUnitBenchmarkEvent.benchmark_after(RESOURCE_PATH, GdUnitGUID.new(), result)).result

	assert_dict(restored.serialize()).is_equal(result.serialize())
	assert_array(restored.samples()).contains_exactly([118.123456789012, 120.0, 0.1 + 0.2])
	assert_array(restored.parameters.keys()).contains_exactly(["size", "count", "a"])


func test_round_trip_failed_result() -> void:
	var result: GdUnitBenchmarkResult = Helper.failed("bench_find", {}, "line 1\n\"line 2\" µ")

	var restored := _round_trip(GdUnitBenchmarkEvent.benchmark_after(RESOURCE_PATH, GdUnitGUID.new(), result)).result

	assert_dict(restored.serialize()).is_equal(result.serialize())


func _round_trip(event: GdUnitBenchmarkEvent) -> GdUnitBenchmarkEvent:
	var restored: RPCGdUnitBenchmarkEvent = RPC.deserialize(RPCGdUnitBenchmarkEvent.of(event).serialize())
	return restored.event()

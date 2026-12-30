class_name GdUnitBenchmarkJsonWriterTest
extends GdUnitTestSuite

const Helper := preload("res://addons/gdUnit4/test/benchmark/result/GdUnitBenchmarkTestHelper.gd")


func test_write() -> void:
	var find: GdUnitBenchmarkResult = Helper.result("bench_find", { "size": 10 }, [118.123456789012, 120.0, 122.0], true)
	var failed: GdUnitBenchmarkResult = Helper.failed("bench_sort", { "size": 10 }, "an error")

	var content := _write([[find], [failed]])

	assert_dict(content).contains_keys(["schema_version", "environment", "results"])
	assert_float(content["schema_version"]).is_equal(1.0)
	var environment: Dictionary = content["environment"]
	assert_that(GdUnitBenchmarkEnvironment.deserialize(environment)).is_equal(Helper.environment())
	assert_array(content["results"]).has_size(2)
	var measured: Dictionary = content["results"][0]
	var restored := GdUnitBenchmarkResult.deserialize(measured)
	assert_array(restored.samples()).contains_exactly([118.123456789012, 120.0, 122.0])
	assert_dict(restored.parameters).is_equal({ "size": 10 })
	assert_float(restored.ratio).is_equal(1.0)
	assert_str(content["results"][1]["error"]).is_equal("an error")


func test_write_without_results() -> void:
	assert_array(_write([])["results"]).is_empty()


func _write(suites: Array[Array]) -> Dictionary:
	var text: String = Helper.written(GdUnitBenchmarkJsonWriter.write, Helper.report(suites))
	return JSON.parse_string(text)

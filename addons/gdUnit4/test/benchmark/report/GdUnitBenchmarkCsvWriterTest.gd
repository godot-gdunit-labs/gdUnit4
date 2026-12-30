class_name GdUnitBenchmarkCsvWriterTest
extends GdUnitTestSuite

const Helper := preload("res://addons/gdUnit4/test/benchmark/result/GdUnitBenchmarkTestHelper.gd")
const COLUMNS := "state,mean_ns,error_ns,stddev_ns,median_ns,min_ns,max_ns,ratio,ratio_sd,n,rounds,overhead_ns,error"
const SUITE := "res://test/benchmarks/ArrayBenchmark.gd"


func test_write() -> void:
	var baseline: GdUnitBenchmarkResult = Helper.result("bench_find", { "size": 10 }, [100.0, 100.0], true)
	baseline.rounds = 2
	baseline.overhead_ns = 86.5
	var sort: GdUnitBenchmarkResult = Helper.result("bench_sort", { "size": 10 }, [250.25, 250.25])

	assert_array(_write([[baseline, sort]])).contains_exactly([
		"suite,benchmark,parameter_size," + COLUMNS,
		SUITE + ",bench_find,10,measured,100.0,0.0,0.0,100.0,100.0,100.0,1.0,0.0,1000,2,86.5,",
		SUITE + ",bench_sort,10,measured,250.25,0.0,0.0,250.25,250.25,250.25,2.5025,0.0,1000,0,,",
	])


func test_write_failed_and_skipped() -> void:
	assert_array(_write([[Helper.failed("bench_find", {}, 'an "error", in line 3'), Helper.skipped("bench_sort", {}, "reason")]])).contains_exactly([
		"suite,benchmark," + COLUMNS,
		SUITE + ',bench_find,failed,,,,,,,,,1000,0,,"an ""error"", in line 3"',
		SUITE + ",bench_sort,skipped,,,,,,,,,1000,0,,",
	])


func test_write_parameters_of_all_suites() -> void:
	var lines := _write([
		[Helper.result("bench_find", { "size": 10 }, [100.0])],
		[Helper.result("bench_sort", { "n": "a,b", "size": 5 }, [100.0]), Helper.result("bench_sort", { "n": RefCounted.new() }, [100.0])],
	])

	assert_str(lines[0]).starts_with("suite,benchmark,parameter_size,parameter_n,state,")
	assert_str(lines[1]).starts_with(SUITE + ",bench_find,10,,measured,")
	assert_str(lines[2]).starts_with(SUITE + ',bench_sort,5,"a,b",measured,')
	assert_str(lines[3]).starts_with(SUITE + ",bench_sort,,<RefCounted>,measured,")


func test_write_without_results() -> void:
	assert_array(_write([])).contains_exactly(["suite,benchmark," + COLUMNS])


func _write(suites: Array[Array]) -> PackedStringArray:
	var text: String = Helper.written(GdUnitBenchmarkCsvWriter.write, Helper.report(suites))
	return text.strip_edges(false).split("\n")

extends GdUnitTestSuite

const AssertBenchmark := preload("res://addons/gdUnit4/test/benchmarks/AssertBenchmark.gd")
const SUITE := "res://addons/gdUnit4/test/benchmarks/AssertBenchmark.gd"


func test_run_creates_a_report() -> void:
	var report_dir := create_temp_dir("own_benchmarks")
	# every reading of the clock takes 50 ms, so a round has one call only
	var runner: GdUnitBenchmarkCIRunner = auto_free(GdUnitBenchmarkCIRunner.new(GdUnitBenchmarkFakeClock.new(50_000)))

	var exit_code := await runner.run(["GdUnitCmdTool.gd", GdUnitBenchmarkCIRunner.OPTION, "-a", SUITE, "-rd", report_dir])

	assert_int(exit_code).is_equal(0)
	assert_str(FileAccess.get_file_as_string(report_dir.path_join("benchmark_1/report.md"))) \
		.contains(SUITE) \
		.contains("| success ") \
		.contains("| fail_int ") \
		.contains("| fail_object ") \
		.contains("| fail_string ") \
		.contains("| fail_array ") \
		.contains("| fail_array_of_objects ") \
		.contains("| fail_dictionary ") \
		.not_contains("NA")


@warning_ignore("unused_parameter")
func test_benchmark_measures_a_failing_assert(benchmark: String, test_parameters := [
	["bench_fail_int"],
	["bench_fail_object"],
	["bench_fail_string"],
	["bench_fail_array"],
	["bench_fail_array_of_objects"],
	["bench_fail_dictionary"],
]) -> void:
	assert_str(_failure_message_of(benchmark)).contains("Expecting")


func test_benchmark_measures_a_passing_assert() -> void:
	assert_str(_failure_message_of("bench_success")).is_empty()


func test_cleanup_restores_the_execution_context() -> void:
	var context := GdUnitExecutionContext.current()

	assert_str(_failure_message_of("bench_fail_int")).is_not_empty()

	assert_object(GdUnitExecutionContext.current()).is_same(context)
	assert_bool(Engine.has_meta(GdUnitConstants.EXPECT_ASSERT_REPORT_FAILURES)).is_false()


func _failure_message_of(benchmark: String) -> String:
	var suite: AssertBenchmark = auto_free(AssertBenchmark.new())
	suite.size = 10
	suite.setup()
	suite.call(benchmark)
	var error := GdUnitExecutionContext.current().last_error()
	suite.cleanup()
	for object: Object in suite.__auto_free:
		object.free()
	return "" if error == null else error._message

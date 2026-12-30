class_name GdUnitBenchmarkSuiteTest
extends GdUnitTestSuite


#region hooks
func test_hooks_are_empty() -> void:
	var suite: GdUnitBenchmarkSuite = auto_free(GdUnitBenchmarkSuite.new())

	suite.setup()
	suite.cleanup()

	assert_array(suite.__auto_free).is_empty()


func test_hooks_overridable() -> void:
	var suite: HookBenchmark = auto_free(HookBenchmark.new())
	var base: GdUnitBenchmarkSuite = suite

	base.setup()
	base.cleanup()

	assert_array(suite.calls).contains_exactly(["setup", "cleanup"])


func test_setup_overridable_with_skip_arguments_and_await() -> void:
	var suite: AsyncHookBenchmark = auto_free(AsyncHookBenchmark.new())
	add_child(suite)

	await suite.setup(true, "no threads")

	assert_array(suite.calls).contains_exactly(["setup true 'no threads'"])


func test_overrides_no_godot_virtual_method() -> void:
	var script: GDScript = GdUnitBenchmarkSuite
	var virtual_methods: Array[String] = []
	for method in ClassDB.class_get_method_list(script.get_instance_base_type()):
		if method["flags"] & METHOD_FLAG_VIRTUAL:
			virtual_methods.append(method["name"])
	var overridden: Array[String] = []
	for method in script.get_script_method_list():
		if virtual_methods.has(method["name"]):
			overridden.append(method["name"])

	assert_array(overridden).is_empty()
#endregion


#region auto_free
func test_auto_free_returns_object() -> void:
	var suite: GdUnitBenchmarkSuite = auto_free(GdUnitBenchmarkSuite.new())
	var node := Node.new()
	var ref := RefCounted.new()

	assert_object(suite.auto_free(node)).is_same(node)
	assert_object(suite.auto_free(ref)).is_same(ref)
	assert_array(suite.__auto_free).contains_exactly([node, ref])

	node.free()


func test_auto_free_objects_freeable() -> void:
	var suite: GdUnitBenchmarkSuite = auto_free(GdUnitBenchmarkSuite.new())
	var node: Node = suite.auto_free(Node.new())
	var ref_weak: WeakRef = weakref(suite.auto_free(RefCounted.new()))

	_free_objects(suite.__auto_free)

	assert_bool(is_instance_valid(node)).is_false()
	assert_object(ref_weak.get_ref()).is_null()
#endregion


#region documented examples
# The following tests verify the examples of the benchmark page
# documentation/doc/_advanced_testing/benchmarking.md
@warning_ignore("unused_parameter")
func test_doc_benchmark_examples(file_name: String, benchmarks: Array, test_parameters := [
	["SplitBenchmark.gd", ["bench_split"]],
	["NodeLookupBenchmark.gd", ["bench_get_node", "bench_find_child"]],
	["LabelBenchmark.gd", ["bench_add_100_labels"]],
	["SortBenchmark.gd", ["bench_sort [size=10]", "bench_sort [size=1000]", "bench_sort_custom [size=10]", "bench_sort_custom [size=1000]"]],
]) -> void:
	var results := await _execute_doc_example(file_name)

	assert_array(results).extract("display_name").contains_exactly(benchmarks)
	for result in results:
		assert_str(result.error).is_empty()
		assert_int(result.state).is_equal(GdUnitBenchmarkResult.State.MEASURED)


func test_doc_benchmark_compare_example() -> void:
	var results := await _execute_doc_example("SortBenchmark.gd")

	assert_array(results).extractv(extr("benchmark"), extr("parameters"), extr("baseline")).contains_exactly([
		tuple("bench_sort", { "size": 10 }, true),
		tuple("bench_sort", { "size": 1000 }, true),
		tuple("bench_sort_custom", { "size": 10 }, false),
		tuple("bench_sort_custom", { "size": 1000 }, false),
	])


func test_doc_benchmark_await_example() -> void:
	var results := await _execute_doc_example("LabelBenchmark.gd")

	assert_bool(results[0].is_async).is_true()


func test_doc_benchmark_skip_example() -> void:
	var is_headless := DisplayServer.get_name() == "headless"

	var results := await _execute_doc_example("ViewportBenchmark.gd")

	assert_int(results[0].state).is_equal(GdUnitBenchmarkResult.State.SKIPPED if is_headless else GdUnitBenchmarkResult.State.MEASURED)
	assert_array(results[0].hints).is_equal(["Needs a display to render"] if is_headless else [])


## Every reading of the clock takes 50 ms, so a round has one call only.
func _execute_doc_example(file_name: String) -> Array[GdUnitBenchmarkResult]:
	var path := "res://addons/gdUnit4/test/benchmark/resources/documentation/" + file_name
	var script: GDScript = load(path)
	return await GdUnitBenchmarkExecutor.new(GdUnitBenchmarkFakeClock.new(50_000)).execute(path, GdUnitBenchmarkScanner.discover(script))
#endregion


func _free_objects(objects: Array) -> void:
	for obj: Variant in objects:
		if obj is Node:
			@warning_ignore("unsafe_method_access")
			obj.free()
	objects.clear()


class HookBenchmark:
	extends GdUnitBenchmarkSuite

	var calls: Array[String] = []

	func setup() -> void:
		calls.append("setup")

	func cleanup() -> void:
		calls.append("cleanup")


class AsyncHookBenchmark:
	extends GdUnitBenchmarkSuite

	var calls: Array[String] = []

	func setup(do_skip := false, skip_reason := "") -> void:
		await get_tree().process_frame
		calls.append("setup %s '%s'" % [do_skip, skip_reason])

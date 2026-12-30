class_name GdUnitBenchmarkScanner
extends RefCounted
## Identifies benchmark suites and discovers their benchmark cases.

const METADATA_BENCHMARK := "benchmark"
const BENCHMARK_PREFIX := "bench_"


## Returns whether the script extends [GdUnitBenchmarkSuite], directly or over other scripts.
static func is_benchmark_suite(script: Script) -> bool:
	var base := script
	while base != null:
		base = base.get_base_script()
		if base == GdUnitBenchmarkSuite:
			return true
	return false


static func is_benchmark_case(test_case: GdUnitTestCase) -> bool:
	return test_case.metadata.get(METADATA_BENCHMARK, false)


static func benchmark_functions(script: GDScript) -> PackedStringArray:
	var function_names := PackedStringArray()
	for method in script.get_script_method_list():
		var method_name: String = method["name"]
		if method_name.begins_with(BENCHMARK_PREFIX):
			@warning_ignore("return_value_discarded")
			function_names.append(method_name)
	return function_names


## Returns one case per benchmark function and parameter combination, none for an abstract suite.
static func discover(script: GDScript) -> Array[GdUnitTestCase]:
	var function_names := benchmark_functions(script)
	var benchmark_cases: Array[GdUnitTestCase] = []
	if function_names.is_empty() or script.is_abstract():
		return benchmark_cases
	for descriptor in GdScriptParser.new().get_function_descriptors(script, function_names):
		var parameters := GdUnitBenchmarkParameters.of(script, GdUnitBenchmarkConfig.of(script, descriptor))
		for index in parameters.count():
			benchmark_cases.append(_create_case(script, descriptor, parameters, index))
	return benchmark_cases


## Returns the test cases a test run may execute.
static func without_benchmarks(test_cases: Array[GdUnitTestCase]) -> Array[GdUnitTestCase]:
	return test_cases.filter(func(test_case: GdUnitTestCase) -> bool: return not is_benchmark_case(test_case))


static func _create_case(
	script: GDScript,
	descriptor: GdFunctionDescriptor,
	parameters: GdUnitBenchmarkParameters,
	index: int) -> GdUnitTestCase:

	var benchmark_case := GdUnitTestCase.from(
		script.resource_path,
		descriptor.source_path(),
		descriptor.begin_line(),
		descriptor.name(),
		-1 if parameters.values.is_empty() else index)
	benchmark_case.display_name = parameters.display_name(index)
	benchmark_case._build_fully_qualified_name(script.resource_path)
	benchmark_case.metadata = { METADATA_BENCHMARK: true }
	return benchmark_case

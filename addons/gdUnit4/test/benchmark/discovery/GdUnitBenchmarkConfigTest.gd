class_name GdUnitBenchmarkConfigTest
extends GdUnitTestSuite

const RESOURCES := "res://addons/gdUnit4/test/benchmark/resources/"
const CONFIG_SUITE := RESOURCES + "ConfigBenchmark.gd"
const INVALID_SUITE := RESOURCES + "InvalidConfigBenchmark.gd"
const SKIPPED_SUITE := RESOURCES + "SkippedBenchmark.gd"
const VIRTUAL_SUITE := RESOURCES + "VirtualBenchmark.gd"
const VIRTUAL_INHERITED_SUITE := RESOURCES + "VirtualInheritedBenchmark.gd"


#region arguments
func test_defaults() -> void:
	var config := _config(CONFIG_SUITE, "bench_defaults")

	assert_array(_values_of(config)).contains_exactly([10, 3, false, "", "", false, ""])
	assert_str(config.function_name).is_equal("bench_defaults")
	assert_str(config.source_path).is_equal(CONFIG_SUITE)
	assert_int(config.line).is_equal(8)
	assert_bool(config.has_input()).is_false()
	assert_bool(config.is_valid()).is_true()


func test_all_arguments() -> void:
	var config := _config(CONFIG_SUITE, "bench_all")

	assert_array(_values_of(config)).contains_exactly([20, 5, true, "", '{"size": [10, 100]}', true, "not now"])
	assert_bool(config.is_valid()).is_true()


func test_all_arguments_with_underscore() -> void:
	var config := _config(CONFIG_SUITE, "bench_all_prefixed")

	assert_array(_values_of(config)).contains_exactly([20, 5, true, "", '{"size": [10, 100]}', true, "not now"])
	assert_bool(config.is_valid()).is_true()


func test_input() -> void:
	var config := _config(CONFIG_SUITE, "bench_input")

	assert_str(config.input).is_equal("_values")
	assert_bool(config.has_input()).is_true()
	assert_bool(config.is_valid()).is_true()


func test_input_with_underscore() -> void:
	var config := _config(CONFIG_SUITE, "bench_input_prefixed")

	assert_str(config.input).is_equal("_values")
	assert_bool(config.has_input()).is_true()
	assert_bool(config.is_valid()).is_true()


func test_expressions_evaluated_once() -> void:
	var config := _config(CONFIG_SUITE, "bench_expressions")
	await get_tree().process_frame

	assert_array(_values_of(config)).contains_exactly([14, 3, false, "", "", true, "on " + OS.get_name()])
	assert_bool(config.is_valid()).is_true()


func test_setup_skip_with_underscore() -> void:
	var config := _config(SKIPPED_SUITE, "setup")
	await get_tree().process_frame

	assert_array(_values_of(config)).contains_exactly([10, 3, false, "", "", true, "No threads on the web"])
	assert_int(config.line).is_equal(4)
	assert_bool(config.is_valid()).is_true()


func test_function_skip() -> void:
	var config := _config(SKIPPED_SUITE, "bench_skipped")

	assert_array(_values_of(config)).contains_exactly([10, 3, false, "", "", true, "Not on this platform"])
	assert_bool(config.is_valid()).is_true()


func test_setup_not_overridden() -> void:
	var config := _config(CONFIG_SUITE, "setup")

	assert_array(_values_of(config)).contains_exactly([10, 3, false, "", "", false, ""])
	assert_str(config.source_path).is_equal("res://addons/gdUnit4/src/GdUnitBenchmarkSuite.gd")
	assert_bool(config.is_valid()).is_true()
#endregion


#region validation
func test_unknown_argument() -> void:
	var config := _config(INVALID_SUITE, "bench_unknown")

	assert_array(config.errors).contains_exactly([_error("bench_unknown", 4, "Unknown argument 'size'.")])
	assert_int(config.rounds).is_equal(1)


func test_unknown_argument_with_underscore() -> void:
	var config := _config(INVALID_SUITE, "bench_unknown_prefixed")

	assert_array(config.errors).contains_exactly([_error("bench_unknown_prefixed", 8, "Unknown argument '_size'.")])


func test_duplicate_argument() -> void:
	var config := _config(INVALID_SUITE, "bench_duplicate")

	assert_array(config.errors).contains_exactly([_error("bench_duplicate", 12, "Duplicate argument '_rounds'.")])


func test_second_baseline() -> void:
	var first := _config(INVALID_SUITE, "bench_baseline_a")
	var second := _config(INVALID_SUITE, "bench_baseline_b")

	GdUnitBenchmarkConfig.check_baselines([first, second])

	assert_array(first.errors).is_empty()
	assert_array(second.errors) \
		.contains_exactly([_error("bench_baseline_b", 20, "Second baseline, 'bench_baseline_a()' is already the baseline.")])


func test_single_baseline() -> void:
	var baseline := _config(INVALID_SUITE, "bench_baseline_a")
	var other := _config(CONFIG_SUITE, "bench_defaults")

	GdUnitBenchmarkConfig.check_baselines([other, baseline])

	assert_array(baseline.errors).is_empty()
	assert_array(other.errors).is_empty()


func test_argument_without_default_without_input() -> void:
	var config := _config(INVALID_SUITE, "bench_without_input")

	assert_array(config.errors) \
		.contains_exactly([_error("bench_without_input", 24, "Argument 'values' without default requires 'input'.")])


func test_input_without_argument() -> void:
	var config := _config(INVALID_SUITE, "bench_input_without_argument")

	assert_array(config.errors) \
		.contains_exactly([_error("bench_input_without_argument", 28, "'input' requires a first argument without default.")])


func test_input_with_two_arguments_without_default() -> void:
	var config := _config(INVALID_SUITE, "bench_input_two_arguments")

	assert_array(config.errors) \
		.contains_exactly([_error("bench_input_two_arguments", 32, "Argument 'more' without default, 'input' fills only the first argument.")])


func test_input_not_a_suite_function() -> void:
	var config := _config(INVALID_SUITE, "bench_invalid_input")

	assert_array(config.errors).contains_exactly([
		_error("bench_invalid_input", 36, "Invalid value 'func() -> Array: return []' of 'input', a function of the suite expected."),
	])
	assert_bool(config.has_input()).is_false()


func test_invalid_value_type() -> void:
	var config := _config(INVALID_SUITE, "bench_invalid_value")

	assert_array(config.errors).contains_exactly([_error("bench_invalid_value", 40, "Invalid value 'ten' of 'rounds', int expected.")])
	assert_int(config.rounds).is_equal(10)


func test_no_rounds() -> void:
	var config := _config(INVALID_SUITE, "bench_no_rounds")

	assert_array(config.errors).contains_exactly([_error("bench_no_rounds", 61, "Invalid value '0' of 'rounds', at least 1 expected.")])


func test_one_round_without_warmup() -> void:
	var config := _config(INVALID_SUITE, "bench_one_round")

	assert_array(config.errors).is_empty()
	assert_int(config.rounds).is_equal(1)
	assert_int(config.warmup).is_equal(0)
#endregion


#region return type
func test_no_return_type_fails() -> void:
	var config := _config(INVALID_SUITE, "bench_no_return_type")

	assert_array(config.errors).contains_exactly([_error("bench_no_return_type", 45, "Return type '-> void' required.")])


func test_variant_return_type_fails() -> void:
	var config := _config(INVALID_SUITE, "bench_variant")

	assert_array(config.errors).contains_exactly([_error("bench_variant", 49, "Return type '-> void' required.")])


func test_int_return_type_fails() -> void:
	var config := _config(INVALID_SUITE, "bench_int")

	assert_array(config.errors).contains_exactly([_error("bench_int", 53, "Return type '-> void' required.")])


func test_void_return_type_passes() -> void:
	var config := _config(INVALID_SUITE, "bench_void")

	assert_array(config.errors).is_empty()
#endregion


#region call arguments
func test_call_arguments_in_declaration_order() -> void:
	var config := _config(CONFIG_SUITE, "bench_order")
	var suite: GdUnitBenchmarkSuite = auto_free(_load(CONFIG_SUITE).new())

	assert_array(config.call_arguments(suite, { "a": 1 })) \
		.contains_exactly([null, "why", { "a": 1 }, Callable(suite, "_values"), 4, false, 2, false])


func test_call_arguments_with_prefixed_names() -> void:
	var config := _config(CONFIG_SUITE, "bench_all_prefixed")
	var suite: GdUnitBenchmarkSuite = auto_free(_load(CONFIG_SUITE).new())

	assert_array(config.call_arguments(suite, { "size": 10 })).contains_exactly([20, 5, true, { "size": 10 }, true, "not now"])


func test_call_arguments_input_slot_first() -> void:
	var config := _config(CONFIG_SUITE, "bench_input")
	var suite: GdUnitBenchmarkSuite = auto_free(_load(CONFIG_SUITE).new())

	assert_array(config.call_arguments(suite)).contains_exactly([null, Callable(suite, "_values")])


func test_call_arguments_without_arguments() -> void:
	var config := _config(CONFIG_SUITE, "bench_defaults")
	var suite: GdUnitBenchmarkSuite = auto_free(_load(CONFIG_SUITE).new())

	assert_array(config.call_arguments(suite)).is_empty()
#endregion


#region async
@warning_ignore("unused_parameter")
func test_is_async(function_name: String, is_async: bool, test_parameters := [
	["bench_one_await", true],
	["bench_awaits_every_second_call", true],
	["bench_await_in_lambda", true],
	["bench_coroutine_without_await", false],
	["bench_not_recognized", false],
]) -> void:
	assert_bool(_config(RESOURCES + "execution/AsyncBenchmark.gd", function_name).is_async).is_equal(is_async)
#endregion


#region argument declarations
@warning_ignore("unused_parameter")
func test_argument_declarations(function_name: String, declarations: Array, test_parameters := [
	["bench_without_arguments", []],
	["bench_configuration", ["rounds: int", "_warmup: int", "baseline: bool", "do_skip: bool", "skip_reason: String", "parameters: Dictionary"]],
	["bench_typed_defaults", ["values: Array[int]", "_rounds: int", "input: Callable"]],
	["bench_untyped", ["values", "_input", "rounds"]],
	["bench_shadowing", ["size: Array[int]", "_input: Callable"]],
	["bench_inner_class", ["level: Level", "_input: Callable"]],
	["bench_typed_dictionary", ["lookup: Dictionary[String, Array]", "_input: Callable"]],
	["bench_multi_line", ["_values: Array", "_skip_reason: String", "_input: Callable", "_parameters: Dictionary"]],
]) -> void:
	assert_array(_config(RESOURCES + "SignatureBenchmark.gd", function_name).argument_declarations()).contains_exactly(declarations)
#endregion


#region suite check
func test_virtual_methods_in_suite_fail() -> void:
	assert_array(GdUnitBenchmarkConfig.suite_errors(_load(VIRTUAL_SUITE))).contains_exactly(_virtual_errors())


func test_virtual_methods_in_base_script_fail() -> void:
	assert_array(GdUnitBenchmarkConfig.suite_errors(_load(VIRTUAL_INHERITED_SUITE))).contains_exactly(_virtual_errors())


func test_helper_functions_with_underscore_pass() -> void:
	assert_array(GdUnitBenchmarkConfig.suite_errors(_load(CONFIG_SUITE))).is_empty()


func test_benchmark_suite_base_passes() -> void:
	assert_array(GdUnitBenchmarkConfig.suite_errors(GdUnitBenchmarkSuite)).is_empty()
#endregion


func _virtual_errors() -> Array[String]:
	var lines := { "_init": 4, "_ready": 8, "_process": 12, "_notification": 16 }
	var virtual_errors: Array[String] = []
	for method_name: String in lines:
		var message := "Overrides the Godot virtual method '%s()', benchmark suites must not." % method_name
		virtual_errors.append("%s() at %s:%d: %s" % [method_name, VIRTUAL_SUITE, lines[method_name], message])
	return virtual_errors


func _error(function_name: String, line: int, message: String) -> String:
	return "%s() at %s:%d: %s" % [function_name, INVALID_SUITE, line, message]


func _values_of(config: GdUnitBenchmarkConfig) -> Array:
	return [config.rounds, config.warmup, config.baseline, config.input, config.parameters_source, config.do_skip, config.skip_reason]


func _config(path: String, function_name: String) -> GdUnitBenchmarkConfig:
	var script := _load(path)
	var descriptors := GdScriptParser.new().get_function_descriptors(script, [function_name])
	return GdUnitBenchmarkConfig.of(script, descriptors[0])


func _load(path: String) -> GDScript:
	return load(path)

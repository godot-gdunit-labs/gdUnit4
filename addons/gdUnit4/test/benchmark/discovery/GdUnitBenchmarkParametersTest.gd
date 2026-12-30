class_name GdUnitBenchmarkParametersTest
extends GdUnitTestSuite

const SUITE := "res://addons/gdUnit4/test/benchmark/resources/ParameterBenchmark.gd"


func after_test() -> void:
	await get_tree().process_frame


#region sources
func test_without_parameters() -> void:
	var parameters := _parameters("bench_without_parameters")

	assert_array(_combinations(parameters)).contains_exactly([{}])
	assert_dict(parameters.values).is_empty()
	assert_str(parameters.display_name(0)).is_equal("bench_without_parameters")
	assert_bool(parameters.is_valid()).is_true()


func test_empty_dictionary() -> void:
	var parameters := _parameters("bench_empty")

	assert_array(_combinations(parameters)).contains_exactly([{}])
	assert_str(parameters.display_name(0)).is_equal("bench_empty")
	assert_bool(parameters.is_valid()).is_true()


func test_inline() -> void:
	var parameters := _parameters("bench_inline")

	assert_array(_combinations(parameters)).contains_exactly([{ "size": 10 }, { "size": 100 }])
	assert_dict(parameters.values).is_equal({ "size": [10, 100] })
	assert_bool(parameters.is_valid()).is_true()


func test_inline_with_constant_and_expression() -> void:
	var parameters := _parameters("bench_inline_expression")

	assert_array(_combinations(parameters)).contains_exactly([
		{ "size": 10, "text": "A" }, { "size": 10, "text": "b, c" }, { "size": 100, "text": "A" }, { "size": 100, "text": "b, c" },
	])


func test_property() -> void:
	var parameters := _parameters("bench_property")

	assert_array(_combinations(parameters)).contains_exactly([{ "size": 1 }, { "size": 2 }, { "size": 3 }])


func test_function() -> void:
	var parameters := _parameters("bench_function")

	assert_array(_combinations(parameters)).contains_exactly([{ "size": 0 }, { "size": 1 }, { "size": 2 }])
#endregion


#region combinations
func test_product_in_key_order() -> void:
	var parameters := _parameters("bench_product")

	assert_int(parameters.count()).is_equal(4)
	assert_array(_combinations(parameters)).contains_exactly([
		{ "size": 1, "text": "a", "factor": 0.5 },
		{ "size": 1, "text": "b", "factor": 0.5 },
		{ "size": 2, "text": "a", "factor": 0.5 },
		{ "size": 2, "text": "b", "factor": 0.5 },
	])
	assert_array(parameters.combination(0).keys()).contains_exactly(["size", "text", "factor"])


func test_display_name() -> void:
	assert_str(_parameters("bench_inline").display_name(1)).is_equal("bench_inline [size=100]")
	assert_str(_parameters("bench_product").display_name(2)).is_equal("bench_product [size=2, text=a, factor=0.5]")


func test_display_name_without_instance_id() -> void:
	assert_str(_parameters("bench_equal_names").display_name(0)).is_equal("bench_equal_names [suites=[<RefCounted>]]")


func test_index_of() -> void:
	var parameters := _parameters("bench_product")

	assert_int(parameters.index_of(_case("bench_product [size=2, text=a, factor=0.5]", 2))).is_equal(2)
	assert_int(parameters.index_of(_case("bench_product [size=2, text=a, factor=0.5]", 0))).is_equal(2)
	assert_int(parameters.index_of(_case("bench_product [size=3, text=a, factor=0.5]", 2))).is_equal(-1)
	assert_int(_parameters("bench_without_parameters").index_of(_case("bench_without_parameters", -1))).is_equal(0)


func test_index_of_equal_names() -> void:
	var parameters := _parameters("bench_equal_names")
	var display_name := parameters.display_name(0)

	assert_int(parameters.index_of(_case(display_name, 1))).is_equal(1)
	assert_int(parameters.index_of(_case(display_name, 0))).is_equal(0)
	assert_int(parameters.index_of(_case(display_name, 5))).is_equal(0)
#endregion


#region apply
func test_apply_to() -> void:
	var suite := _suite()

	_parameters("bench_product").apply_to(suite, 3)

	assert_int(suite.get("size")).is_equal(2)
	assert_str(suite.get("text")).is_equal("b")
	assert_float(suite.get("factor")).is_equal(0.5)


func test_apply_int_to_float_member() -> void:
	var suite := _suite()
	var parameters := _parameters("bench_int_for_float")

	parameters.apply_to(suite, 0)

	assert_bool(parameters.is_valid()).is_true()
	assert_float(suite.get("factor")).is_equal(2.0)


func test_apply_enum() -> void:
	var suite := _suite()

	_parameters("bench_enum").apply_to(suite, 1)

	assert_int(suite.get("mode")).is_equal(1)


func test_apply_untyped_lists_to_typed_arrays() -> void:
	var suite := _suite()
	var parameters := _parameters("bench_typed_arrays")

	parameters.apply_to(suite, 0)

	assert_array(parameters.errors).is_empty()
	assert_array(suite.get("numbers")).contains_exactly([1, 2])
	assert_array(suite.get("ratios")).contains_exactly([1.0, 0.5])
	assert_int(parameters.count()).is_equal(2)


func test_apply_untyped_containers() -> void:
	var suite := _suite()

	_parameters("bench_containers").apply_to(suite, 0)

	assert_array(suite.get("list")).contains_exactly([1, "a"])
	assert_dict(suite.get("lookup")).is_equal({ "a": 1 })


func test_apply_objects() -> void:
	var suite := _suite()
	var parameters := _parameters("bench_null_object")

	parameters.apply_to(suite, 1)

	assert_array(parameters.errors).is_empty()
	assert_object(suite.get("node")).is_null()
	assert_object(suite.get("statistics")).is_instanceof(GdUnitBenchmarkStatistics)


func test_apply_copies_of_containers() -> void:
	var first := _suite()
	var second := _suite()
	var parameters := _parameters("bench_containers")

	parameters.apply_to(first, 0)
	var list: Array = first.get("list")
	list.clear()
	var lookup: Dictionary = first.get("lookup")
	lookup.clear()
	parameters.apply_to(second, 0)

	assert_array(second.get("list")).contains_exactly([1, "a"])
	assert_dict(second.get("lookup")).is_equal({ "a": 1 })


func test_invalid_value_never_set() -> void:
	var suite := _suite()
	var parameters := _parameters("bench_wrong_value")

	for index in parameters.count():
		parameters.apply_to(suite, index)
		assert_int(suite.get("size")).is_equal(10)
#endregion


#region validation
func test_no_dictionary() -> void:
	var parameters := _parameters("bench_no_dictionary")

	assert_array(parameters.errors) \
		.contains_exactly([_error("bench_no_dictionary", 73, "Invalid 'parameters', a dictionary of member names to value lists expected.")])
	assert_array(_combinations(parameters)).contains_exactly([{}])


func test_unknown_member() -> void:
	assert_array(_parameters("bench_unknown_member").errors) \
		.contains_exactly([_error("bench_unknown_member", 77, "Parameter 'sizes' is not a member of the suite.")])


func test_untyped_member() -> void:
	assert_array(_parameters("bench_untyped_member").errors) \
		.contains_exactly([_error("bench_untyped_member", 81, "Parameter 'untyped_value' is an untyped member, a typed member expected.")])


func test_value_without_list() -> void:
	var parameters := _parameters("bench_no_list")

	assert_array(parameters.errors).contains_exactly([_error("bench_no_list", 85, "Parameter 'size' requires a list of values.")])
	assert_array(_combinations(parameters)).contains_exactly([{}])


func test_empty_list() -> void:
	var parameters := _parameters("bench_empty_list")

	assert_array(parameters.errors).contains_exactly([_error("bench_empty_list", 89, "Parameter 'size' requires a list of values.")])
	assert_int(parameters.count()).is_equal(1)


func test_wrong_value() -> void:
	var parameters := _parameters("bench_wrong_value")

	assert_array(parameters.errors).contains_exactly([
		_error("bench_wrong_value", 93, "Invalid value 'ten' at index 1 of parameter 'size', int expected."),
		_error("bench_wrong_value", 93, "Invalid value '2.5' at index 2 of parameter 'size', int expected."),
	])
	assert_int(parameters.count()).is_equal(3)
	assert_str(parameters.display_name(1)).is_equal("bench_wrong_value [size=ten]")


func test_wrong_class() -> void:
	var errors := _parameters("bench_wrong_class").errors

	assert_array(errors).has_size(2)
	assert_str(errors[0]).starts_with(_error("bench_wrong_class", 97, "Invalid value '<RefCounted#")) \
		.ends_with("' at index 0 of parameter 'statistics', GdUnitBenchmarkStatistics expected.")
	assert_str(errors[1]).is_equal(_error("bench_wrong_class", 97, "Invalid value '1' at index 0 of parameter 'node', Node2D expected."))


func test_wrong_elements() -> void:
	var errors := _parameters("bench_wrong_elements").errors

	assert_array(errors).has_size(3)
	assert_str(errors[0]) \
		.is_equal(_error("bench_wrong_elements", 101, "Invalid value '[1, \"a\"]' at index 0 of parameter 'numbers', Array[int] expected."))
	assert_str(errors[1]).ends_with("at index 0 of parameter 'nodes', Array[Node] expected.")
	assert_str(errors[2]).ends_with("Invalid value '[1]' at index 0 of parameter 'suites', Array[GdUnitBenchmarkSuite] expected.")


func test_wrong_dictionary() -> void:
	assert_array(_parameters("bench_wrong_dictionary").errors).contains_exactly([
		_error("bench_wrong_dictionary", 105, "Invalid value '{ \"a\": 1 }' at index 0 of parameter 'typed_lookup', Dictionary[String, int] expected."),
	])
#endregion


func _case(display_name: String, index: int) -> GdUnitTestCase:
	var benchmark_case := GdUnitTestCase.new()
	benchmark_case.display_name = display_name
	benchmark_case.attribute_index = index
	return benchmark_case


func _error(function_name: String, line: int, message: String) -> String:
	return "%s() at %s:%d: %s" % [function_name, SUITE, line, message]


func _combinations(parameters: GdUnitBenchmarkParameters) -> Array:
	return range(parameters.count()).map(parameters.combination)


func _suite() -> GdUnitBenchmarkSuite:
	var script: GDScript = load(SUITE)
	return auto_free(script.new())


func _parameters(function_name: String) -> GdUnitBenchmarkParameters:
	var script: GDScript = load(SUITE)
	var descriptors := GdScriptParser.new().get_function_descriptors(script, [function_name])
	return GdUnitBenchmarkParameters.of(script, GdUnitBenchmarkConfig.of(script, descriptors[0]))

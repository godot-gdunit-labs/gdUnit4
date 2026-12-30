extends GdUnitBenchmarkSuite
## Measures the asserts, the failing ones up to the rendered failure message.

var size := 0
var _asserts: GdUnitTestSuite
var _context: GdUnitExecutionContext
var _outer_context: GdUnitExecutionContext
var _thread_context: GdUnitThreadContext
var _text := ""
var _other_text := ""
var _numbers := []
var _other_numbers := []
var _dictionary := {}
var _other_dictionary := {}
var _object := _new_resource("current")
var _other_object := _new_resource("expected")
var _objects: Array[Resource] = []


func setup() -> void:
	_create_values()
	_asserts = auto_free(GdUnitTestSuite.new())
	_context = GdUnitExecutionContext.new("benchmark")
	_thread_context = GdUnitThreadManager.get_current_context()
	_outer_context = _thread_context.get_execution_context()
	_thread_context.set_execution_context(_context)
	Engine.set_meta(GdUnitConstants.EXPECT_ASSERT_REPORT_FAILURES, true)


func cleanup() -> void:
	Engine.remove_meta(GdUnitConstants.EXPECT_ASSERT_REPORT_FAILURES)
	_thread_context.clear_assert()
	_thread_context.set_execution_context(_outer_context)
	_context.dispose()


func bench_success() -> void:
	_asserts.assert_int(1).is_equal(1)
	_thread_context.clear_assert()


func bench_fail_int() -> void:
	_asserts.assert_int(1).is_equal(2)
	_thread_context.clear_assert()


func bench_fail_object() -> void:
	_asserts.assert_object(_object).is_same(_other_object)
	_thread_context.clear_assert()


func bench_fail_string(_parameters := { "size": [1, 2000] }) -> void:
	_asserts.assert_str(_text).is_equal(_other_text)
	_thread_context.clear_assert()


func bench_fail_array(_parameters := { "size": [10, 1000] }) -> void:
	_asserts.assert_array(_numbers).is_equal(_other_numbers)
	_thread_context.clear_assert()


func bench_fail_array_of_objects(_parameters := { "size": [10, 100] }) -> void:
	_asserts.assert_array(_objects).contains([_other_object])
	_thread_context.clear_assert()


func bench_fail_dictionary(_parameters := { "size": [10, 200] }) -> void:
	_asserts.assert_dict(_dictionary).is_equal(_other_dictionary)
	_thread_context.clear_assert()


## The other values differ in the middle only.
func _create_values() -> void:
	var middle := floori(size / 2.0)
	for index in size:
		var line := "line %d" % index
		var is_middle := index == middle
		_text += line + "\n"
		_other_text += (line + " changed" if is_middle else line) + "\n"
		_numbers.append(index)
		_other_numbers.append(-1 if is_middle else index)
		_dictionary[line] = index
		_other_dictionary[line] = -1 if is_middle else index
		_objects.append(_new_resource(line))


static func _new_resource(resource_name: String) -> Resource:
	var resource := Resource.new()
	resource.resource_name = resource_name
	return resource

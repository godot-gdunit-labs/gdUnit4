@tool
class_name GdUnitBenchmarkParameters
extends RefCounted
## The parameter combinations of a benchmark function, resolved from its [code]parameters[/code] argument.[br]
## Without parameters there is one empty combination.

static var _instance_id := RegEx.create_from_string("<(\\w+)#-?\\d+>")

## The resolved value lists by member name.
var values := {}
var errors := PackedStringArray()
var _config: GdUnitBenchmarkConfig
var _combinations: Array[Dictionary] = [{}]


static func of(script: GDScript, config: GdUnitBenchmarkConfig) -> GdUnitBenchmarkParameters:
	var parameters := GdUnitBenchmarkParameters.new()
	parameters._config = config
	if not config.parameters_source.is_empty():
		parameters._read(script)
	return parameters


func is_valid() -> bool:
	return errors.is_empty()


func count() -> int:
	return _combinations.size()


func combination(index: int) -> Dictionary:
	return _combinations[index]


## The combination of a discovered case, [code]-1[/code] if the parameters changed since the discovery.[br]
## Found by name, because the order may have changed too. The index decides between equal names.
func index_of(benchmark_case: GdUnitTestCase) -> int:
	var found := -1
	for index in count():
		if display_name(index) != benchmark_case.display_name:
			continue
		if index == benchmark_case.attribute_index:
			return index
		if found == -1:
			found = index
	return found


## The value as text without the instance id of objects, it is different in every process.
static func value_text(value: Variant) -> String:
	return _instance_id.sub(str(value), "<$1>", true)


## The function name followed by the parameter values, e.g. [code]bench_find [size=10][/code].
func display_name(index: int) -> String:
	if values.is_empty():
		return _config.function_name
	var pairs := PackedStringArray()
	for key: String in _combinations[index]:
		@warning_ignore("return_value_discarded")
		pairs.append("%s=%s" % [key, value_text(_combinations[index][key])])
	return "%s [%s]" % [_config.function_name, ", ".join(pairs)]


## Sets copies of the combination values on the members of the suite, nothing if one of the parameters is invalid.
func apply_to(suite: Object, index: int) -> void:
	if not is_valid():
		return
	var member_values := _combinations[index].duplicate(true)
	for key: String in member_values:
		suite.set(key, member_values[key])


func _read(script: GDScript) -> void:
	var resolved: Variant = GdUnitExpressionRunner.new().execute(script, _config.parameters_source)
	if typeof(resolved) != TYPE_DICTIONARY:
		_add_error("Invalid 'parameters', a dictionary of member names to value lists expected.")
		return
	var value_lists: Dictionary = resolved
	var members := _script_members(script)
	var suite: Object = script.new()
	for key: Variant in value_lists:
		var member_name := str(key)
		if not _check_member(member_name, members):
			continue
		if typeof(value_lists[key]) != TYPE_ARRAY or value_lists[key] == []:
			_add_error("Parameter '%s' requires a list of values." % member_name)
			continue
		var value_list: Array = value_lists[key]
		var member: Dictionary = members[member_name]
		values[member_name] = _read_values(value_list, member, suite.get(member_name))
	suite.free()
	for key: String in values:
		_add_dimension(key)


func _check_member(member_name: String, members: Dictionary) -> bool:
	if not members.has(member_name):
		_add_error("Parameter '%s' is not a member of the suite." % member_name)
		return false
	if members[member_name]["type"] == TYPE_NIL:
		_add_error("Parameter '%s' is an untyped member, a typed member expected." % member_name)
		return false
	return true


func _read_values(value_list: Array, member: Dictionary, current: Variant) -> Array:
	var member_values := []
	for index in value_list.size():
		var value: Variant = value_list[index]
		if _fits(value, member, current):
			member_values.append(_convert(value, current))
			continue
		member_values.append(value)
		_add_error("Invalid value '%s' at index %d of parameter '%s', %s expected." % [value, index, member["name"], _type_name(member)])
	return member_values


func _add_dimension(key: String) -> void:
	var combinations: Array[Dictionary] = []
	for base in _combinations:
		for value: Variant in values[key]:
			combinations.append(base.merged({ key: value }))
	_combinations = combinations


func _add_error(message: String) -> void:
	@warning_ignore("return_value_discarded")
	errors.append(GdUnitBenchmarkConfig.format_error(_config.function_name, _config.source_path, _config.line, message))


static func _script_members(script: GDScript) -> Dictionary:
	var members := {}
	for property in script.get_script_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			members[property["name"]] = property
	return members


## [method Object.set] rejects a value of the wrong type without an error or converts it to a default value.
static func _fits(value: Variant, member: Dictionary, current: Variant) -> bool:
	var member_type: int = member["type"]
	if member_type == TYPE_OBJECT:
		var member_class: String = member["class_name"]
		return _fits_class(value, member_class)
	if not _fits_type(value, member_type):
		return false
	if member_type == TYPE_ARRAY:
		var list: Array = value
		var typed_list: Array = current
		return not typed_list.is_typed() or list.all(_fits_element.bind(typed_list))
	if member_type == TYPE_DICTIONARY:
		var dictionary: Dictionary = value
		var typed_dictionary: Dictionary = current
		return not typed_dictionary.is_typed() or dictionary.is_same_typed(typed_dictionary)
	return true


static func _fits_type(value: Variant, type: int) -> bool:
	return typeof(value) == type or (type == TYPE_FLOAT and typeof(value) == TYPE_INT)


static func _fits_element(value: Variant, typed_list: Array) -> bool:
	if typed_list.get_typed_builtin() != TYPE_OBJECT:
		return _fits_type(value, typed_list.get_typed_builtin())
	var element_script: Script = typed_list.get_typed_script()
	if element_script != null:
		return value == null or is_instance_of(value, element_script)
	return _fits_class(value, typed_list.get_typed_class_name())


static func _fits_class(value: Variant, expected_class: String) -> bool:
	if value == null:
		return true
	if typeof(value) != TYPE_OBJECT:
		return false
	var object: Object = value
	var script: Script = object.get_script()
	while script != null:
		if script.get_global_name() == expected_class:
			return true
		script = script.get_base_script()
	return object.is_class(expected_class)


static func _convert(value: Variant, current: Variant) -> Variant:
	if typeof(value) != TYPE_ARRAY:
		return value
	var typed_list: Array = current
	var list: Array = value
	if list.is_same_typed(typed_list) or not typed_list.is_typed():
		return list
	var converted := Array([], typed_list.get_typed_builtin(), typed_list.get_typed_class_name(), typed_list.get_typed_script())
	converted.assign(list)
	return converted


static func _type_name(member: Dictionary) -> String:
	var member_type: int = member["type"]
	if member_type == TYPE_OBJECT:
		return member["class_name"]
	if member["hint"] == PROPERTY_HINT_ARRAY_TYPE:
		return "Array[%s]" % member["hint_string"]
	if member["hint"] == PROPERTY_HINT_DICTIONARY_TYPE:
		return "Dictionary[%s]" % str(member["hint_string"]).replace(";", ", ")
	return type_string(member_type)

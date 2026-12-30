class_name GdUnitBenchmarkConfig
extends RefCounted
## The configuration of a benchmark function or [code]setup()[/code], read from its default arguments.[br]
## Validation errors name the function and line, they fail the benchmark without running it.

const ARGUMENT_TYPES := {
	"rounds": TYPE_INT,
	"warmup": TYPE_INT,
	"baseline": TYPE_BOOL,
	"input": TYPE_CALLABLE,
	"parameters": TYPE_DICTIONARY,
	"do_skip": TYPE_BOOL,
	"skip_reason": TYPE_STRING,
}
const INPUT_SLOT := ""
const INVALID := "<invalid>"

var function_name := ""
var source_path := ""
var line := -1
var rounds := 10
var warmup := 3
var baseline := false
var input := ""
var parameters_source := ""
var do_skip := false
var skip_reason := ""
## The body contains an [code]await[/code].
var is_async := false
var errors := PackedStringArray()
var _arguments: Array[String] = []
var _signature := ""


static func of(script: GDScript, descriptor: GdFunctionDescriptor) -> GdUnitBenchmarkConfig:
	var config := GdUnitBenchmarkConfig.new()
	config.function_name = descriptor.name()
	config.source_path = descriptor.source_path()
	config.line = descriptor.begin_line()
	config.is_async = descriptor.is_coroutine()
	config._signature = _read_signature(script, descriptor)
	config._read(script, _method_info(script, descriptor.name()), _default_sources(config._signature))
	return config


## Fails every baseline after the first one.
static func check_baselines(configs: Array[GdUnitBenchmarkConfig]) -> void:
	var first: GdUnitBenchmarkConfig = null
	for config in configs:
		if not config.baseline:
			continue
		if first == null:
			first = config
		else:
			config._add_error("Second baseline, '%s()' is already the baseline." % first.function_name)


## Errors for every Godot virtual method the suite or a base script overrides, they fail every benchmark of the suite.
static func suite_errors(script: GDScript) -> PackedStringArray:
	var virtual_methods := {}
	for method in ClassDB.class_get_method_list(script.get_instance_base_type()):
		if method["flags"] & METHOD_FLAG_VIRTUAL:
			virtual_methods[method["name"]] = true
	var overridden := PackedStringArray()
	for method in script.get_script_method_list():
		var method_name: String = method["name"]
		if virtual_methods.has(method_name) and not overridden.has(method_name):
			@warning_ignore("return_value_discarded")
			overridden.append(method_name)
	var suite_error_messages := PackedStringArray()
	if overridden.is_empty():
		return suite_error_messages
	for descriptor in GdScriptParser.new().get_function_descriptors(script, overridden):
		@warning_ignore("return_value_discarded")
		suite_error_messages.append(format_error(descriptor.name(), descriptor.source_path(), descriptor.begin_line(),
			"Overrides the Godot virtual method '%s()', benchmark suites must not." % descriptor.name()))
	return suite_error_messages


func has_input() -> bool:
	return not input.is_empty()


func is_valid() -> bool:
	return errors.is_empty()


## One value per declared argument in declaration order, the [code]input[/code] slot is [code]null[/code].
func call_arguments(instance: Object, parameters: Dictionary = {}) -> Array:
	var values := {
		"rounds": rounds,
		"warmup": warmup,
		"baseline": baseline,
		"input": Callable(instance, input) if has_input() else Callable(),
		"parameters": parameters,
		"do_skip": do_skip,
		"skip_reason": skip_reason,
	}
	var arguments := []
	for argument in _arguments:
		arguments.append(values.get(argument))
	return arguments


## The declared arguments without their default values, [code]rounds: int[/code] for [code]rounds := 10[/code].
func argument_declarations() -> PackedStringArray:
	var declarations := PackedStringArray()
	var parser := GdScriptParser.new()
	var remaining := _signature.substr(_signature.find("(") + 1)
	var argument := ","
	while argument.ends_with(","):
		argument = parser._parse_end_function(remaining)
		remaining = remaining.substr(argument.length())
		var declaration := argument.left(-1).get_slice("=", 0).strip_edges()
		if declaration.ends_with(":"):
			var argument_name := declaration.trim_suffix(":").strip_edges()
			var type: int = ARGUMENT_TYPES[argument_name.trim_prefix("_")]
			declaration = "%s: %s" % [argument_name, type_string(type)]
		if not declaration.is_empty():
			@warning_ignore("return_value_discarded")
			declarations.append(declaration)
	return declarations


func _read(script: GDScript, method: Dictionary, sources: Dictionary) -> void:
	if method["return"]["type"] != TYPE_NIL or method["return"]["usage"] != 0:
		_add_error("Return type '-> void' required.")

	var args: Array = method["args"]
	var defaults: Array = method["default_args"]
	var first_default := args.size() - defaults.size()
	var values := {}
	var without_default: Array[String] = []
	for index in args.size():
		var arg_name: String = args[index]["name"]
		var config_name := arg_name.trim_prefix("_")
		if index < first_default:
			without_default.append(arg_name)
			_arguments.append(INPUT_SLOT)
		elif not ARGUMENT_TYPES.has(config_name):
			_add_error("Unknown argument '%s'." % arg_name)
			_arguments.append(INVALID)
		elif _arguments.has(config_name):
			_add_error("Duplicate argument '%s'." % arg_name)
			_arguments.append(INVALID)
		else:
			_arguments.append(config_name)
			var source: String = sources.get(arg_name, "")
			values[config_name] = _value_of(script, config_name, defaults[index - first_default], source)
	_apply(script, values)
	_check_without_default(without_default)


func _value_of(script: GDScript, config_name: String, default_value: Variant, source: String) -> Variant:
	if config_name == "input" or config_name == "parameters":
		return source
	if default_value != null:
		return default_value
	if source.is_empty():
		return null
	return GdUnitExpressionRunner.new().execute(script, source)


func _apply(script: GDScript, values: Dictionary) -> void:
	for config_name: String in values:
		var value: Variant = values[config_name]
		var expected_type: int = ARGUMENT_TYPES[config_name]
		if config_name == "input":
			if not _has_script_method(script, str(value)):
				_add_error("Invalid value '%s' of 'input', a function of the suite expected." % value)
				continue
		elif config_name != "parameters" and typeof(value) != expected_type:
			_add_error("Invalid value '%s' of '%s', %s expected." % [value, config_name, type_string(expected_type)])
			continue
		elif config_name == "rounds" and value < 1:
			_add_error("Invalid value '%s' of 'rounds', at least 1 expected." % value)
			continue
		set("parameters_source" if config_name == "parameters" else config_name, value)


func _check_without_default(arg_names: Array[String]) -> void:
	if not has_input():
		for arg_name in arg_names:
			_add_error("Argument '%s' without default requires 'input'." % arg_name)
		return
	if arg_names.is_empty():
		_add_error("'input' requires a first argument without default.")
	for arg_name: String in arg_names.slice(1):
		_add_error("Argument '%s' without default, 'input' fills only the first argument." % arg_name)


func _add_error(message: String) -> void:
	@warning_ignore("return_value_discarded")
	errors.append(error_message(message))


## The message with function and line of the benchmark.
func error_message(message: String) -> String:
	return format_error(function_name, source_path, line, message)


static func format_error(p_function_name: String, p_source_path: String, p_line: int, message: String) -> String:
	return "%s() at %s:%d: %s" % [p_function_name, p_source_path, p_line, message]


static func _method_info(script: GDScript, method_name: String) -> Dictionary:
	for method in script.get_script_method_list():
		if method["name"] == method_name:
			return method
	return {}


static func _has_script_method(script: GDScript, method_name: String) -> bool:
	return not _method_info(script, method_name).is_empty()


static func _read_signature(script: GDScript, descriptor: GdFunctionDescriptor) -> String:
	var source_script := script
	while source_script != null and source_script.resource_path != descriptor.source_path():
		source_script = source_script.get_base_script()
	if source_script == null or descriptor.begin_line() < 1:
		return ""
	return GdScriptParser.new().extract_func_signature(source_script.source_code.split("\n"), descriptor.begin_line() - 1)


static func _default_sources(signature: String) -> Dictionary:
	var sources := {}
	for argument in GdScriptParser.new()._parse_function_arguments(signature):
		if argument["value"] != GdFunctionArgument.UNDEFINED:
			sources[argument["name"]] = argument["value"]
	return sources

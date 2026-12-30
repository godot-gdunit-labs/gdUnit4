class_name GdUnitBenchmarkErrorLogger
extends Logger
## Collects the errors that fail a benchmark, [method @GlobalScope.push_error], script and engine errors.[br]
## Godot calls it from any thread.

var _errors := PackedStringArray()
var _mutex := Mutex.new()


func has_errors() -> bool:
	return not errors().is_empty()


## The errors with function and line, equal errors once.
func errors() -> PackedStringArray:
	_mutex.lock()
	var collected := _errors.duplicate()
	_mutex.unlock()
	return collected


func add_error(message: String) -> void:
	_mutex.lock()
	if not _errors.has(message):
		@warning_ignore("return_value_discarded")
		_errors.append(message)
	_mutex.unlock()


func _log_error(
	_function: String,
	_file: String,
	_line: int,
	code: String,
	rationale: String,
	_editor_notify: bool,
	error_type: int,
	script_backtraces: Array[ScriptBacktrace]) -> void:

	if error_type != ErrorType.ERROR_TYPE_ERROR and error_type != ErrorType.ERROR_TYPE_SCRIPT:
		return
	var message := code if rationale.is_empty() else rationale
	var frames := GdUnitStackTrace.from_script_backtraces(script_backtraces).get_frames()
	if not frames.is_empty():
		message = GdUnitBenchmarkConfig.format_error(frames[0]._function, frames[0]._source, frames[0]._line, message)
	add_error(message)


func _log_message(_message: String, _error: bool) -> void:
	pass

extends GdUnitBenchmarkSuite
@warning_ignore_start("unused_parameter", "untyped_declaration", "shadowed_variable")


class Level:
	extends Node

	var size := 1


var size := 1


func bench_without_arguments() -> void:
	pass


func bench_configuration(
	rounds := 1, _warmup := 0, baseline := false, do_skip := false, skip_reason := "a, b = (c", parameters := {"size": [1, 2]}) -> void:
	pass


func bench_typed_defaults(values: Array[int], _rounds: int = 1, input: Callable = _numbers) -> void:
	pass


func bench_untyped(values, _input = _numbers, rounds = 1) -> void:
	pass


func bench_shadowing(size: Array[int], _input := _numbers) -> void:
	pass


func bench_inner_class(level: Level, _input := _new_level) -> void:
	pass


func bench_typed_dictionary(lookup: Dictionary[String, Array], _input := _lookup) -> void:
	pass


func bench_multi_line(
	_values: Array, # the values, with a comment
	_skip_reason := "%s (%d)" % ["a", 1],

	_input := _numbers,
	_parameters := {
		"size": [1, 2],
	},
) -> void:
	pass


func _numbers() -> Array[int]:
	return [1, 2]


func _new_level() -> Level:
	return Level.new()


func _lookup() -> Dictionary[String, Array]:
	return {"a": [1]}

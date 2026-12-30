extends GdUnitBenchmarkSuite
@warning_ignore_start("unused_parameter")
const ROUNDS := 7

var _skip := true


func bench_defaults() -> void:
	pass


func bench_all(rounds := 20, warmup := 5, baseline := true, parameters := {"size": [10, 100]}, do_skip := true, skip_reason := "not now") -> void:
	pass


func bench_all_prefixed(_rounds := 20, _warmup := 5, _baseline := true, _parameters := {"size": [10, 100]}, _do_skip := true, _skip_reason := "not now") -> void:
	pass


func bench_input(values: Array, input := _values) -> void:
	pass


func bench_input_prefixed(_values_arg: Array, _input := _values) -> void:
	pass


func bench_expressions(rounds := ROUNDS * 2, do_skip := _skip and OS.get_name() != "", skip_reason := "on " + OS.get_name()) -> void:
	pass


func bench_order(values: Array, skip_reason := "why", parameters := {"a": [1]}, input := _values, rounds := 4, do_skip := false, warmup := 2, baseline := false) -> void:
	pass


func _values() -> Array:
	return [3, 1, 2]


func _get_values() -> Array:
	return []


func _process_values() -> void:
	pass

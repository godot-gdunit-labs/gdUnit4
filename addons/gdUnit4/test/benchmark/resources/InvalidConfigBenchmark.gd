extends GdUnitBenchmarkSuite
@warning_ignore_start("unused_parameter")

func bench_unknown(rounds := 1, size := 10) -> void:
	pass


func bench_unknown_prefixed(_size := 10) -> void:
	pass


func bench_duplicate(rounds := 1, _rounds := 2) -> void:
	pass


func bench_baseline_a(baseline := true) -> void:
	pass


func bench_baseline_b(_baseline := true) -> void:
	pass


func bench_without_input(values: Array) -> void:
	pass


func bench_input_without_argument(input := _values) -> void:
	pass


func bench_input_two_arguments(values: Array, more: Array, input := _values) -> void:
	pass


func bench_invalid_input(input := func() -> Array: return []) -> void:
	pass


func bench_invalid_value(rounds := "ten") -> void:
	pass


@warning_ignore("untyped_declaration")
func bench_no_return_type():
	pass


func bench_variant() -> Variant:
	return null


func bench_int() -> int:
	return 0


func bench_void() -> void:
	pass


func bench_no_rounds(rounds := 0) -> void:
	pass


func bench_one_round(rounds := 1, warmup := 0) -> void:
	pass


func _values() -> Array:
	return []

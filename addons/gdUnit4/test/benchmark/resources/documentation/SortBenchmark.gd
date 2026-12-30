extends GdUnitBenchmarkSuite

var size := 10
var _values := []


func setup() -> void:
	_values = range(size)
	_values.shuffle()


func bench_sort(values: Array, _baseline := true, _parameters := { "size": [10, 1000] }, _input := _shuffled) -> void:
	values.sort()


func bench_sort_custom(values: Array, _parameters := { "size": [10, 1000] }, _input := _shuffled) -> void:
	values.sort_custom(func(a: int, b: int) -> bool: return a < b)


func _shuffled() -> Array:
	return _values.duplicate()

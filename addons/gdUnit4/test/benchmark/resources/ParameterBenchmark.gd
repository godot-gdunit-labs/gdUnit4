extends GdUnitBenchmarkSuite

enum Mode { FAST, SLOW }

const SIZES := [10, 100]

var size := 10
var factor: float = 1.0
var text := ""
var mode := Mode.FAST
var numbers: Array[int] = []
var ratios: Array[float] = []
var nodes: Array[Node] = []
var suites: Array[GdUnitBenchmarkSuite] = []
var list := []
var lookup := {}
var typed_lookup: Dictionary[String, int] = {}
var node: Node2D
var statistics: GdUnitBenchmarkStatistics
var untyped_value: Variant = 1

var _by_property := {"size": [1, 2, 3]}


func bench_without_parameters() -> void:
	pass


func bench_empty(_parameters := {}) -> void:
	pass


func bench_inline(_parameters := {"size": [10, 100]}) -> void:
	pass


func bench_inline_expression(_parameters := {"size": SIZES, "text": ["a".to_upper(), "b, c"]}) -> void:
	pass


func bench_property(_parameters := _by_property) -> void:
	pass


func bench_function(_parameters := _sizes(3)) -> void:
	pass


func bench_product(_parameters := {"size": [1, 2], "text": ["a", "b"], "factor": [0.5]}) -> void:
	pass


func bench_int_for_float(_parameters := {"factor": [2, 0.5]}) -> void:
	pass


func bench_enum(_parameters := {"mode": [Mode.FAST, Mode.SLOW]}) -> void:
	pass


func bench_typed_arrays(_parameters := {"numbers": [[1, 2], []], "ratios": [[1, 0.5]]}) -> void:
	pass


func bench_containers(_parameters := {"list": [[1, "a"]], "lookup": [{"a": 1}]}) -> void:
	pass


func bench_null_object(_parameters := {"node": [null], "statistics": [null, GdUnitBenchmarkStatistics.new()]}) -> void:
	pass


func bench_no_dictionary(_parameters := [1, 2]) -> void:
	pass


func bench_unknown_member(_parameters := {"sizes": [1]}) -> void:
	pass


func bench_untyped_member(_parameters := {"untyped_value": [1]}) -> void:
	pass


func bench_no_list(_parameters := {"size": 10}) -> void:
	pass


func bench_empty_list(_parameters := {"size": []}) -> void:
	pass


func bench_wrong_value(_parameters := {"size": [10, "ten", 2.5]}) -> void:
	pass


func bench_wrong_class(_parameters := {"statistics": [RefCounted.new()], "node": [1]}) -> void:
	pass


func bench_wrong_elements(_parameters := {"numbers": [[1, "a"]], "nodes": [[RefCounted.new()]], "suites": [[1]]}) -> void:
	pass


func bench_wrong_dictionary(_parameters := {"typed_lookup": [{"a": 1}]}) -> void:
	pass


func bench_equal_names(_parameters := {"suites": [[RefCounted.new()], [RefCounted.new()]]}) -> void:
	pass


func _sizes(count: int) -> Dictionary:
	return {"size": range(count)}

extends GdUnitBenchmarkSuite

static var parameter_reads := 0

var size := 1
var calls := 0
var duration_usec := 0
var input_ids: Array[int] = []
var received_ids: Array[int] = []


func bench_call(_rounds := 3, _warmup := 2) -> void:
	calls += 1
	GdUnitBenchmarkFakeClock.advance(duration_usec)


func bench_slow_first_call(_rounds := 1, _warmup := 1) -> void:
	calls += 1
	GdUnitBenchmarkFakeClock.advance(60_000 if calls == 1 else duration_usec)


func bench_growing(_rounds := 3, _warmup := 2) -> void:
	calls += 1
	GdUnitBenchmarkFakeClock.advance(50_000 + calls)


func bench_input(value: Object, _input := _new_input, _rounds := 1, _warmup := 0) -> void:
	received_ids.append(value.get_instance_id())
	GdUnitBenchmarkFakeClock.advance(duration_usec)


func bench_error_in_probe_call(_rounds := 3, _warmup := 0) -> void:
	calls += 1
	push_error("probe call")


func bench_error_in_calibration(_rounds := 3, _warmup := 0) -> void:
	calls += 1
	GdUnitBenchmarkFakeClock.advance(1)
	if calls == 5:
		push_error("calibration")


func bench_error_in_second_round(_rounds := 3, _warmup := 0) -> void:
	calls += 1
	GdUnitBenchmarkFakeClock.advance(50_000)
	if calls == 3:
		push_error("second round")


func bench_parameters(_parameters := _sizes(), _rounds := 2, _warmup := 1) -> void:
	calls += 1
	GdUnitBenchmarkFakeClock.advance(50_000)


func bench_fast(_rounds := 2, _warmup := 1) -> void:
	for i in 200:
		size += i


func bench_fast_input(values: Array, _input := _shuffled, _rounds := 2, _warmup := 1) -> void:
	values.sort()


func _new_input() -> Object:
	GdUnitBenchmarkFakeClock.advance(999)
	var value := _new_value(input_ids.size() % 3)
	input_ids.append(value.get_instance_id())
	return value


func _new_value(kind: int) -> Object:
	if kind == 0:
		var node := Node.new()
		add_child(node)
		return node
	return Object.new() if kind == 1 else RefCounted.new()


func _sizes() -> Dictionary:
	parameter_reads += 1
	return {"size": [1]}


func _shuffled() -> Array:
	return range(200, 0, -1)

extends GdUnitBenchmarkSuite

static var calls: Array[String] = []

var _count := 0


func bench_one_await(_rounds := 2, _warmup := 0) -> void:
	calls.append("begin")
	GdUnitBenchmarkFakeClock.advance(20_000)
	await get_tree().process_frame
	GdUnitBenchmarkFakeClock.advance(40_000)
	calls.append("end")


func bench_several_awaits(_rounds := 2, _warmup := 0) -> void:
	await get_tree().process_frame
	await _advance_after_frame()
	await get_tree().process_frame
	GdUnitBenchmarkFakeClock.advance(10_000)


func bench_awaits_every_second_call(_rounds := 1, _warmup := 0) -> void:
	_count += 1
	if _count % 2 == 0:
		await get_tree().process_frame
		GdUnitBenchmarkFakeClock.advance(8000)
	GdUnitBenchmarkFakeClock.advance(1000)


func bench_input(node: Node, _input := _new_node, _rounds := 1, _warmup := 0) -> void:
	GdUnitBenchmarkFakeClock.advance(50_000)
	await get_tree().process_frame
	calls.append("valid" if is_instance_valid(node) else "freed")


func bench_error_after_await(_rounds := 2, _warmup := 0) -> void:
	GdUnitBenchmarkFakeClock.advance(50_000)
	await get_tree().process_frame
	push_error("after await")


func bench_not_recognized(_rounds := 2, _warmup := 0) -> void:
	GdUnitBenchmarkFakeClock.advance(50_000)
	await get_tree().process_frame  # the next await
	calls.append("end")


@warning_ignore("missing_await")
func bench_coroutine_without_await(_rounds := 1, _warmup := 0) -> void:
	GdUnitBenchmarkFakeClock.advance(50_000)
	_advance_after_frame()


func bench_await_in_lambda(_rounds := 1, _warmup := 0) -> void:
	GdUnitBenchmarkFakeClock.advance(50_000)
	var _wait := func() -> void:
		await get_tree().process_frame


func cleanup() -> void:
	calls.append("cleanup")


func _advance_after_frame() -> void:
	await get_tree().process_frame
	GdUnitBenchmarkFakeClock.advance(40_000)


func _new_node() -> Node:
	return Node.new()

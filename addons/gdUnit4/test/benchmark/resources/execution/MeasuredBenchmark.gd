extends GdUnitBenchmarkSuite

var calls := 0


func bench_growing(_rounds := 3, _warmup := 2) -> void:
	calls += 1
	GdUnitBenchmarkFakeClock.advance(calls)


func bench_error_in_second_round(_rounds := 3, _warmup := 0) -> void:
	calls += 1
	if calls == 2:
		push_error("second round")

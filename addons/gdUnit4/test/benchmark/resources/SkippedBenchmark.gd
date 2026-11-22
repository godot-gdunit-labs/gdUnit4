extends GdUnitBenchmarkSuite


func setup(_do_skip := OS.get_name() != "", _skip_reason := "No threads on the web") -> void:
	pass


func bench_skipped(_do_skip := true, _skip_reason := "Not on this platform") -> void:
	pass

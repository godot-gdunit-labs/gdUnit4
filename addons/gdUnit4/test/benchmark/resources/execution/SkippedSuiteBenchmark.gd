extends GdUnitBenchmarkSuite

static var instances := 0

var created := _count()


func setup(_do_skip := OS.get_name() != "", _skip_reason := "No threads on the web") -> void:
	pass


func bench_run() -> void:
	pass


func _count() -> int:
	instances += 1
	return instances

extends GdUnitBenchmarkSuite

var _text := "Godot,GdUnit4,Benchmark"


func bench_split() -> void:
	_text.split(",")

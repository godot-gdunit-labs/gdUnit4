extends GdUnitBenchmarkSuite


func bench_viewport_image(_do_skip := DisplayServer.get_name() == "headless", _skip_reason := "Needs a display to render") -> void:
	get_viewport().get_texture().get_image()

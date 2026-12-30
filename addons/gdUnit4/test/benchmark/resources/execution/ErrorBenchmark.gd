extends GdUnitBenchmarkSuite

static var error_in := ""
static var calls: Array[String] = []

var member := _run("member")


func setup() -> void:
	_run("setup")
	await get_tree().process_frame
	_run("setup after await")


func bench_run(_rounds := 2, _warmup := 1) -> void:
	GdUnitBenchmarkFakeClock.advance(50_000)
	_run("body")


func bench_script_error(_rounds := 2, _warmup := 1) -> void:
	calls.append("script error")
	var node: Node = null
	node.queue_free()


func bench_no_error(_rounds := 1, _warmup := 0) -> void:
	GdUnitBenchmarkFakeClock.advance(50_000)
	printerr("printed error")
	push_warning("a warning")


func bench_skipped(_do_skip := true, _skip_reason := "Not on this platform") -> void:
	calls.append("skipped")


func cleanup() -> void:
	_run("cleanup")


func _run(hook: String) -> bool:
	calls.append(hook)
	if error_in == hook:
		push_error("error in " + hook)
	return true

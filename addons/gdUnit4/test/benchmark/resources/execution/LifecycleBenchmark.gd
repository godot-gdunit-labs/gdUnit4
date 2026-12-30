extends GdUnitBenchmarkSuite

static var calls: Array[String] = []
static var instance_ids: Array[int] = []

var size := 0
var entered := tree_entered.connect(func() -> void: calls.append("enter size=%d" % size))


func setup() -> void:
	calls.append("setup")
	instance_ids.append(get_instance_id())
	await get_tree().process_frame
	calls.append("setup done")


func bench_run(_rounds := 2, _warmup := 1, _baseline := true, _parameters := {"size": [1, 2]}) -> void:
	calls.append("run")
	GdUnitBenchmarkFakeClock.advance(size * 50_000)


func cleanup() -> void:
	calls.append("cleanup")
	await get_tree().process_frame
	calls.append("cleanup done")

extends GdUnitBenchmarkSuite

static var instance_ids: Array[int] = []
static var valid_in_cleanup := false

var _node: Node


func setup() -> void:
	_node = auto_free(Node.new())
	add_child(_node)
	for object: Object in [_node, auto_free(Object.new()), auto_free(RefCounted.new())]:
		instance_ids.append(object.get_instance_id())
	var freed: Node = auto_free(Node.new())
	freed.free()
	auto_free(null)


func bench_run(_rounds := 1, _warmup := 0) -> void:
	GdUnitBenchmarkFakeClock.advance(50_000)


func cleanup() -> void:
	valid_in_cleanup = is_instance_valid(_node)

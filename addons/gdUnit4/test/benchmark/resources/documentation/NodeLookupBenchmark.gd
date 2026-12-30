extends GdUnitBenchmarkSuite

var _parent: Node


func setup() -> void:
	_parent = auto_free(Node.new())
	for index in 100:
		var child := Node.new()
		child.name = "child_%d" % index
		_parent.add_child(child)


func bench_get_node() -> void:
	_parent.get_node("child_99")


func bench_find_child() -> void:
	_parent.find_child("child_99", false, false)

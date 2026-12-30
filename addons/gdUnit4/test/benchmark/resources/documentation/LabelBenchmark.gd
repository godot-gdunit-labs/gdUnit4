extends GdUnitBenchmarkSuite


func bench_add_100_labels(container: VBoxContainer, _input := _new_container) -> void:
	for index in 100:
		container.add_child(Label.new())
	await get_tree().process_frame


func _new_container() -> VBoxContainer:
	var container := VBoxContainer.new()
	add_child(container)
	return container

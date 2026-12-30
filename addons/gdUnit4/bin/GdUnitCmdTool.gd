#!/usr/bin/env -S godot -s
extends SceneTree

var _cli_runner: Node


func _initialize() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
	if OS.get_cmdline_args().has(GdUnitBenchmarkCIRunner.OPTION):
		_cli_runner = GdUnitBenchmarkCIRunner.new()
	else:
		_cli_runner = GdUnitTestCIRunner.new()
	root.add_child(_cli_runner)


# do not use print statements on _finalize it results in random crashes
func _finalize() -> void:
	queue_delete(_cli_runner)
	if OS.is_stdout_verbose():
		prints("Finallize ..")
		prints("-Orphan nodes report-----------------------")
		Window.print_orphan_nodes()
		prints("Finallize .. done")

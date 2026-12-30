@abstract class_name GdUnitBaseCommand
extends Node

var id: String
var icon: Texture2D
var shortcut: Shortcut = null
var shortcut_type: GdUnitShortcut.ShortCut
var is_running := false


func _init(p_id: String, p_shortcut: GdUnitShortcut.ShortCut = GdUnitShortcut.ShortCut.NONE) -> void:
	id = p_id
	shortcut_type = p_shortcut
	_set_shortcut()


func _shortcut_input(event: InputEvent) -> void:
	if is_running or not event.is_pressed() or event.is_echo():
		return

	if shortcut and shortcut.matches_event(event):
		GdUnitCommandHandler.instance().command_execute(id)
		get_viewport().set_input_as_handled()


func _set_shortcut() -> void:
	if shortcut_type == GdUnitShortcut.ShortCut.NONE:
		return

	var property_name := GdUnitShortcut.as_property(shortcut_type)
	var property := GdUnitSettings.get_property(property_name)
	var keys := GdUnitShortcut.default_keys(shortcut_type)
	if property != null:
		keys = property.value()
	var input_event := _create_shortcut_input_even(keys)

	shortcut = Shortcut.new()
	shortcut.set_events([input_event])


func _create_shortcut_input_even(key_codes: PackedInt32Array) -> InputEventKey:
	var input_event := InputEventKey.new()
	input_event.pressed = true
	for key_code in key_codes:
		match key_code:
			KEY_ALT:
				input_event.alt_pressed = true
			KEY_SHIFT:
				input_event.shift_pressed = true
			KEY_CTRL:
				input_event.ctrl_pressed = true
			_:
				input_event.keycode = key_code as Key
				input_event.physical_keycode = key_code as Key
	return input_event


func stop() -> void:
	if not is_running:
		return
	is_running = false
	@warning_ignore("redundant_await")
	await _do_stop()


## Whether a started run is still going on.
func is_session_active() -> bool:
	return is_running


func update_shortcut() -> void:
	_set_shortcut()


@abstract func execute(...parameters: Array) -> void


@abstract func _do_stop() -> void

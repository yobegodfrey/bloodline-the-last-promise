class_name TestSuite
extends Node
## Base class for test suites, with helpers that send input through the real engine pipeline.

var checks: int = 0
var failures: int = 0
## The name it was started with.
var suite_name: String = ""


## Runs the suite against default settings in a scratch file, never the player's own.
func run_isolated(new_name: String) -> void:
	suite_name = new_name
	process_mode = Node.PROCESS_MODE_ALWAYS
	SettingsManager.file_path = "user://test_settings_%s.cfg" % suite_name
	SettingsManager.reset_values()
	SaveManager.folder = "user://test_saves_%s" % suite_name
	_clear_saves()
	InputRemapper.restore_defaults()
	InputManager.apply_deadzone()
	await run()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SettingsManager.file_path))
	_clear_saves()
	if DirAccess.dir_exists_absolute(SaveManager.folder):
		DirAccess.remove_absolute(SaveManager.folder)


func _clear_saves() -> void:
	if not DirAccess.dir_exists_absolute(SaveManager.folder):
		return
	for file: String in DirAccess.get_files_at(SaveManager.folder):
		DirAccess.remove_absolute(SaveManager.folder.path_join(file))


func run() -> void:
	pass


func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: %s" % description)


func frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame
	await get_tree().process_frame


func send_button(button: JoyButton, pressed: bool, device: int = 0) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)


func tap_button(button: JoyButton) -> void:
	send_button(button, true)
	await frames(2)
	send_button(button, false)
	await frames(2)


func send_axis(axis: JoyAxis, value: float, device: int = 0) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


func send_key(code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func tap_key(code: Key) -> void:
	send_key(code, true)
	await frames(2)
	send_key(code, false)
	await frames(2)


func send_touch(finger: int, point: Vector2, pressed: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = finger
	event.position = get_viewport().get_screen_transform() * point
	event.pressed = pressed
	Input.parse_input_event(event)


func send_drag(finger: int, point: Vector2) -> void:
	var event: InputEventScreenDrag = InputEventScreenDrag.new()
	event.index = finger
	event.position = get_viewport().get_screen_transform() * point
	Input.parse_input_event(event)

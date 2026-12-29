class_name PadBot
extends LevelBot
## Plays with a controller only. Every decision of the bot becomes a button or stick movement.

const BUTTONS: Dictionary = {
	KEY_J: JOY_BUTTON_X, KEY_K: JOY_BUTTON_Y, KEY_L: JOY_BUTTON_B, KEY_SPACE: JOY_BUTTON_A, KEY_E: JOY_BUTTON_X, KEY_ENTER: JOY_BUTTON_A,
	KEY_1: JOY_BUTTON_RIGHT_SHOULDER, KEY_2: JOY_BUTTON_LEFT_SHOULDER,
}
## Pressed together with the left trigger.
const CHORDS: Dictionary = {KEY_F: JOY_BUTTON_B, KEY_Q: JOY_BUTTON_Y}
const STICK: Dictionary = {KEY_A: [JOY_AXIS_LEFT_X, -1.0], KEY_D: [JOY_AXIS_LEFT_X, 1.0], KEY_W: [JOY_AXIS_LEFT_Y, -1.0], KEY_S: [JOY_AXIS_LEFT_Y, 1.0]}

var _axes: Dictionary = {JOY_AXIS_LEFT_X: 0.0, JOY_AXIS_LEFT_Y: 0.0}


func _hold(key: Key, pressed: bool) -> void:
	if _held.get(key, false) == pressed:
		return
	_held[key] = pressed
	if STICK.has(key):
		_update_stick(STICK[key][0])
	elif CHORDS.has(key):
		_send_axis(JOY_AXIS_TRIGGER_LEFT, 1.0 if pressed else 0.0)
		_send_button(CHORDS[key], pressed)
	elif key == KEY_I:
		_send_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0 if pressed else 0.0)
	elif BUTTONS.has(key):
		_send_button(BUTTONS[key], pressed)


func _update_stick(axis: JoyAxis) -> void:
	var value: float = 0.0
	for key: Key in STICK:
		if STICK[key][0] == axis and _held.get(key, false):
			value += STICK[key][1]
	if value == _axes[axis]:
		return
	_axes[axis] = value
	_send_axis(axis, value)
	# One click of the stick runs until the stick is released.
	if value != 0.0 and _held.get(KEY_SHIFT, false):
		_send_button(JOY_BUTTON_LEFT_STICK, true)
		_send_button(JOY_BUTTON_LEFT_STICK, false)


func _send_axis(axis: JoyAxis, value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


func _send_button(button: JoyButton, pressed: bool) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)

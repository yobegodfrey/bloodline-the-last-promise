class_name MouseBot
extends LevelBot
## Plays with one hand on the mouse and the other on the left side of the keyboard: blows, weapons, things to use and the story by
## mouse button, the rest by the second keys that lie beside W, A, S and D.

const BUTTONS: Dictionary = {KEY_J: MOUSE_BUTTON_LEFT, KEY_K: MOUSE_BUTTON_RIGHT, KEY_E: MOUSE_BUTTON_MIDDLE, KEY_X: MOUSE_BUTTON_XBUTTON1, KEY_Z: MOUSE_BUTTON_XBUTTON2, KEY_ENTER: MOUSE_BUTTON_LEFT}
const KEYS: Dictionary = {KEY_L: KEY_V, KEY_I: KEY_G}


func _hold(key: Key, pressed: bool) -> void:
	if not BUTTONS.has(key):
		super(KEYS.get(key, key), pressed)
		return
	if _held.get(key, false) == pressed:
		return
	_held[key] = pressed
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.device = InputEvent.DEVICE_ID_MOUSE
	event.button_index = BUTTONS[key]
	event.pressed = pressed
	event.position = get_viewport().get_screen_transform() * (level.get_viewport_rect().size * Vector2(0.5, 0.45))
	event.global_position = event.position
	Input.parse_input_event(event)

extends Node
## Autoload "InputManager". Tracks which input device the player is using.
##
## Gameplay code reads InputMap actions and never asks what hardware is attached.
## UI listens to the signals here to choose prompts and to show or hide touch controls.

signal device_changed(kind: DeviceKind)
signal controller_connected(device: int, pad_name: String)
signal controller_disconnected(device: int)

enum DeviceKind { KEYBOARD, TOUCH, GAMEPAD }
enum PadFamily { GENERIC, XBOX, PLAYSTATION }

const NO_PAD: int = -1
## Stick travel needed before a pad takes over, so a drifting stick cannot steal focus.
const TAKEOVER_THRESHOLD: float = 0.5

const PROMPTS: Dictionary = {
	PadFamily.XBOX: {
		JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
		JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
		JOY_BUTTON_START: "Menu", JOY_BUTTON_BACK: "View",
	},
	PadFamily.PLAYSTATION: {
		JOY_BUTTON_A: "Cross", JOY_BUTTON_B: "Circle", JOY_BUTTON_X: "Square", JOY_BUTTON_Y: "Triangle",
		JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
		JOY_BUTTON_START: "Options", JOY_BUTTON_BACK: "Create",
	},
	# Positions rather than letters: an unknown pad may print anything on its buttons.
	PadFamily.GENERIC: {
		JOY_BUTTON_A: "Bottom button", JOY_BUTTON_B: "Right button",
		JOY_BUTTON_X: "Left button", JOY_BUTTON_Y: "Top button",
		JOY_BUTTON_LEFT_SHOULDER: "Left shoulder", JOY_BUTTON_RIGHT_SHOULDER: "Right shoulder",
		JOY_BUTTON_START: "Start", JOY_BUTTON_BACK: "Select",
	},
}

var device_kind: DeviceKind = DeviceKind.KEYBOARD
## The pad that last sent input, or NO_PAD.
var active_pad: int = NO_PAD
var pad_family: PadFamily = PadFamily.GENERIC


func _ready() -> void:
	# Devices must keep being tracked while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(handle_connection_change)
	device_kind = _fallback_kind()
	var pads: Array[int] = Input.get_connected_joypads()
	if not pads.is_empty():
		_use_pad(pads[0], Input.get_joy_name(pads[0]))


func _input(event: InputEvent) -> void:
	# Mouse events synthesised from touches would otherwise read as a keyboard/mouse user.
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventJoypadButton and event.pressed:
		_use_pad(event.device, Input.get_joy_name(event.device))
	elif event is InputEventJoypadMotion and absf(event.axis_value) >= TAKEOVER_THRESHOLD:
		_use_pad(event.device, Input.get_joy_name(event.device))
	elif event is InputEventScreenTouch and event.pressed:
		_set_kind(DeviceKind.TOUCH)
	elif (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		_set_kind(DeviceKind.KEYBOARD)


## Public so tests can simulate plugging and unplugging without hardware.
func handle_connection_change(device: int, connected: bool) -> void:
	if connected:
		var pad_name: String = Input.get_joy_name(device)
		controller_connected.emit(device, pad_name)
		if active_pad == NO_PAD:
			_use_pad(device, pad_name)
		return
	if device == active_pad:
		active_pad = NO_PAD
		pad_family = PadFamily.GENERIC
		# Never leave the player without a usable control scheme.
		_set_kind(_fallback_kind())
	controller_disconnected.emit(device)


## On-screen label for a controller button, for example "A", "Cross" or "Bottom button".
func get_button_prompt(button: JoyButton) -> String:
	return PROMPTS[pad_family].get(button, "Button %d" % button)


static func identify_family(pad_name: String) -> PadFamily:
	var lowered: String = pad_name.to_lower()
	for hint: String in ["dualshock", "dualsense", "playstation", "ps4", "ps5", "sony"]:
		if lowered.contains(hint):
			return PadFamily.PLAYSTATION
	for hint: String in ["xbox", "xinput", "x-box"]:
		if lowered.contains(hint):
			return PadFamily.XBOX
	return PadFamily.GENERIC


func _use_pad(device: int, pad_name: String) -> void:
	if active_pad != device:
		active_pad = device
		pad_family = identify_family(pad_name)
		# Force a refresh: two pads can need different prompts.
		device_kind = DeviceKind.GAMEPAD
		device_changed.emit(device_kind)
		return
	_set_kind(DeviceKind.GAMEPAD)


func _set_kind(kind: DeviceKind) -> void:
	if device_kind == kind:
		return
	device_kind = kind
	device_changed.emit(kind)


func _fallback_kind() -> DeviceKind:
	return DeviceKind.TOUCH if DisplayServer.is_touchscreen_available() else DeviceKind.KEYBOARD

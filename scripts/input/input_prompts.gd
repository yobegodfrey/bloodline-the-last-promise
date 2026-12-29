class_name InputPrompts
extends RefCounted
## Turns bindings into on-screen text for the device in use.

## Pressed together with aim on a controller. See documentation/controls.md.
const CHORDS: Dictionary = {
	&"attack_heavy": &"ghost_fury",
	&"attack_light": &"reload",
	&"dodge": &"parry",
}
const BUTTONS: Dictionary = {
	InputManager.PadFamily.XBOX: {
		JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
		JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
		JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
		JOY_BUTTON_START: "Menu", JOY_BUTTON_BACK: "View",
	},
	InputManager.PadFamily.PLAYSTATION: {
		JOY_BUTTON_A: "Cross", JOY_BUTTON_B: "Circle", JOY_BUTTON_X: "Square", JOY_BUTTON_Y: "Triangle",
		JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
		JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
		JOY_BUTTON_START: "Options", JOY_BUTTON_BACK: "Create",
	},
	# Positions rather than letters: an unknown pad may print anything on its buttons.
	InputManager.PadFamily.GENERIC: {
		JOY_BUTTON_A: "Bottom button", JOY_BUTTON_B: "Right button",
		JOY_BUTTON_X: "Left button", JOY_BUTTON_Y: "Top button",
		JOY_BUTTON_LEFT_SHOULDER: "Left shoulder", JOY_BUTTON_RIGHT_SHOULDER: "Right shoulder",
		JOY_BUTTON_LEFT_STICK: "Left stick press", JOY_BUTTON_RIGHT_STICK: "Right stick press",
		JOY_BUTTON_START: "Start", JOY_BUTTON_BACK: "Select",
	},
}
const TRIGGERS: Dictionary = {
	InputManager.PadFamily.XBOX: ["LT", "RT"],
	InputManager.PadFamily.PLAYSTATION: ["L2", "R2"],
	InputManager.PadFamily.GENERIC: ["Left trigger", "Right trigger"],
}


## Prompt for an action on the current device. Touch players see labelled buttons, so it is empty.
static func for_action(action: StringName) -> String:
	match InputManager.device_kind:
		InputManager.DeviceKind.GAMEPAD:
			return for_pad(action)
		InputManager.DeviceKind.KEYBOARD:
			return for_event(InputRemapper.get_event(action, false))
	return ""


static func for_pad(action: StringName) -> String:
	if action == &"interact":
		return for_pad(&"attack_light")
	for base: StringName in CHORDS:
		if CHORDS[base] == action:
			return "%s + %s" % [for_pad(&"aim"), for_pad(base)]
	return for_event(InputRemapper.get_event(action, true))


static func for_event(event: InputEvent) -> String:
	var family: InputManager.PadFamily = InputManager.pad_family
	if event is InputEventJoypadButton:
		return BUTTONS[family].get(event.button_index, "Button %d" % event.button_index)
	if event is InputEventJoypadMotion:
		match event.axis:
			JOY_AXIS_TRIGGER_LEFT:
				return TRIGGERS[family][0]
			JOY_AXIS_TRIGGER_RIGHT:
				return TRIGGERS[family][1]
		return "Axis %d" % event.axis
	if event is InputEventKey:
		var code: Key = event.physical_keycode
		if DisplayServer.get_name() != "headless":
			# Show what is printed on this keyboard layout, for example AZERTY.
			code = DisplayServer.keyboard_get_keycode_from_physical(code)
		return OS.get_keycode_string(code)
	return "None"

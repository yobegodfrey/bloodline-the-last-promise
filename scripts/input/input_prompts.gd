class_name InputPrompts
extends RefCounted
## Turns bindings into on-screen text for the device in use.

## Pressed together with aim on a controller. See documentation/controls.md.
const CHORDS: Dictionary = {
	&"attack_heavy": &"ghost_fury",
	&"attack_light": &"reload",
	&"dodge": &"parry",
	&"switch_melee_back": &"switch_ranged",
}
## Buttons of the mouse. PromptArt draws a picture for these words. Others are called by their number.
const MOUSE: Dictionary = {
	MOUSE_BUTTON_LEFT: "Mouse left", MOUSE_BUTTON_RIGHT: "Mouse right", MOUSE_BUTTON_MIDDLE: "Mouse middle", MOUSE_BUTTON_WHEEL_UP: "Wheel up", MOUSE_BUTTON_WHEEL_DOWN: "Wheel down",
	MOUSE_BUTTON_WHEEL_LEFT: "Wheel left", MOUSE_BUTTON_WHEEL_RIGHT: "Wheel right", MOUSE_BUTTON_XBUTTON1: "Mouse side 3", MOUSE_BUTTON_XBUTTON2: "Mouse side 4",
}
const NOTHING: String = "Not set"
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
	# Godot names the buttons after their place on an Xbox controller. Nintendo prints the letters the other way round.
	InputManager.PadFamily.NINTENDO: {
		JOY_BUTTON_A: "B", JOY_BUTTON_B: "A", JOY_BUTTON_X: "Y", JOY_BUTTON_Y: "X",
		JOY_BUTTON_LEFT_SHOULDER: "L", JOY_BUTTON_RIGHT_SHOULDER: "R",
		JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
		JOY_BUTTON_START: "+", JOY_BUTTON_BACK: "-",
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
	InputManager.PadFamily.NINTENDO: ["ZL", "ZR"],
	InputManager.PadFamily.GENERIC: ["Left trigger", "Right trigger"],
}


## Prompt for an action on the current device. Touch players see labelled buttons, so it is empty.
static func for_action(action: StringName) -> String:
	match InputManager.device_kind:
		InputManager.DeviceKind.GAMEPAD:
			return for_pad(action)
		InputManager.DeviceKind.KEYBOARD:
			return for_desk(action)
	return ""


## Keyboard and mouse. With a hand on the mouse, its buttons are shown, and of two keys the one for the other hand.
static func for_desk(action: StringName) -> String:
	var keys: Array[InputEvent] = InputRemapper.get_events(action, InputRemapper.Device.KEYBOARD)
	if InputManager.prefers_mouse and action in InputRemapper.MOUSE_ACTIONS:
		var buttons: Array[InputEvent] = InputRemapper.get_events(action, InputRemapper.Device.MOUSE)
		if not buttons.is_empty():
			return for_event(buttons[0])
		return for_event(null if keys.is_empty() else keys[-1])
	return for_event(null if keys.is_empty() else keys[0])


static func for_pad(action: StringName) -> String:
	if action == &"interact":
		return for_pad(&"attack_light")
	var own: InputEvent = InputRemapper.get_event(action, true)
	if own != null:
		return for_event(own)
	for base: StringName in CHORDS:
		if CHORDS[base] == action:
			return "%s + %s" % [for_pad(&"aim"), for_pad(base)]
	return NOTHING


## Whose names and pictures are used. Without any controller it is the Xbox one, whose layout the game was made for.
static func get_family() -> InputManager.PadFamily:
	if InputManager.active_pad == InputManager.NO_PAD and InputManager.pad_family == InputManager.PadFamily.GENERIC:
		return InputManager.PadFamily.XBOX
	return InputManager.pad_family


static func for_event(event: InputEvent) -> String:
	var family: InputManager.PadFamily = get_family()
	if event is InputEventJoypadButton:
		return BUTTONS[family].get(event.button_index, "Button %d" % event.button_index)
	if event is InputEventJoypadMotion:
		match event.axis:
			JOY_AXIS_TRIGGER_LEFT:
				return TRIGGERS[family][0]
			JOY_AXIS_TRIGGER_RIGHT:
				return TRIGGERS[family][1]
		return "Axis %d" % event.axis
	if event is InputEventMouseButton:
		return MOUSE.get(event.button_index, "Mouse %d" % event.button_index)
	if event is InputEventKey:
		var code: Key = event.physical_keycode
		if DisplayServer.get_name() != "headless":
			# Show what is printed on this keyboard layout, for example AZERTY.
			code = DisplayServer.keyboard_get_keycode_from_physical(code)
		return OS.get_keycode_string(code)
	return NOTHING

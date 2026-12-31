class_name ControllerMenu
extends BindingsMenu
## The controller: what is connected, what each button does, and how sticks and vibration feel.

const AXIS_CAPTURE: float = 0.6

var _connection: ComicCaption


func _init() -> void:
	device = InputRemapper.Device.PAD
	art = PadArt.new()


func _ready() -> void:
	super()
	InputManager.controller_connected.connect(func(_pad: int, _name: String) -> void: _refresh())
	InputManager.controller_disconnected.connect(func(_pad: int, _was_active: bool) -> void: _refresh())


func _title() -> String:
	return "Controller"


func _get_scene() -> Dictionary:
	return {"share": 0.57, "panel": 760.0, "top": Color(0.06, 0.2, 0.2), "bottom": Color(0.24, 0.56, 0.4), "ray": Color(0.8, 1.0, 0.7, 0.16), "edge": Color(0.36, 0.72, 0.28), "centre": Vector2(0.28, 0.5)}


func _get_help() -> String:
	return "Choose an action, then press its new button. Hold buttons to see them light up."


func _build() -> void:
	add_back()
	_connection = add_caption()
	add_heading("Buttons")
	for action: StringName in InputRemapper.PAD_ACTIONS:
		add_binding(action)
	add_reset("Reset controller buttons")
	add_heading("Feel")
	add_slider(&"stick_deadzone", "Stick dead zone")
	add_slider(&"stick_sensitivity", "Stick sensitivity")
	add_toggle(&"invert_aim_y", "Invert vertical aim")
	add_toggle(&"vibration", "Controller vibration")
	add_button("Test vibration", _test_vibration)


## Everything that is connected, the one in use first.
static func get_connection_text() -> String:
	var pads: Array[int] = Input.get_connected_joypads()
	if InputManager.active_pad != InputManager.NO_PAD and not InputManager.active_pad in pads:
		pads.append(InputManager.active_pad)
	if pads.is_empty():
		return "No controller connected.\nPlug one in or pair it by Bluetooth. It is found at once."
	pads.sort_custom(func(a: int, _b: int) -> bool: return a == InputManager.active_pad)
	var lines: PackedStringArray = []
	for pad: int in pads:
		var facts: Dictionary = InputManager.describe_pad(pad)
		lines.append("%s: %s" % ["In use" if pad == InputManager.active_pad else "Connected", facts.name])
	return "\n".join(lines)


func _can_take(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		return event.pressed and not event.button_index in InputRemapper.PAD_FIXED
	return event is InputEventJoypadMotion and event.axis_value >= AXIS_CAPTURE and event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]


## Those that also work together with the aim button.
func _can_be_empty(action: StringName) -> bool:
	return action in InputPrompts.CHORDS.values()


func _get_input_name(action: StringName, _slot: int) -> String:
	return InputPrompts.for_pad(action)


func _get_inputs(action: StringName, slot: int) -> Array[InputEvent]:
	var found: Array[InputEvent] = super(action, slot)
	var base: Variant = InputPrompts.CHORDS.find_key(action)
	if found.is_empty() and base != null:
		found.append_array([InputRemapper.get_event(&"aim", true), InputRemapper.get_event(base, true)])
	return found


func _refresh() -> void:
	super()
	_connection.text = get_connection_text()


func _test_vibration() -> void:
	if InputManager.active_pad == InputManager.NO_PAD:
		_say("There is no controller to shake.")
	elif not SettingsManager.get_value(&"vibration"):
		_say("Vibration is switched off above.")
	else:
		InputManager.rumble(0.5, 0.8, 0.5)
		_say("It should shake now." if InputManager.describe_pad(InputManager.active_pad).shakes else "This controller does not say that it can shake. Trying anyway.")

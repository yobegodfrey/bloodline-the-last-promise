class_name ControlsMenu
extends MenuScreen
## Sound, dialogue, controller, touch, impact feedback and binding settings.

## A pad has no spare "cancel" button while listening, so listening ends by itself.
const LISTEN_SECONDS: float = 5.0
const AXIS_CAPTURE: float = 0.6
## Heading, then its rows: [key, text] is a slider for a number and a switch for the rest. A switch whose two states have
## names of their own lists them: off, then on.
const SECTIONS: Array = [
	["Sound and words", [
		[&"music_volume", "Music volume"], [&"voice_volume", "Voices volume"], [&"sfx_volume", "Sound effects volume"], [&"ambience_volume", "Surroundings volume"], [&"dialogue_speed", "Dialogue speed"], [&"subtitle_scale", "Dialogue text size"],
		[&"hud_scale", "HUD size"],
	]],
	["Touch controls", [
		MOVEMENT, LAYOUT,
		[&"touch_stick_sensitivity", "Touch joystick sensitivity"], [&"touch_scale", "Touch control size"], [&"touch_opacity", "Touch control opacity"],
		[&"touch_always_visible", "Always show touch controls"],
	]],
	["Controller", [
		[&"stick_deadzone", "Stick dead zone"], [&"stick_sensitivity", "Stick sensitivity"], [&"vibration", "Controller vibration"], [&"invert_aim_y", "Invert vertical aim"],
	]],
	["Picture and impact", [
		[&"camera_shake", "Camera shake"], [&"hit_stop", "Freeze on impact"], [&"screen_flash", "Screen flashes"], [&"blood", "Blood"],
		[&"dismemberment", "Severed limbs, needs blood"], [&"reduced_effects", "Reduced effects"], [&"performance_mode", "Graphics", "Quality", "Performance"],
		[&"battery_saver", "Save battery, 30 frames per second"], [&"show_fps", "Show frame rate"],
	]],
]
## Rows with a shape of their own.
const MOVEMENT: StringName = &"movement"
const LAYOUT: StringName = &"layout"

var _show_pad: bool = true
var _layout_editor: TouchLayoutMenu = TouchLayoutMenu.new()
var _device_button: Button
var _status: ComicCaption
var _binding_buttons: Dictionary = {}
var _listening: StringName = &""
var _time_left: float = 0.0
## Setting key -> Callable that shows the stored value again.
var _refreshers: Dictionary = {}


func _ready() -> void:
	super()
	add_submenu(_layout_editor)


func open() -> void:
	_show_pad = InputManager.device_kind != InputManager.DeviceKind.KEYBOARD
	_refresh_bindings()
	super()


func close() -> void:
	_stop_listening("")
	SettingsManager.save_file()
	super()


func is_listening() -> bool:
	return _listening != &""


func _title() -> String:
	return "Settings"


func _get_scene() -> Dictionary:
	return {
		"actor": &"dez", "mood": &"happy", "size": 175.0, "at": Vector2(0.47, 0.6), "bubble": "Set it up the way\nyou like it.", "voice": &"voice_low",
		"top": Color(0.1, 0.16, 0.26), "bottom": Color(0.42, 0.5, 0.56), "skyline": ["#1d2c40", 0.5, "#ffe0a0"], "edge": Color(0.35, 0.62, 0.7),
	}


func _build() -> void:
	add_back()
	for section: Array in SECTIONS:
		add_heading(section[0])
		for row: Variant in section[1]:
			if row is StringName and row == MOVEMENT:
				_add_options(&"touch_arrows", "Movement control mode", ["Analog Joystick", "Left/Right Buttons"])
			elif row is StringName:
				add_button("Touch controls: place, size, opacity", func() -> void: _layout_editor.open())
			elif SettingsManager.RANGES.has(row[0]):
				_add_slider(row[0], row[1])
			else:
				_add_toggle.callv(row)
	add_heading("Bindings")
	_device_button = add_button("", _toggle_binding_device)
	_status = add_caption()
	for action: StringName in InputRemapper.KEYBOARD_ACTIONS:
		_binding_buttons[action] = add_button("", _listen_for.bind(action))
	add_button("Restore defaults", _restore_defaults)
	InputManager.device_changed.connect(func(_kind: InputManager.DeviceKind) -> void: _refresh_bindings())
	_refresh_bindings()


func _process(delta: float) -> void:
	if is_listening():
		_time_left -= delta
		if _time_left <= 0.0:
			_stop_listening("Nothing pressed. Binding unchanged.")


func _input(event: InputEvent) -> void:
	if not is_listening():
		super(event)
		return
	if event is InputEventScreenTouch and event.pressed:
		_stop_listening("Cancelled.")
		return
	if event is InputEventKey and event.is_pressed() and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_stop_listening("Cancelled.")
		return
	if not _is_capturable(event):
		return
	get_viewport().set_input_as_handled()
	var action: StringName = _listening
	var swapped: StringName = InputRemapper.rebind(action, event)
	var message: String = "%s updated." % _describe(action)
	if swapped != &"" and swapped != action:
		message = "Swapped with %s." % _describe(swapped)
	_stop_listening(message)


func _is_capturable(event: InputEvent) -> bool:
	if not _show_pad:
		return event is InputEventKey and event.is_pressed() and not event.is_echo()
	if event is InputEventJoypadButton:
		return event.pressed
	return event is InputEventJoypadMotion and event.axis_value >= AXIS_CAPTURE \
			and event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]


func _listen_for(action: StringName) -> void:
	_listening = action
	_time_left = LISTEN_SECONDS
	_status.text = "Press a %s for %s..." % ["controller button" if _show_pad else "key", _describe(action)]
	_binding_buttons[action].text = "%s:  ..." % _describe(action)


func _stop_listening(message: String) -> void:
	_listening = &""
	_status.text = message
	_refresh_bindings()


func _toggle_binding_device() -> void:
	_show_pad = not _show_pad
	_stop_listening("")


func _refresh_bindings() -> void:
	if is_listening():
		return
	_device_button.text = "Bindings shown:  %s" % ("Controller" if _show_pad else "Keyboard")
	for action: StringName in _binding_buttons:
		var button: Button = _binding_buttons[action]
		button.visible = not _show_pad or action in InputRemapper.PAD_ACTIONS
		var event: InputEvent = InputRemapper.get_event(action, _show_pad)
		button.text = "%s:  %s" % [_describe(action), InputPrompts.for_event(event)]


func _restore_defaults() -> void:
	SettingsManager.reset_values()
	InputRemapper.restore_defaults()
	InputManager.apply_deadzone()
	for refresh: Callable in _refreshers.values():
		refresh.call()
	_stop_listening("Defaults restored.")


func _add_slider(key: StringName, text: String) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.custom_minimum_size.y = ROW_HEIGHT
	content.add_child(row)
	var label: Label = Label.new()
	label.text = text
	label.custom_minimum_size.x = 430.0
	label.add_theme_font_override(&"font", ComicButton.get_bold())
	row.add_child(label)
	var slider: ComicSlider = ComicSlider.new()
	var limits: Vector2 = SettingsManager.RANGES[key]
	slider.min_value = limits.x
	slider.max_value = limits.y
	slider.step = 0.05
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_FILL
	row.add_child(slider)
	var number: Label = Label.new()
	number.custom_minimum_size.x = 110.0
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(number)
	var refresh: Callable = func() -> void:
		slider.set_value_no_signal(SettingsManager.get_value(key))
		number.text = "%d%%" % roundi(slider.value * 100.0)
	number.add_theme_font_override(&"font", ComicButton.get_bold())
	slider.focus_entered.connect(func() -> void: label.modulate = ACCENT)
	slider.focus_exited.connect(func() -> void: label.modulate = Color.WHITE)
	slider.value_changed.connect(func(value: float) -> void:
		SettingsManager.set_value(key, value)
		refresh.call()
	)
	_refreshers[key] = refresh
	refresh.call()


func _add_toggle(key: StringName, text: String, off: String = "Off", on_text: String = "On") -> void:
	var toggle: Button = add_button("", Callable())
	var refresh: Callable = func() -> void:
		toggle.text = "%s:  %s" % [text, on_text if SettingsManager.get_value(key) else off]
	toggle.pressed.connect(func() -> void:
		var on: bool = not SettingsManager.get_value(key)
		SettingsManager.set_value(key, on)
		refresh.call()
		if key == &"vibration" and on:
			InputManager.rumble(0.4, 0.6, 0.25)
	)
	_refreshers[key] = refresh
	refresh.call()


## Both states of a setting side by side, off first. The one in use is marked.
func _add_options(key: StringName, text: String, names: Array[String]) -> void:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_override(&"font", ComicButton.get_bold())
	content.add_child(label)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	content.add_child(row)
	var buttons: Array[ComicButton] = []
	var refresh: Callable = func() -> void:
		for i: int in buttons.size():
			buttons[i].set_chosen(i == int(SettingsManager.get_value(key)))
	for i: int in names.size():
		var button: ComicButton = add_button(names[i], func() -> void:
			SettingsManager.set_value(key, i == 1)
			refresh.call(), row)
		button.custom_minimum_size.y = 100.0
		buttons.append(button)
	_refreshers[key] = refresh
	refresh.call()


func _describe(action: StringName) -> String:
	return String(action).capitalize()

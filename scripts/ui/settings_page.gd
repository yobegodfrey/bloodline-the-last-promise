class_name SettingsPage
extends MenuScreen
## A menu page with rows for settings: sliders for numbers, switches for the rest.

## Setting key -> Callable that shows the stored value again.
var _refreshers: Dictionary = {}


func close() -> void:
	SettingsManager.save_file()
	super()


## Shows every stored value again, after something else has changed them.
func refresh_values() -> void:
	for refresh: Callable in _refreshers.values():
		refresh.call()


func add_slider(key: StringName, text: String) -> void:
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


## Pressed, or pushed to the left or right, it changes to its other state.
func add_toggle(key: StringName, text: String, off: String = "Off", on_text: String = "On") -> void:
	var toggle: Button = add_button("", Callable())
	var refresh: Callable = func() -> void:
		toggle.text = "%s:  %s" % [text, on_text if SettingsManager.get_value(key) else off]
	var turn: Callable = func() -> void:
		var on: bool = not SettingsManager.get_value(key)
		SettingsManager.set_value(key, on)
		refresh.call()
		if key == &"vibration" and on:
			InputManager.rumble(0.4, 0.6, 0.25)
	toggle.pressed.connect(turn)
	add_ways(toggle, func(_step: int) -> void: turn.call())
	_refreshers[key] = refresh
	refresh.call()


## Both states of a setting side by side, off first. The one in use is marked.
func add_options(key: StringName, text: String, names: Array[String]) -> void:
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

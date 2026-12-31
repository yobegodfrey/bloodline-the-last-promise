class_name ControlsMenu
extends SettingsPage
## Settings: controls, sound, dialogue, touch and impact feedback. Every kind of input device has a page of its own.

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
	["Picture and impact", [
		WINDOW,
		[&"camera_shake", "Camera shake"], [&"hit_stop", "Freeze on impact"], [&"screen_flash", "Screen flashes"], [&"blood", "Blood"],
		[&"dismemberment", "Severed limbs, needs blood"], [&"reduced_effects", "Reduced effects"], [&"performance_mode", "Graphics", "Quality", "Performance"],
		[&"battery_saver", "Save battery, 30 frames per second"], [&"show_fps", "Show frame rate"],
	]],
]
## Rows with a shape of their own.
const MOVEMENT: StringName = &"movement"
const LAYOUT: StringName = &"layout"
## Left out on phones.
const WINDOW: StringName = &"window"

# Each page is made when it is opened for the first time.
var _controller: ControllerMenu:
	get:
		if _controller == null:
			_controller = ControllerMenu.new()
			add_submenu(_controller)
		return _controller
var _keyboard: KeyboardMenu:
	get:
		if _keyboard == null:
			_keyboard = KeyboardMenu.new()
			add_submenu(_keyboard)
		return _keyboard
var _mouse: MouseMenu:
	get:
		if _mouse == null:
			_mouse = MouseMenu.new()
			add_submenu(_mouse)
		return _mouse
var _layout_editor: TouchLayoutMenu:
	get:
		if _layout_editor == null:
			_layout_editor = TouchLayoutMenu.new()
			add_submenu(_layout_editor)
		return _layout_editor
var _status: ComicCaption
var _is_built: bool = false


## Every level has these settings behind its pause menu, but few players look at them there. So nothing is built before that.
func _ready() -> void:
	hide()


func open() -> void:
	if not _is_built:
		_is_built = true
		super._ready()
	_status.text = ""
	_status.hide()
	super()


func _title() -> String:
	return "Settings"


func _get_scene() -> Dictionary:
	return {
		"actor": &"dez", "mood": &"happy", "size": 175.0, "at": Vector2(0.47, 0.6), "bubble": "Set it up the way\nyou like it.", "voice": &"voice_low",
		"top": Color(0.1, 0.16, 0.26), "bottom": Color(0.42, 0.5, 0.56), "skyline": ["#1d2c40", 0.5, "#ffe0a0"], "edge": Color(0.35, 0.62, 0.7),
	}


func _build() -> void:
	add_back()
	add_heading("Controls")
	var cards: GridContainer = add_grid(3)
	for entry: Array in [
		["Controller", func() -> void: _controller.open(), &"pad", Color(0.16, 0.5, 0.42)], ["Keyboard", func() -> void: _keyboard.open(), &"keyboard", Color(0.24, 0.36, 0.56)],
		["Mouse", func() -> void: _mouse.open(), &"mouse", Color(0.62, 0.3, 0.24)],
	]:
		add_card(entry[0], entry[1], CardArt.device(entry[2], entry[3]), 230.0, cards)
	for section: Array in SECTIONS:
		add_heading(section[0])
		for row: Variant in section[1]:
			if row is StringName and row == MOVEMENT:
				add_options(&"touch_arrows", "Movement control mode", ["Analog Joystick", "Left/Right Buttons"])
			elif row is StringName and row == WINDOW:
				if GraphicsManager.has_window():
					add_options(&"full_screen", "Window mode (F11)", ["Window", "Full screen"])
			elif row is StringName:
				add_button("Touch controls: place, size, opacity", func() -> void: _layout_editor.open())
			elif SettingsManager.RANGES.has(row[0]):
				add_slider(row[0], row[1])
			else:
				add_toggle.callv(row)
	# F11 works while this page is open.
	SettingsManager.changed.connect(_on_setting_changed)
	_status = add_caption()
	add_button("Restore all defaults", _restore_defaults)


func _on_setting_changed(key: StringName) -> void:
	if key == &"full_screen" and _refreshers.has(key):
		_refreshers[key].call()


func _restore_defaults() -> void:
	SettingsManager.reset_values()
	InputRemapper.restore_defaults()
	InputManager.apply_deadzone()
	refresh_values()
	_status.text = "Everything is as it was at first, the controls as well."
	_status.show()

extends Node
## Autoload "SettingsManager". Owns player preferences, stored apart from campaign saves.

signal changed(key: StringName)

const DEFAULTS: Dictionary = {
	&"music_volume": 0.7,
	&"sfx_volume": 0.9,
	&"ambience_volume": 0.8,
	&"voice_volume": 1.0,
	&"dialogue_speed": 1.0,
	&"subtitle_scale": 1.0,
	## Only on a computer. A phone always fills its screen.
	&"full_screen": false,
	&"reduced_effects": false,
	&"performance_mode": false,
	&"battery_saver": false,
	&"show_fps": false,
	&"hud_scale": 1.0,
	&"stick_deadzone": 0.2,
	&"stick_sensitivity": 1.0,
	&"invert_aim_y": false,
	&"vibration": true,
	&"camera_shake": 0.6,
	&"hit_stop": true,
	&"screen_flash": true,
	&"blood": true,
	&"dismemberment": true,
	&"touch_always_visible": false,
	## False: an analog joystick. True: a button for each direction.
	&"touch_arrows": false,
	&"touch_scale": 1.0,
	&"touch_opacity": 0.6,
	&"touch_stick_sensitivity": 1.0,
}
## Allowed range for each numeric setting. Loaded values are clamped to it.
const RANGES: Dictionary = {
	&"music_volume": Vector2(0.0, 1.0),
	&"sfx_volume": Vector2(0.0, 1.0),
	&"ambience_volume": Vector2(0.0, 1.0),
	&"voice_volume": Vector2(0.0, 1.0),
	&"dialogue_speed": Vector2(0.5, 3.0),
	&"subtitle_scale": Vector2(0.8, 1.5),
	&"hud_scale": Vector2(0.8, 1.2),
	&"stick_deadzone": Vector2(0.05, 0.6),
	&"stick_sensitivity": Vector2(0.5, 2.0),
	&"camera_shake": Vector2(0.0, 1.0),
	&"touch_scale": Vector2(0.7, 1.3),
	&"touch_opacity": Vector2(0.2, 1.0),
	&"touch_stick_sensitivity": Vector2(0.5, 2.0),
}

## Tests point this elsewhere so they never touch the player's real settings.
var file_path: String = "user://settings.cfg"
## Changed bindings only: action name -> Array of dictionaries. See InputRemapper.
var bindings: Dictionary = {}
## Changed touch controls only. See TouchLayout.
var touch_layout: Dictionary = {}

var _values: Dictionary = DEFAULTS.duplicate()


func _ready() -> void:
	load_file()


func _notification(what: int) -> void:
	# Android may kill a suspended app without any further warning.
	if what == NOTIFICATION_APPLICATION_PAUSED:
		save_file()


func get_value(key: StringName) -> Variant:
	return _values[key]


## Call save_file() afterwards; sliders change too often to write on every step.
func set_value(key: StringName, value: Variant) -> void:
	var clean: Variant = _sanitise(key, value)
	if _values[key] == clean:
		return
	_values[key] = clean
	changed.emit(key)


func set_touch_layout(layout: Variant) -> void:
	touch_layout = TouchLayout.clean(layout)
	changed.emit(&"touch_layout")


func reset_values() -> void:
	set_touch_layout({})
	for key: StringName in DEFAULTS:
		set_value(key, DEFAULTS[key])


func load_file() -> void:
	var config: ConfigFile = ConfigFile.new()
	var error: Error = config.load(file_path)
	if error != OK:
		if error != ERR_FILE_NOT_FOUND:
			push_warning("Settings unreadable (%s); using defaults" % error_string(error))
		return
	for key: StringName in DEFAULTS:
		set_value(key, config.get_value("settings", key, DEFAULTS[key]))
	var loaded: Variant = config.get_value("input", "bindings", {})
	bindings = loaded if loaded is Dictionary else {}
	set_touch_layout(config.get_value("touch", "layout", {}))


func save_file() -> void:
	var config: ConfigFile = ConfigFile.new()
	for key: StringName in _values:
		config.set_value("settings", key, _values[key])
	config.set_value("input", "bindings", bindings)
	config.set_value("touch", "layout", touch_layout)
	var error: Error = config.save(file_path)
	if error != OK:
		push_warning("Settings could not be saved: %s" % error_string(error))


func _sanitise(key: StringName, value: Variant) -> Variant:
	var default: Variant = DEFAULTS[key]
	if default is bool:
		return value if value is bool else default
	if not (value is float or value is int) or not is_finite(value):
		return default
	var limits: Vector2 = RANGES[key]
	return clampf(value, limits.x, limits.y)

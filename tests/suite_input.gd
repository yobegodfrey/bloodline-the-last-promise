extends TestSuite
## Project settings, bindings, device tracking, remapping and settings storage.

const ON_BOTH: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down", &"jump",
	&"attack_light", &"attack_heavy", &"dodge", &"shoot", &"aim",
	&"switch_melee", &"switch_melee_back", &"lock_on", &"pause", &"objectives",
]
const KEYBOARD_ONLY: Array[StringName] = [&"ghost_fury", &"reload", &"parry", &"interact", &"switch_ranged", &"blade_1", &"blade_2", &"blade_3", &"blade_4"]
const PAD_ONLY: Array[StringName] = [&"aim_left", &"aim_right", &"aim_up", &"aim_down"]
const MENU: Array[StringName] = [
	&"ui_accept", &"ui_cancel", &"ui_left", &"ui_right", &"ui_up", &"ui_down",
]


func run() -> void:
	_test_project()
	_test_bindings()
	_test_families()
	_test_remapping()
	_test_settings()
	await _test_devices()
	await _test_disconnect_releases_input()


func _test_project() -> void:
	var orientation: int = ProjectSettings.get_setting("display/window/handheld/orientation")
	check(orientation == DisplayServer.SCREEN_SENSOR_LANDSCAPE, "orientation is sensor landscape")
	check(not ProjectSettings.get_setting("application/config/quit_on_go_back"), "Back does not quit")
	var main: String = ProjectSettings.get_setting("application/run/main_scene")
	check(load(main) is PackedScene, "main scene loads")


func _test_bindings() -> void:
	for action: StringName in ON_BOTH + KEYBOARD_ONLY:
		if action != &"switch_melee_back":
			check(InputRemapper.get_event(action, false) != null, "%s has a key" % action)
	for action: StringName in ON_BOTH + PAD_ONLY + MENU:
		check(InputRemapper.get_event(action, true) != null, "%s has a pad binding" % action)
	_check_no_duplicates("defaults")


func _check_no_duplicates(context: String) -> void:
	var owners: Dictionary = {}
	for action: StringName in ON_BOTH + KEYBOARD_ONLY + PAD_ONLY:
		for event: InputEvent in InputMap.action_get_events(action):
			var id: String = str(InputRemapper.to_data(event))
			check(not owners.has(id), "%s: %s and %s share %s" % [context, owners.get(id), action, id])
			owners[id] = action


func _test_families() -> void:
	var expected: Dictionary = {
		"Xbox Wireless Controller": InputManager.PadFamily.XBOX,
		"XInput Gamepad": InputManager.PadFamily.XBOX,
		"DualSense Wireless Controller": InputManager.PadFamily.PLAYSTATION,
		"PS4 Controller": InputManager.PadFamily.PLAYSTATION,
		"USB Gamepad": InputManager.PadFamily.GENERIC,
		"": InputManager.PadFamily.GENERIC,
	}
	for pad_name: String in expected:
		check(InputManager.identify_family(pad_name) == expected[pad_name], "family of '%s'" % pad_name)
	InputManager.pad_family = InputManager.PadFamily.PLAYSTATION
	check(InputPrompts.for_pad(&"ghost_fury") == "L2 + Triangle", "PlayStation chord prompt")
	InputManager.pad_family = InputManager.PadFamily.XBOX
	check(InputPrompts.for_pad(&"ghost_fury") == "LT + Y", "Xbox chord prompt")


func _test_remapping() -> void:
	var east: InputEventJoypadButton = InputEventJoypadButton.new()
	east.button_index = JOY_BUTTON_B
	check(InputRemapper.rebind(&"jump", east) == &"dodge", "taking dodge's button swaps with dodge")
	check(_pad_code(&"jump") == JOY_BUTTON_B and _pad_code(&"dodge") == JOY_BUTTON_A, "both pads swapped")
	var trigger: InputEventJoypadMotion = InputEventJoypadMotion.new()
	trigger.axis = JOY_AXIS_TRIGGER_RIGHT
	trigger.axis_value = 0.73
	check(InputRemapper.rebind(&"attack_light", trigger) == &"shoot", "a trigger can be assigned")
	var arrow: InputEventKey = InputEventKey.new()
	arrow.physical_keycode = KEY_LEFT
	check(InputRemapper.rebind(&"jump", arrow) == &"move_left", "a secondary key also swaps")
	var unused: InputEventKey = InputEventKey.new()
	unused.physical_keycode = KEY_P
	check(InputRemapper.rebind(&"dodge", unused) == &"", "an unused key needs no swap")
	_check_no_duplicates("after remapping")
	var saved: Dictionary = SettingsManager.bindings.duplicate(true)

	SettingsManager.save_file()
	InputRemapper.restore_defaults()
	check(_pad_code(&"jump") == JOY_BUTTON_A, "restore defaults")
	check(InputRemapper.get_event(&"ui_accept", true) != null, "menus keep pad support after restore")
	SettingsManager.load_file()
	check(SettingsManager.bindings == saved, "bindings survive save and load")
	InputRemapper.apply_saved()
	check(_pad_code(&"jump") == JOY_BUTTON_B, "saved bindings are applied")

	InputRemapper.restore_defaults()
	SettingsManager.bindings = {"jump": [{"type": "button"}, 7], "dodge": "x", "nope": []}
	InputRemapper.apply_saved()
	check(_pad_code(&"jump") == JOY_BUTTON_A, "damaged bindings fall back to defaults")
	InputRemapper.restore_defaults()


func _pad_code(action: StringName) -> int:
	return InputRemapper.to_data(InputRemapper.get_event(action, true)).get("code", -1)


func _test_settings() -> void:
	SettingsManager.set_value(&"stick_deadzone", 9.0)
	check(is_equal_approx(SettingsManager.get_value(&"stick_deadzone"), 0.6), "values are clamped")
	check(is_equal_approx(InputMap.action_get_deadzone(&"move_left"), 0.6), "dead zone reaches the InputMap")
	SettingsManager.set_value(&"touch_scale", NAN)
	check(SettingsManager.get_value(&"touch_scale") == 1.0, "NaN is rejected")
	SettingsManager.set_value(&"vibration", "yes")
	check(SettingsManager.get_value(&"vibration") == true, "wrong types are rejected")
	SettingsManager.save_file()
	SettingsManager.reset_values()
	SettingsManager.load_file()
	check(is_equal_approx(SettingsManager.get_value(&"stick_deadzone"), 0.6), "settings survive a reload")
	SettingsManager.reset_values()


func _test_devices() -> void:
	InputManager.handle_connection_change(3, true)
	check(InputManager.active_pad == 3, "first pad becomes active")
	InputManager.handle_connection_change(5, true)
	check(InputManager.active_pad == 3, "a second pad does not steal control")
	send_button(JOY_BUTTON_X, true, 5)
	send_button(JOY_BUTTON_X, false, 5)
	await frames(2)
	check(InputManager.active_pad == 5, "using the second pad makes it active")
	InputManager.handle_connection_change(3, false)
	check(InputManager.active_pad == 5, "unplugging the idle pad changes nothing")
	send_touch(0, Vector2(300, 300), true)
	send_touch(0, Vector2(300, 300), false)
	await frames(2)
	check(InputManager.device_kind == InputManager.DeviceKind.TOUCH, "touch takes over")
	await tap_key(KEY_VOLUMEUP)
	check(InputManager.device_kind == InputManager.DeviceKind.TOUCH, "volume keys do not hide touch controls")
	send_axis(JOY_AXIS_LEFT_X, 0.3, 5)
	await frames(2)
	check(InputManager.device_kind == InputManager.DeviceKind.TOUCH, "stick drift does not take over")
	send_axis(JOY_AXIS_LEFT_X, 0.0, 5)
	await tap_key(KEY_G)
	check(InputManager.device_kind == InputManager.DeviceKind.KEYBOARD, "a real key takes over")


func _test_disconnect_releases_input() -> void:
	send_axis(JOY_AXIS_LEFT_X, 1.0, 5)
	await frames(2)
	check(Input.is_action_pressed(&"move_right"), "stick holds move_right")
	InputManager.handle_connection_change(5, false)
	await frames(2)
	check(not Input.is_action_pressed(&"move_right"), "disconnect releases the held stick")
	check(InputManager.device_kind != InputManager.DeviceKind.GAMEPAD, "disconnect leaves gamepad mode")

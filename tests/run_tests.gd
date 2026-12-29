extends SceneTree
## Headless test runner. Exits with code 1 if any check fails.
## Usage: Godot --headless --path . --script res://tests/run_tests.gd

const InputManagerScript: GDScript = preload("res://scripts/input/input_manager.gd")

const ACTIONS_ON_BOTH: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down", &"jump",
	&"attack_light", &"attack_heavy", &"dodge", &"shoot", &"aim",
	&"switch_melee", &"switch_ranged", &"sprint", &"lock_on", &"pause", &"objectives",
]
## On a controller these are chords or contextual presses. See documentation/controls.md.
const ACTIONS_WITHOUT_PAD_BINDING: Array[StringName] = [
	&"ghost_fury", &"reload", &"parry", &"interact",
]
const ACTIONS_PAD_ONLY: Array[StringName] = [
	&"aim_left", &"aim_right", &"aim_up", &"aim_down",
]
const MENU_ACTIONS: Array[StringName] = [
	&"ui_accept", &"ui_cancel", &"ui_left", &"ui_right", &"ui_up", &"ui_down",
]

var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	_test_project_settings()
	_test_input_map()
	_test_pad_families()
	_test_hot_plug()
	await _test_main_scene()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, description: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FAIL: %s" % description)


func _test_project_settings() -> void:
	var orientation: int = ProjectSettings.get_setting("display/window/handheld/orientation")
	_check(orientation == DisplayServer.SCREEN_SENSOR_LANDSCAPE, "orientation is sensor landscape")
	_check(ProjectSettings.has_setting("autoload/InputManager"), "InputManager is an autoload")


func _test_input_map() -> void:
	for action: StringName in ACTIONS_ON_BOTH:
		_check(_has_binding(action, false), "%s has a keyboard binding" % action)
		_check(_has_binding(action, true), "%s has a controller binding" % action)
	for action: StringName in ACTIONS_WITHOUT_PAD_BINDING:
		_check(_has_binding(action, false), "%s has a keyboard binding" % action)
	for action: StringName in ACTIONS_PAD_ONLY:
		_check(_has_binding(action, true), "%s has a controller binding" % action)
	for action: StringName in MENU_ACTIONS:
		_check(_has_binding(action, true), "%s works from a controller" % action)
	_test_no_duplicate_bindings()


## Two gameplay actions on one key or button would fire together.
func _test_no_duplicate_bindings() -> void:
	var owners: Dictionary = {}
	for action: StringName in ACTIONS_ON_BOTH + ACTIONS_WITHOUT_PAD_BINDING + ACTIONS_PAD_ONLY:
		if not InputMap.has_action(action):
			continue
		for event: InputEvent in InputMap.action_get_events(action):
			var id: String = event.as_text()
			_check(not owners.has(id), "%s is bound to both %s and %s" % [id, owners.get(id), action])
			owners[id] = action


func _has_binding(action: StringName, controller: bool) -> bool:
	if not InputMap.has_action(action):
		return false
	for event: InputEvent in InputMap.action_get_events(action):
		var is_pad: bool = event is InputEventJoypadButton or event is InputEventJoypadMotion
		if is_pad == controller:
			return true
	return false


func _test_pad_families() -> void:
	var family: Dictionary = InputManagerScript.PadFamily
	var expected: Dictionary = {
		"Xbox Wireless Controller": family.XBOX,
		"XInput Gamepad": family.XBOX,
		"DualSense Wireless Controller": family.PLAYSTATION,
		"PS4 Controller": family.PLAYSTATION,
		"USB Gamepad": family.GENERIC,
		"": family.GENERIC,
	}
	for pad_name: String in expected:
		_check(
			InputManagerScript.identify_family(pad_name) == expected[pad_name],
			"family of '%s'" % pad_name
		)


func _test_hot_plug() -> void:
	var kinds: Dictionary = InputManagerScript.DeviceKind
	var manager: Node = InputManagerScript.new()
	var seen: Array[String] = []
	manager.controller_connected.connect(func(_d: int, _n: String) -> void: seen.append("on"))
	manager.controller_disconnected.connect(func(_d: int) -> void: seen.append("off"))

	manager.handle_connection_change(3, true)
	_check(manager.active_pad == 3 and manager.device_kind == kinds.GAMEPAD, "pad becomes active")
	manager.handle_connection_change(5, true)
	_check(manager.active_pad == 3, "a second pad does not steal control")
	manager.handle_connection_change(5, false)
	_check(manager.active_pad == 3, "unplugging the idle pad changes nothing")
	manager.handle_connection_change(3, false)
	_check(manager.active_pad == manager.NO_PAD, "active pad is cleared on disconnect")
	_check(manager.device_kind != kinds.GAMEPAD, "falls back to touch or keyboard")
	manager.handle_connection_change(3, true)
	_check(manager.device_kind == kinds.GAMEPAD, "reconnecting restores the pad")
	_check(seen == ["on", "on", "off", "off", "on"], "connection signals fire in order")
	manager.free()


func _test_main_scene() -> void:
	# Autoloads join the tree after _initialize starts, so wait before using them.
	await process_frame
	var path: String = ProjectSettings.get_setting("application/run/main_scene", "")
	var packed: PackedScene = load(path) as PackedScene
	_check(packed != null, "main scene loads")
	if packed == null:
		return
	var scene: Node = packed.instantiate()
	root.add_child(scene)
	await process_frame
	var marker: Node2D = scene.get_node("Marker")
	var start: Vector2 = marker.position
	Input.action_press(&"move_right")
	for i: int in 10:
		await process_frame
	Input.action_release(&"move_right")
	_check(marker.position.x > start.x, "move_right moves the marker")
	_check(is_equal_approx(marker.position.y, start.y), "move_right keeps depth unchanged")
	await _test_pad_event_reaches_scene(scene)
	scene.queue_free()
	await process_frame


## Sends a pad press through the engine's own input pipeline, not a direct method call.
func _test_pad_event_reaches_scene(scene: Node) -> void:
	var press: InputEventJoypadButton = InputEventJoypadButton.new()
	press.device = 0
	press.button_index = JOY_BUTTON_A
	press.pressed = true
	Input.parse_input_event(press)
	await process_frame
	await process_frame
	var manager: Node = root.get_node("InputManager")
	_check(manager.device_kind == InputManagerScript.DeviceKind.GAMEPAD, "pad press activates the pad")
	var label: Label = scene.get_node("Hud/Info/Action")
	_check(label.text == "Last action: jump", "pad button A triggers jump")

extends EncounterSuite
## Keyboard, mouse and controller as a player meets them: what each button does in a fight, how they are changed and kept, what
## happens when a controller comes and goes, and that every page of every menu can be used with a controller alone.
## All input goes through the engine as events, so only the hardware itself is missing.

const BLADES: Array[StringName] = [&"katana", &"axe", &"knives", &"fists"]


func run() -> void:
	seed(4)
	_test_defaults()
	_test_old_settings()
	_test_unbinding()
	_test_words()
	await load_arena()
	remove_barrels()
	await _test_blade_keys()
	await _test_mouse()
	await _test_mouse_interact()
	await _test_mouse_aim()
	await _test_pointer()
	await _test_plugging()
	arena.queue_free()
	await frames(3)
	get_tree().root.size = Vector2i(1920, 1080)
	await frames(3)
	await _test_reach()
	await _test_repeat()
	await _test_menu_button()
	await _test_keyboard_page()
	await _test_controller_page()
	await _test_mouse_page()
	await _test_window_mode()
	await _test_credits()
	await _test_shapes()


# --- Helpers

func send_click(button: MouseButton, pressed: bool, source: int = InputEvent.DEVICE_ID_MOUSE, at: Vector2 = Vector2(960, 300)) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.device = source
	event.position = get_viewport().get_screen_transform() * at
	event.global_position = event.position
	Input.parse_input_event(event)


func click(button: MouseButton, source: int = InputEvent.DEVICE_ID_MOUSE, at: Vector2 = Vector2(960, 300)) -> void:
	send_click(button, true, source, at)
	await frames(2)
	send_click(button, false, source, at)
	await frames(2)


func move_mouse(to: Vector2, by: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.device = InputEvent.DEVICE_ID_MOUSE
	event.position = get_viewport().get_screen_transform() * to
	event.global_position = event.position
	event.relative = get_viewport().get_screen_transform().basis_xform(by)
	Input.parse_input_event(event)
	await frames(1)


func _key(code: Key) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event


func _mouse_button(button: MouseButton) -> InputEventMouseButton:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.device = InputEvent.DEVICE_ID_MOUSE
	event.pressed = true
	return event


func _code(action: StringName, device: InputRemapper.Device, slot: int = 0) -> int:
	var events: Array[InputEvent] = InputRemapper.get_events(action, device)
	return InputRemapper.to_data(events[slot]).code if slot < events.size() else -1


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _wait_ground() -> void:
	for i: int in 200:
		if player.state_machine.is_in(&"Ground"):
			return
		await frames(1)


func _check_no_twins(context: String) -> void:
	var owners: Dictionary = {}
	for action: StringName in InputRemapper.KEYBOARD_ACTIONS:
		for event: InputEvent in InputMap.action_get_events(action):
			var data: Dictionary = InputRemapper.to_data(event)
			check(not owners.has(data), "%s: %s and %s share %s" % [context, owners.get(data), action, data])
			owners[data] = action


# --- Bindings as data

func _test_defaults() -> void:
	var keys: Dictionary = {
		&"blade_1": KEY_1, &"blade_2": KEY_2, &"attack_light": KEY_J, &"attack_heavy": KEY_K, &"dodge": KEY_L, &"shoot": KEY_I, &"aim": KEY_U, &"jump": KEY_SPACE, &"parry": KEY_F, &"interact": KEY_E,
		&"reload": KEY_R, &"ghost_fury": KEY_Q, &"lock_on": KEY_C, &"pause": KEY_ESCAPE, &"objectives": KEY_TAB, &"move_left": KEY_A, &"move_right": KEY_D, &"move_up": KEY_W, &"move_down": KEY_S,
	}
	for action: StringName in keys:
		check(_code(action, InputRemapper.Device.KEYBOARD) == keys[action], "%s stays on its key" % action)
	var buttons: Dictionary = {&"attack_light": 1, &"attack_heavy": 2, &"interact": 3, &"switch_melee": 8, &"switch_ranged": 9, &"switch_melee_back": 4}
	for action: StringName in buttons:
		check(_code(action, InputRemapper.Device.MOUSE) == buttons[action], "%s is on mouse button %d" % [action, buttons[action]])
	var pads: Dictionary = {&"jump": JOY_BUTTON_A, &"dodge": JOY_BUTTON_B, &"attack_light": JOY_BUTTON_X, &"attack_heavy": JOY_BUTTON_Y, &"switch_melee_back": JOY_BUTTON_LEFT_SHOULDER, &"switch_melee": JOY_BUTTON_RIGHT_SHOULDER, &"lock_on": JOY_BUTTON_RIGHT_STICK, &"objectives": JOY_BUTTON_BACK, &"pause": JOY_BUTTON_START, &"aim": JOY_AXIS_TRIGGER_LEFT, &"shoot": JOY_AXIS_TRIGGER_RIGHT}
	for action: StringName in pads:
		check(_code(action, InputRemapper.Device.PAD) == pads[action], "%s is on the right button of an Xbox controller" % action)
	for action: StringName in InputRemapper.KEYBOARD_ACTIONS:
		check(InputRemapper.NAMES.has(action), "%s has a name for the player" % action)
		for event: InputEvent in InputRemapper.get_events(action, InputRemapper.Device.MOUSE):
			check(event.device == InputEvent.DEVICE_ID_MOUSE, "%s listens to real mice only" % action)
	_check_no_twins("defaults")


## Settings of version 0.18.0 and before.
func _test_old_settings() -> void:
	var key: Callable = func(code: int) -> Dictionary: return {"type": "key", "code": code}
	var button: Callable = func(code: int) -> Dictionary: return {"type": "button", "code": code}
	# Jump and dodge had changed places on the pad, light attack was on 1 and the blade on J.
	SettingsManager.bindings = {
		"jump": [key.call(KEY_SPACE), button.call(JOY_BUTTON_B)], "dodge": [key.call(KEY_L), button.call(JOY_BUTTON_A)],
		"attack_light": [key.call(KEY_1), button.call(JOY_BUTTON_X)], "switch_melee": [key.call(KEY_J), button.call(JOY_BUTTON_RIGHT_SHOULDER)],
		"switch_ranged": [key.call(KEY_2), button.call(JOY_BUTTON_LEFT_SHOULDER)],
	}
	InputRemapper.apply_saved()
	check(_code(&"jump", InputRemapper.Device.PAD) == JOY_BUTTON_B and _code(&"dodge", InputRemapper.Device.PAD) == JOY_BUTTON_A, "old pad bindings are kept")
	check(_code(&"attack_light", InputRemapper.Device.KEYBOARD) == KEY_1 and _code(&"switch_melee", InputRemapper.Device.KEYBOARD) == KEY_J, "old keys are kept")
	check(_code(&"attack_light", InputRemapper.Device.MOUSE) == MOUSE_BUTTON_LEFT, "and the mouse is added")
	check(_code(&"dodge", InputRemapper.Device.KEYBOARD, 1) == KEY_V, "as is the second key for dodging")
	check(_code(&"switch_ranged", InputRemapper.Device.KEYBOARD) == KEY_Z and InputRemapper.get_event(&"switch_ranged", true) == null, "what was never changed moves to its new place")
	check(_code(&"blade_2", InputRemapper.Device.KEYBOARD) == KEY_2, "2 takes the second blade")
	check(_code(&"blade_1", InputRemapper.Device.KEYBOARD) not in [-1, KEY_1], "a new action whose key is taken gets a free one")
	_check_no_twins("old settings")
	InputRemapper.restore_defaults()
	for damaged: Variant in [{"jump": 5}, {"jump": {"key": "x"}}, {"jump": {"key": [{"type": "button", "code": 1}]}}, {5: []}, {"jump": {"mouse": [{"type": "mouse", "code": -4}]}}, {"ui_accept": {"key": []}}]:
		SettingsManager.bindings = damaged
		InputRemapper.apply_saved()
		check(_code(&"jump", InputRemapper.Device.KEYBOARD) == KEY_SPACE and InputRemapper.get_event(&"ui_accept", false) != null, "damaged settings change nothing: %s" % damaged)
		InputRemapper.restore_defaults()


func _test_unbinding() -> void:
	var device: InputRemapper.Device = InputRemapper.Device.MOUSE
	check(InputRemapper.rebind(&"shoot", _mouse_button(MOUSE_BUTTON_LEFT)) == &"attack_light", "a taken mouse button is taken over")
	check(_code(&"shoot", device) == 1 and _code(&"attack_light", device) == -1, "and lost by the other action, which has nothing to take in exchange")
	check(InputRemapper.rebind(&"dodge", _mouse_button(12 as MouseButton)) == &"", "any number of buttons will do")
	SettingsManager.save_file()
	InputRemapper.restore_defaults()
	SettingsManager.load_file()
	InputRemapper.apply_saved()
	check(_code(&"shoot", device) == 1 and _code(&"attack_light", device) == -1 and _code(&"dodge", device) == 12, "all of it survives a restart, also what is empty")
	check(InputRemapper.rebind(&"dodge", _key(KEY_V)) == &"dodge" and _code(&"dodge", InputRemapper.Device.KEYBOARD) == KEY_V and _code(&"dodge", InputRemapper.Device.KEYBOARD, 1) == KEY_L, "its own second key changes places with the first")
	InputRemapper.restore_device(device)
	check(_code(&"attack_light", device) == 1 and _code(&"dodge", device) == -1 and _code(&"dodge", InputRemapper.Device.KEYBOARD) == KEY_V, "resetting the mouse leaves the keyboard alone")
	_check_no_twins("after resetting")
	InputRemapper.restore_defaults()
	check(SettingsManager.bindings.is_empty(), "defaults need no space in the file")


func _test_words() -> void:
	check(InputManager.identify_family("Xbox Series X Controller") == InputManager.PadFamily.XBOX and InputManager.identify_family("Microsoft X-Box Series S|X pad") == InputManager.PadFamily.XBOX, "both Series controllers are known")
	check(InputManager.identify_family("Wireless Controller", 0x045e) == InputManager.PadFamily.XBOX and InputManager.identify_family("Wireless Controller", 0x054c) == InputManager.PadFamily.PLAYSTATION, "a name that says nothing is settled by its maker")
	check(InputManager.identify_family("Nintendo Switch Pro Controller") == InputManager.PadFamily.NINTENDO and InputManager.identify_family("Gamepad F310", 0x046d) == InputManager.PadFamily.GENERIC, "others as well")
	InputManager.pad_family = InputManager.PadFamily.NINTENDO
	check(InputPrompts.for_pad(&"jump") == "B" and InputPrompts.for_pad(&"dodge") == "A", "Nintendo letters stand the other way round")
	InputManager.pad_family = InputManager.PadFamily.XBOX
	check(InputPrompts.for_pad(&"switch_ranged") == "LT + LB" and InputPrompts.for_pad(&"parry") == "LT + B", "chords have names")
	var press: InputEventJoypadButton = InputEventJoypadButton.new()
	press.button_index = JOY_BUTTON_LEFT_STICK
	InputRemapper.rebind(&"parry", press)
	check(InputPrompts.for_pad(&"parry") == "L3", "until they get a button of their own")
	InputRemapper.restore_defaults()
	InputManager.pad_family = InputManager.PadFamily.GENERIC
	for family: InputManager.PadFamily in InputManager.PadFamily.values():
		check(InputPrompts.BUTTONS.has(family) and InputPrompts.TRIGGERS.has(family), "every family has names for its buttons")


# --- In a fight

func _test_blade_keys() -> void:
	await place("street_fighter", Vector2(900, 0))
	var loadout: WeaponLoadout = player.combat.loadout
	for i: int in [1, 0, 3, 2, 1]:
		await tap_key([KEY_1, KEY_2, KEY_3, KEY_4][i])
		check(loadout.melee.id == BLADES[i], "%d takes %s, not %s" % [i + 1, BLADES[i], loadout.melee.id])
	check(loadout.ranged.id == &"pistol", "and never touches the gun")
	await tap_key(KEY_X)
	check(loadout.melee.id == &"knives" and loadout.ranged.id == &"pistol", "X takes the next blade")
	await tap_key(KEY_Z)
	check(loadout.ranged.id == &"rifle" and loadout.melee.id == &"knives", "Z the next gun and nothing else")
	loadout.select(&"pistol")
	# Between two blows, where the change makes the next one stronger.
	loadout.select(&"katana")
	player.combat.combo.count = 3
	player.combat.combo._time_left = 5.0
	await tap_key(KEY_J)
	await tap_key(KEY_1)
	check(player.combat._transition_time <= 0.0, "the blade in his hand is not a change")
	await tap_key(KEY_2)
	await _wait_ground()
	check(loadout.melee.id == &"axe", "a number pressed during a blow counts right after it")
	loadout.select(&"katana")


func _test_mouse() -> void:
	await place("street_fighter", Vector2(900, 0))
	var kinds: Array[HitData.Kind] = []
	var note: Callable = func(attack: AttackData) -> void: kinds.append(attack.kind)
	player.combat.swing_started.connect(note)
	await click(MOUSE_BUTTON_LEFT)
	await frames(12)
	check(kinds == [HitData.Kind.LIGHT], "left button: light attack, %s" % [kinds])
	await _wait_ground()
	await click(MOUSE_BUTTON_RIGHT)
	await frames(24)
	check(kinds == [HitData.Kind.LIGHT, HitData.Kind.HEAVY], "right button: heavy attack, %s" % [kinds])
	await _wait_ground()
	kinds.clear()
	await click(MOUSE_BUTTON_LEFT, InputEvent.DEVICE_ID_EMULATION)
	await frames(20)
	check(kinds.is_empty() and player.state_machine.is_in(&"Ground"), "a click that Android makes from a touch does not strike")
	var loadout: WeaponLoadout = player.combat.loadout
	loadout.select(&"katana")
	loadout.select(&"pistol")
	await click(MOUSE_BUTTON_XBUTTON1)
	check(loadout.melee.id == &"axe" and loadout.ranged.id == &"pistol", "first side button: next blade, same gun")
	await click(MOUSE_BUTTON_XBUTTON2)
	check(loadout.melee.id == &"axe" and loadout.ranged.id == &"rifle", "second side button: next gun, same blade")
	check(kinds.is_empty(), "and neither strikes")
	await click(MOUSE_BUTTON_WHEEL_UP)
	check(loadout.melee.id == &"katana", "wheel up: the blade before")
	await click(MOUSE_BUTTON_WHEEL_DOWN)
	check(loadout.melee.id == &"axe", "wheel down: the next one")
	var one: Array[RangedWeaponData] = [loadout.ranged]
	var all: Array[RangedWeaponData] = loadout.ranged_weapons
	loadout.ranged_weapons = one
	var changes: Array[bool] = []
	var count: Callable = func(_weapon: RangedWeaponData) -> void: changes.append(true)
	loadout.ranged_changed.connect(count)
	await click(MOUSE_BUTTON_XBUTTON2)
	check(changes.is_empty(), "with a single gun there is nothing to change")
	loadout.ranged_weapons = all
	loadout.ranged_changed.disconnect(count)
	loadout.select(&"pistol")
	loadout.select(&"katana")
	# Both hands at once: running on the keyboard, striking with the mouse.
	kinds.clear()
	send_key(KEY_D, true)
	await frames(20)
	await click(MOUSE_BUTTON_LEFT)
	await frames(14)
	check(kinds.size() == 1 and Input.is_action_pressed(&"move_right"), "he strikes out of a run steered by keys")
	send_key(KEY_D, false)
	await _wait_ground()
	# And one blow for one press, even if two devices press together.
	kinds.clear()
	send_key(KEY_J, true)
	send_click(MOUSE_BUTTON_LEFT, true)
	await frames(2)
	send_key(KEY_J, false)
	send_click(MOUSE_BUTTON_LEFT, false)
	await frames(14)
	check(kinds.size() == 1, "two devices in the same moment make one blow, %d" % kinds.size())
	player.combat.swing_started.disconnect(note)
	await _wait_ground()


func _test_mouse_interact() -> void:
	await place("street_fighter", Vector2(1200, 0))
	director.clear()
	var item: Interactable = Throwable.INTERACTABLE.instantiate()
	item.position = Vector2(player.position.x + 10.0, 720.0)
	arena.get_node("Actors").add_child(item)
	var used: Array[bool] = []
	item.interacted.connect(func() -> void: used.append(true))
	await frames(4)
	await click(MOUSE_BUTTON_MIDDLE)
	check(used.size() == 1, "middle button: interact, %d" % used.size())
	check(InputPrompts.for_action(&"interact") == "Mouse middle", "and the prompt says so")
	await tap_key(KEY_E)
	check(used.size() == 2 and InputPrompts.for_action(&"interact") == "E", "E does the same, and then the prompt shows E")
	item.queue_free()
	await frames(2)


## While the gun is held up, it points at the pointer. Without a mouse in use nothing changes.
func _test_mouse_aim() -> void:
	await place("street_fighter", Vector2(-700, 0))
	director.clear()
	player.facing = 1
	InputManager._last_mouse = -INF
	send_key(KEY_U, true)
	await frames(5)
	check(player.state_machine.is_in(&"Shoot") and player.input.get_aim() == Vector2.ZERO and player.facing == 1, "with keys alone he aims ahead as before")
	send_key(KEY_U, false)
	await frames(30)
	var middle: Vector2 = player.get_global_transform_with_canvas().origin + Vector2(0, -130)
	send_key(KEY_CTRL, true)
	await move_mouse(middle + Vector2(-400, -200), Vector2(-120, 0))
	await frames(4)
	var aim: Vector2 = player.input.get_aim()
	check(aim.x < -0.6 and aim.y < -0.3 and player.facing == -1, "the pointer behind and above him turns and lifts the gun, %s" % aim)
	await move_mouse(middle + Vector2(500, 0), Vector2(120, 0))
	await frames(4)
	check(player.input.get_aim().x > 0.9 and player.facing == 1, "and follows to the other side")
	var way: Array[Vector2] = []
	var note: Callable = func(_w: RangedWeaponData, _m: Vector2, ends: PackedVector2Array) -> void: way.append(ends[0])
	player.combat.gun.fired.connect(note)
	await tap_key(KEY_G)
	check(way.size() == 1, "G fires with the other hand on the mouse")
	player.combat.gun.fired.disconnect(note)
	send_key(KEY_CTRL, false)
	await frames(40)
	check(player.input.get_aim() == Vector2.ZERO, "lowering the gun ends it")


## Prompts follow the hand that acts, not a bump on the desk.
func _test_pointer() -> void:
	await tap_button(JOY_BUTTON_RIGHT_STICK)
	check(InputManager.device_kind == InputManager.DeviceKind.GAMEPAD and Input.mouse_mode == Input.MOUSE_MODE_HIDDEN or DisplayServer.get_name() == "headless", "the arrow of the mouse hides from a controller")
	await move_mouse(Vector2(500, 500), Vector2(12, 0))
	check(InputManager.device_kind == InputManager.DeviceKind.GAMEPAD, "a nudge does not bring the keyboard back")
	await frames(40)
	for i: int in 4:
		await move_mouse(Vector2(500 + i * 40, 500), Vector2(40, 0))
	check(InputManager.device_kind == InputManager.DeviceKind.KEYBOARD, "a real movement does")
	var changes: Array[int] = [0]
	var note: Callable = func(_kind: InputManager.DeviceKind) -> void: changes[0] += 1
	InputManager.device_changed.connect(note)
	for i: int in 30:
		send_axis(JOY_AXIS_LEFT_X, 0.12 + 0.1 * (i % 2))
		await move_mouse(Vector2(600, 500), Vector2(1, 0))
	check(changes[0] == 0, "a trembling stick changes nothing, %d" % changes[0])
	send_axis(JOY_AXIS_LEFT_X, 0.0)
	InputManager.device_changed.disconnect(note)


func _test_plugging() -> void:
	await place("street_fighter", Vector2(900, 0))
	director.clear()
	var names: Array[String] = []
	var note: Callable = func(_pad: int, pad_name: String) -> void: names.append(pad_name)
	InputManager.controller_connected.connect(note)
	for round_: int in 3:
		InputManager.handle_connection_change(0, true)
		await tap_button(JOY_BUTTON_LEFT_STICK)
		check(InputManager.active_pad == 0 and InputManager.device_kind == InputManager.DeviceKind.GAMEPAD, "round %d: found and in use" % round_)
		send_axis(JOY_AXIS_LEFT_X, 1.0)
		send_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
		await frames(8)
		check(player.velocity.x > 0.0, "round %d: he runs" % round_)
		InputManager.handle_connection_change(0, false)
		await frames(3)
		check(get_tree().paused and arena.pause_menu.visible, "round %d: pulled out, the game waits" % round_)
		for action: StringName in [&"move_right", &"shoot"]:
			check(not Input.is_action_pressed(action), "round %d: %s is let go" % [round_, action])
		InputManager.handle_connection_change(0, true)
		await tap_button(JOY_BUTTON_START)
		check(not get_tree().paused, "round %d: back again, its Menu button goes on" % round_)
		await frames(20)
		check(absf(player.velocity.x) < 1.0, "round %d: and nothing is stuck" % round_)
		await _wait_ground()
	check(names.size() == 6, "each arrival is announced once, %d" % names.size())
	InputManager.controller_connected.disconnect(note)
	InputManager.handle_connection_change(0, false)
	arena.pause_menu.close()
	get_tree().paused = false


# --- Menus

func _open_cover() -> MenuScreen:
	SaveManager.start_new(1)
	SaveManager.data.checkpoint = "market"
	SaveManager.save()
	var cover: MenuScreen = (load("res://scenes/main_menu/main_menu.tscn") as PackedScene).instantiate()
	add_child(cover)
	await tap_button(JOY_BUTTON_LEFT_STICK)
	return cover


## Everything on a page that can be used, found by walking there with the D-pad.
func _walk(menu: MenuScreen) -> Array[Control]:
	var seen: Array[Control] = [_focus()]
	var open: Array[Control] = [_focus()]
	while not open.is_empty():
		var from: Control = open.pop_back()
		for button: JoyButton in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
			if from is Slider and button in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
				continue
			from.grab_focus()
			var toggles: bool = from.gui_input.get_connections().size() > 0 and button in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]
			if toggles:
				continue
			send_button(button, true)
			await frames(1)
			send_button(button, false)
			await frames(1)
			var now: Control = _focus()
			if now != null and not now in seen and menu._column.is_ancestor_of(now):
				seen.append(now)
				open.append(now)
	return seen


func _get_usable(menu: MenuScreen) -> Array[Control]:
	var found: Array[Control] = []
	for node: Node in menu._column.find_children("*", "Control", true, false):
		var control: Control = node as Control
		if control.focus_mode == Control.FOCUS_ALL and control.is_visible_in_tree():
			found.append(control)
	return found


func _test_reach() -> void:
	var cover: MenuScreen = await _open_cover()
	SettingsManager.set_value(&"reduced_effects", true)
	var settings: ControlsMenu = cover._controls
	var pages: Dictionary = {
		"cover": [], "new game": [cover._new_game], "levels": [cover._levels], "weapons": [cover._weapons], "weapon": [cover._weapons, cover._weapons._details], "collection": [cover._collection], "practice": [cover._practice],
		"credits": [cover._credits], "settings": [settings], "controller": [settings, settings._controller], "keyboard": [settings, settings._keyboard], "mouse": [settings, settings._mouse],
	}
	for page: String in pages:
		var menu: MenuScreen = cover
		for step: MenuScreen in pages[page]:
			menu = step
			if page == "weapon" and step == cover._weapons._details:
				cover._weapons._details.show_weapon(WeaponsMenu.WEAPONS[0])
			else:
				step.open()
			await frames(2)
		check(_focus() != null and menu._column.is_ancestor_of(_focus()), "%s: something is chosen at once" % page)
		var reached: Array[Control] = await _walk(menu)
		var missing: Array = _get_usable(menu).filter(func(control: Control) -> bool: return not control in reached).map(func(control: Control) -> String: return str(control.get(&"text")))
		check(missing.is_empty(), "%s: all %d things are reached with the D-pad, not %s" % [page, reached.size(), missing])
		for i: int in range(pages[page].size() - 1, -1, -1):
			await tap_button(JOY_BUTTON_B)
			check(not pages[page][i].visible, "%s: B goes back one page" % page)
	check(cover.visible and _focus() != null, "and ends on the cover")
	SettingsManager.set_value(&"reduced_effects", false)
	# The way in by hand, and back to where he was.
	for name_: String in ["Settings", "Credits", "Weapons", "Collection", "Practice", "Level selection", "New game"]:
		var button: Button = null
		for other: Button in cover.content.find_children("*", "Button", true, false):
			if other.text == name_:
				button = other
		button.grab_focus()
		await tap_button(JOY_BUTTON_A)
		check(cover.has_open_submenu(), "A opens %s" % name_)
		var opened: int = 0
		for node: Node in cover.find_children("*", "Control", true, false):
			opened += int(node is MenuScreen and node.visible)
		check(opened == 1, "one press opens one page, %d" % opened)
		await tap_button(JOY_BUTTON_B)
		await frames(12)
		check(not cover.has_open_submenu() and _focus() == button, "B leads back to %s" % name_)
	cover.queue_free()
	await frames(2)


## Held down, a direction goes on. One push of the stick is one step.
func _test_repeat() -> void:
	var cover: MenuScreen = await _open_cover()
	cover._controls.open()
	cover._controls._keyboard.open()
	await frames(20)
	var first: Control = _focus()
	send_axis(JOY_AXIS_LEFT_Y, 1.0)
	await frames(4)
	var second: Control = _focus()
	check(second != first, "the stick moves the choice")
	await frames(10)
	check(_focus() == second, "by one step at first")
	await frames(60)
	check(_focus().global_position.y != second.global_position.y and cover._controls._keyboard._scroll.scroll_vertical > 100, "and runs down the page while it is held")
	send_axis(JOY_AXIS_LEFT_Y, 0.0)
	await frames(3)
	var last: Control = _focus()
	await frames(40)
	check(_focus() == last, "until it is let go")
	cover._controls._keyboard.close()
	# Left and right on a switch and on a slider.
	var toggle: Button = null
	for button: Button in cover._controls.content.find_children("*", "Button", true, false):
		if button.text.begins_with("Blood:"):
			toggle = button
	toggle.grab_focus()
	await tap_button(JOY_BUTTON_DPAD_RIGHT)
	check(SettingsManager.get_value(&"blood") == false and _focus() == toggle, "right turns a switch")
	await tap_button(JOY_BUTTON_DPAD_LEFT)
	check(SettingsManager.get_value(&"blood") == true, "left turns it back")
	var slider: Slider = cover._controls.content.find_children("*", "Slider", true, false)[0]
	slider.grab_focus()
	var before: float = slider.value
	await tap_button(JOY_BUTTON_DPAD_LEFT)
	check(slider.value < before, "left lowers a slider")
	cover.queue_free()
	await frames(2)
	SettingsManager.reset_values()


func _test_menu_button() -> void:
	var cover: MenuScreen = await _open_cover()
	cover._weapons.open()
	await frames(20)
	await tap_button(JOY_BUTTON_START)
	check(not cover._weapons.visible, "Menu leaves a page")
	for other: Button in cover.content.find_children("*", "Button", true, false):
		if other.text == "Practice":
			other.grab_focus()
	await tap_button(JOY_BUTTON_START)
	check(cover._practice.visible, "and starts what is chosen on the cover")
	cover.queue_free()
	await frames(2)


func _open_page(page: String) -> Array:
	var controls: ControlsMenu = (load("res://scenes/ui/controls_menu.tscn") as PackedScene).instantiate()
	add_child(controls)
	controls.open()
	var menu: BindingsMenu = controls.get(page)
	menu.open()
	await frames(20)
	return [controls, menu]


func _test_keyboard_page() -> void:
	await tap_key(KEY_DOWN)
	var opened: Array = await _open_page("_keyboard")
	var menu: BindingsMenu = opened[1]
	var device: InputRemapper.Device = InputRemapper.Device.KEYBOARD
	for action: StringName in InputRemapper.KEYBOARD_ACTIONS:
		check(menu.get_row(action) != null and menu.get_row(action).text.ends_with(InputPrompts.for_event(InputRemapper.get_event(action, false))), "%s is listed with its key" % action)
	menu.get_row(&"jump").grab_focus()
	check(menu.art.is_lit("key%d" % KEY_SPACE), "the chosen key lights up in the picture")
	await tap_key(KEY_ENTER)
	check(menu.is_listening(), "Enter starts listening")
	await tap_key(KEY_T)
	check(_code(&"jump", device) == KEY_T and not menu.is_listening() and menu.get_row(&"jump").text.ends_with("T"), "a free key is taken at once")
	# A key that is in use.
	await tap_key(KEY_ENTER)
	await tap_key(KEY_J)
	check(menu._question.visible and "Light attack" in menu._question._question.text and _code(&"jump", device) == KEY_T, "a key in use leads to a question first")
	check(_focus() == menu._question._no, "whose safe answer is chosen")
	await tap_key(KEY_ENTER)
	check(not menu._question.visible and _code(&"jump", device) == KEY_T and _code(&"attack_light", device) == KEY_J, "Cancel changes nothing")
	check(_focus() == menu.get_row(&"jump"), "and leads back to the row")
	await tap_key(KEY_ENTER)
	await tap_key(KEY_J)
	menu._question._yes.grab_focus()
	await tap_key(KEY_ENTER)
	check(_code(&"jump", device) == KEY_J and _code(&"attack_light", device) == KEY_T, "Replace gives the other one the old key")
	await tap_key(KEY_ENTER)
	await tap_key(KEY_ESCAPE)
	check(not menu.is_listening() and menu.visible and _code(&"pause", device) == KEY_ESCAPE, "Esc cancels, and does not leave the page")
	_check_no_twins("after the keyboard page")
	# As after a restart: everything forgotten, then read from the file.
	InputRemapper.restore_defaults()
	SettingsManager.load_file()
	InputRemapper.apply_saved()
	check(_code(&"jump", device) == KEY_J and _code(&"attack_light", device) == KEY_T, "both are still there after a restart")
	menu._refresh()
	var reset: Array = menu.content.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return button.text == "Reset keyboard")
	reset[0].pressed.emit()
	check(_code(&"jump", device) == KEY_SPACE and _code(&"attack_light", device) == KEY_J and menu.get_row(&"jump").text.ends_with("Space"), "Reset brings the defaults back")
	opened[0].queue_free()
	await frames(2)


func _test_controller_page() -> void:
	await tap_button(JOY_BUTTON_LEFT_STICK)
	var opened: Array = await _open_page("_controller")
	var menu: ControllerMenu = opened[1]
	check("In use" in menu._connection.text, "the connected controller is shown: %s" % menu._connection.text)
	for entry: Array in PadArt.LEFT + PadArt.RIGHT + PadArt.TOP:
		check(not menu.art._get_words(entry[0]).is_empty(), "%s says what it does" % entry[0])
	menu.get_row(&"attack_heavy").grab_focus()
	check(menu.art.is_lit("button3") and not menu.art.is_lit("button0"), "the chosen button lights up")
	menu.get_row(&"parry").grab_focus()
	check(menu.art.is_lit("axis4") and menu.art.is_lit("button1"), "both of a chord")
	await tap_button(JOY_BUTTON_A)
	await tap_button(JOY_BUTTON_LEFT_STICK)
	check(InputPrompts.for_pad(&"parry") == "L3" or InputManager.pad_family == InputManager.PadFamily.GENERIC and InputPrompts.for_pad(&"parry") == "Left stick press", "a chord can get a button of its own")
	await tap_button(JOY_BUTTON_A)
	await tap_button(JOY_BUTTON_LEFT_STICK)
	check(InputRemapper.get_event(&"parry", true) == null, "and give it back")
	await tap_button(JOY_BUTTON_A)
	await tap_button(JOY_BUTTON_DPAD_LEFT)
	check(menu.is_listening(), "the D-pad cannot be given away")
	await tap_button(JOY_BUTTON_X)
	check(menu._question.visible, "a button in use leads to a question")
	await tap_button(JOY_BUTTON_B)
	check(not menu._question.visible and menu.visible and _code(&"attack_light", InputRemapper.Device.PAD) == JOY_BUTTON_X, "B says no")
	InputManager.handle_connection_change(InputManager.active_pad, false)
	check("No controller" in menu._connection.text or not Input.get_connected_joypads().is_empty(), "pulling it out is seen at once")
	InputManager.handle_connection_change(0, true)
	check("In use" in menu._connection.text, "and so is its return")
	opened[0].queue_free()
	await frames(2)
	InputRemapper.restore_defaults()


func _test_mouse_page() -> void:
	await tap_key(KEY_DOWN)
	var opened: Array = await _open_page("_mouse")
	var menu: MouseMenu = opened[1]
	var device: InputRemapper.Device = InputRemapper.Device.MOUSE
	# With the mouse itself: click the row, then press what it should be.
	var row: Button = menu.get_row(&"attack_heavy")
	var spot: Vector2 = row.get_global_rect().get_center()
	await move_mouse(spot, Vector2(5, 0))
	await click(MOUSE_BUTTON_LEFT, InputEvent.DEVICE_ID_MOUSE, spot)
	check(menu.is_listening(), "a click on a row listens, and is not taken as the answer")
	await click(14 as MouseButton, InputEvent.DEVICE_ID_MOUSE, spot)
	check(_code(&"attack_heavy", device) == 14 and row.text.ends_with("Mouse 14"), "a gaming mouse may send any number: %s" % row.text)
	await click(MOUSE_BUTTON_LEFT, InputEvent.DEVICE_ID_MOUSE, spot)
	await click(MOUSE_BUTTON_XBUTTON1, InputEvent.DEVICE_ID_MOUSE, spot)
	check(menu._question.visible and "Next primary" in menu._question._question.text, "a button in use leads to a question")
	menu._question._yes.pressed.emit()
	await frames(2)
	check(_code(&"attack_heavy", device) == MOUSE_BUTTON_XBUTTON1 and _code(&"switch_melee", device) == 14, "the two change places")
	menu.get_row(&"attack_heavy").pressed.emit()
	await click(MOUSE_BUTTON_XBUTTON1, InputEvent.DEVICE_ID_MOUSE, spot)
	check(_code(&"attack_heavy", device) == -1 and _code(&"attack_heavy", InputRemapper.Device.KEYBOARD) == KEY_K, "the same button again takes it away. The key stays")
	InputRemapper.restore_defaults()
	SettingsManager.load_file()
	InputRemapper.apply_saved()
	check(_code(&"attack_heavy", device) == -1 and _code(&"switch_melee", device) == 14, "it is all in the file")
	InputRemapper.restore_defaults()
	SettingsManager.save_file()
	opened[0].queue_free()
	await frames(2)


## Window or full screen: the setting, both keys, and what is remembered. What the window then does needs a real screen.
func _test_window_mode() -> void:
	var menu: ControlsMenu = ControlsMenu.new()
	add_child(menu)
	await tap_key(KEY_DOWN)
	menu.open()
	await frames(3)
	var choices: Array[Button] = []
	for button: Button in menu.content.find_children("*", "Button", true, false):
		if button.text in ["Window", "Full screen"]:
			choices.append(button)
	check(choices.size() == 2, "Settings offers window and full screen on a computer")
	check(not SettingsManager.get_value(&"full_screen"), "it starts in a window")
	choices[1].pressed.emit()
	check(SettingsManager.get_value(&"full_screen"), "Full screen can be chosen")
	choices[0].pressed.emit()
	check(not SettingsManager.get_value(&"full_screen"), "and the window again")
	await tap_key(KEY_F11)
	check(SettingsManager.get_value(&"full_screen"), "F11 changes it, once for each press")
	check((choices[1] as ComicButton).symbol == &"check" and (choices[0] as ComicButton).symbol == &"ring", "and the open page shows it")
	SettingsManager.load_file()
	check(SettingsManager.get_value(&"full_screen"), "it is remembered at once")
	# On a chosen button, Alt and Enter must not press it as well.
	choices[1].grab_focus()
	var enter: InputEventKey = InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.physical_keycode = KEY_ENTER
	enter.alt_pressed = true
	for pressed: bool in [true, false]:
		enter = enter.duplicate()
		enter.pressed = pressed
		Input.parse_input_event(enter)
		await frames(2)
	check(not SettingsManager.get_value(&"full_screen"), "Alt and Enter change it back, without pressing the chosen button")
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_F11
	key.keycode = KEY_F11
	key.pressed = true
	check(GraphicsManager.is_window_key(key), "F11 is free at first")
	InputRemapper.rebind(&"parry", key)
	check(not GraphicsManager.is_window_key(key), "a player who gives F11 to an action keeps it for that")
	InputRemapper.restore_defaults()
	SettingsManager.set_value(&"full_screen", true)
	menu._restore_defaults()
	check(not SettingsManager.get_value(&"full_screen") and (choices[0] as ComicButton).symbol == &"check", "Restore all defaults goes back to the window")
	SettingsManager.save_file()
	menu.queue_free()
	await frames(2)


func _test_credits() -> void:
	var credits: CreditsMenu = CreditsMenu.new()
	add_child(credits)
	await tap_key(KEY_DOWN)
	credits.open()
	await frames(3)
	var first: Dictionary = credits._panels[0].data
	var second: Dictionary = credits._panels[1].data
	check(first.over == "Created by:" and first.name.to_upper() == "GODFREY MKANDAWIRE", "the creator comes first")
	check(second.over.to_upper() == "AI DEVELOPMENT ASSISTANCE:" and second.name == "Claude", "Claude is named for assistance")
	check(first.height > second.height and first.letters > second.letters * 1.5, "and much smaller")
	var all: String = str(CreditsMenu.PANELS).to_lower()
	check(all.count("creat") == 2 and "kokoro" in all and "chatterbox" in all and "godot" in all and "open sans" in all, "nobody else is called creator, and all parts of others are named")
	for data: Dictionary in CreditsMenu.PANELS:
		for letter: String in String(data.over + data.name).to_upper():
			check(InkLetters.has_letter(letter), "%s can be lettered" % letter)
	await frames(60 * 5)
	var rolled: int = credits._scroll.scroll_vertical
	check(rolled > 40, "the panels roll by, %d" % rolled)
	await tap_key(KEY_DOWN)
	var held: int = credits._scroll.scroll_vertical
	await frames(60)
	check(credits._scroll.scroll_vertical == held, "until somebody takes over")
	check(_focus() != null and credits._column.is_ancestor_of(_focus()), "who can go through them by key or controller")
	credits.queue_free()
	await frames(2)


## The pictures and the rows beside them fit every shape of screen.
func _test_shapes() -> void:
	await tap_button(JOY_BUTTON_LEFT_STICK)
	for shape: Vector2i in [Vector2i(1920, 1080), Vector2i(2400, 1080), Vector2i(1440, 1080), Vector2i(1280, 800)]:
		get_tree().root.size = shape
		await frames(3)
		var view: Rect2 = get_viewport().get_visible_rect()
		for page: String in ["_controller", "_keyboard", "_mouse"]:
			var opened: Array = await _open_page(page)
			var menu: BindingsMenu = opened[1]
			var picture: Rect2 = menu.art.get_global_rect()
			check(view.encloses(picture) and picture.size.x > 500.0, "%s on %s: the picture has room, %s" % [page, shape, picture])
			for row: Array in menu._rows:
				var box: Rect2 = (row[2] as Button).get_global_rect()
				check(box.position.x > picture.end.x - 40.0 and box.end.x < view.end.x and box.size.x > 420.0 and box.size.y >= 84.0, "%s on %s: %s beside it" % [page, shape, row[0]])
			opened[0].queue_free()
			await frames(2)
	get_tree().root.size = Vector2i(1920, 1080)
	await frames(2)

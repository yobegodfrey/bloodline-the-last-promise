extends TestSuite
## Touch controls: who gets a finger, several fingers at once, interrupted touches, layouts of the player's own, screens.

const HOLD: Array[StringName] = [&"jump", &"dodge", &"attack_light", &"attack_heavy", &"shoot", &"parry", &"switch_melee", &"switch_ranged", &"interact"]
## Canvas sizes: 16:9, 18:9, 19.5:9, 20:9, 21:9, 16:10, 4:3, a folding phone, and split screen on a phone held upright.
const SCREENS: Array[Vector2] = [
	Vector2(1920, 1080), Vector2(2160, 1080), Vector2(2340, 1080), Vector2(2400, 1080), Vector2(2520, 1080), Vector2(1920, 1200), Vector2(1920, 1440),
	Vector2(1920, 1720), Vector2(1920, 2100),
]

var stage: PlayableStage
var touch: TouchControls
var item: Interactable
var used: int = 0
## Where the stick rests, in this window.
var thumb: Vector2


func run() -> void:
	_test_solver()
	_test_storage()
	await _open_stage()
	await _test_balloon()
	for on_left: bool in [true, false]:
		await _test_interact_button(on_left)
	await _test_field()
	await _test_moving_and_pressing()
	await _test_same_button()
	await _test_fury_button()
	await _test_interrupted()
	await _test_other_devices()
	await _test_sizes()
	stage.queue_free()
	await frames(2)
	await _test_editor()


func _open_stage() -> void:
	stage = (load("res://scenes/gameplay/movement_test.tscn") as PackedScene).instantiate()
	add_child(stage)
	stage.process_mode = Node.PROCESS_MODE_PAUSABLE
	touch = stage.touch
	item = stage.get_node("Actors/Sign")
	item.interacted.connect(func() -> void: used += 1)
	await _tap(4, Vector2(960, 40))
	check(touch.visible, "a tap shows the controls")
	check(LevelHud.expand("Move with {move_left} {move_right}. {interact} uses things") == "Move with the stick. [Interact] uses things", "hints name what is on the screen")
	thumb = touch.joystick.home
	await _stand_at_sign()


## Near the left end the camera stands still, so the sign and its balloon are on the left of the screen.
func _stand_at_sign() -> void:
	item.position.x = 430.0
	stage.player.respawn(Vector2(430.0, 0.0))
	await frames(40)
	check(stage.player.input.can_interact, "he stands at the sign")


func _tap(finger: int, point: Vector2) -> void:
	send_touch(finger, point, true)
	await frames(3)
	send_touch(finger, point, false)
	await frames(3)


func _is_moving() -> bool:
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down", &"sprint"]:
		if Input.is_action_pressed(action):
			return true
	return touch.joystick.is_held()


## The reported fault: the balloon looks like a button, but touching it started the stick.
func _test_balloon() -> void:
	var box: Rect2 = item.prompt.get_screen_rect()
	check(box.get_center().x < get_viewport().get_visible_rect().size.x * 0.45, "the balloon is on the left, at %s" % box)
	check(item.prompt._get_key() == "TAP", "it says what to do")
	for share: Vector2 in [Vector2(0.5, 0.5), Vector2(0.06, 0.1), Vector2(0.94, 0.9), Vector2(0.06, 0.9)]:
		var before: int = used
		var x: float = stage.player.position.x
		send_touch(0, box.position + box.size * share, true)
		await frames(3)
		check(used == before + 1, "touching the balloon at %s uses the sign" % share)
		check(not _is_moving(), "and does not start the stick")
		send_drag(0, box.position + box.size * share + Vector2(-160, 60))
		await frames(3)
		check(not _is_moving(), "not even when the finger slides away")
		send_touch(0, box.position, false)
		await frames(20)
		check(used == before + 1 and is_equal_approx(stage.player.position.x, x), "once only, and he has not moved")
	stage.player.respawn(Vector2(1300.0, 0.0))
	await frames(40)
	check(touch.find_owner(box.get_center()) != touch.get_control(&"interact"), "without the balloon that place is free")
	await _stand_at_sign()


func _test_interact_button(on_left: bool) -> void:
	var side: String = "left" if on_left else "right"
	var size: Vector2 = get_viewport().get_visible_rect().size
	# On the left it stands right beside the stick, inside the stick's field.
	var target: Vector2 = touch.joystick.home + Vector2(225, -20) if on_left else Vector2(size.x - 700.0, size.y - 200.0)
	_place(&"interact", target)
	var button: TouchControl = touch.get_control(&"interact")
	check(button.home.distance_to(target) < 2.0, "Interact can stand on the %s, at %s" % [side, button.home])
	if on_left:
		check(touch.joystick.contains(button.home), "that is inside the stick's field")
	for i: int in 13:
		var point: Vector2 = button.home + (Vector2.ZERO if i == 12 else Vector2.from_angle(TAU * i / 12.0) * button.radius * 1.12)
		var before: int = used
		send_touch(0, point, true)
		await frames(3)
		check(used == before + 1 and button.is_held(), "%s: a touch at %s uses the sign" % [side, point])
		check(not _is_moving(), "%s: and the stick stays still" % side)
		send_touch(0, point, false)
		await frames(3)
		check(not button.is_held() and not Input.is_action_pressed(&"interact"), "%s: released" % side)
	for i: int in 12:
		var point: Vector2 = button.home + Vector2.from_angle(TAU * i / 12.0) * (button.radius * 1.15 + 12.0)
		if point.distance_to(touch.joystick.home) > touch.joystick.radius:
			check(touch.find_owner(point) == null or touch.find_owner(point) is TouchButton, "%s: a near miss at %s is not the stick" % [side, point])

	# Walking with one finger, using things with another.
	stage.player.respawn(Vector2(300.0, 0.0))
	await frames(30)
	send_touch(0, thumb, true)
	send_drag(0, thumb + Vector2(80, 0))
	await frames(4)
	while not stage.player.input.can_interact:
		await frames(1)
	var strength: float = Input.get_action_strength(&"move_right")
	var count: int = used
	send_touch(1, button.home, true)
	await frames(2)
	check(used == count + 1, "%s: used while walking" % side)
	check(is_equal_approx(Input.get_action_strength(&"move_right"), strength) and stage.player.velocity.x > 0.0, "%s: he walks on, the same way" % side)
	send_touch(1, button.home, false)
	await frames(2)
	check(touch.joystick.is_held() and stage.player.velocity.x > 0.0, "%s: and still after letting go" % side)
	send_touch(0, thumb, false)
	await frames(30)
	check(not _is_moving() and stage.player.velocity.is_zero_approx(), "%s: he stops with the thumb" % side)
	SettingsManager.set_touch_layout({})
	await _stand_at_sign()


func _place(action: StringName, point: Vector2, size: float = 1.0) -> void:
	var entry: Dictionary = TouchLayout.get_entry(SettingsManager.touch_layout, action)
	TouchLayout.place_entry(entry, point, touch.area, touch.placed.fit)
	entry.size = size
	var layout: Dictionary = SettingsManager.touch_layout.duplicate(true)
	layout[action] = entry
	SettingsManager.set_touch_layout(layout)


func _test_field() -> void:
	var stick: TouchJoystick = touch.joystick
	stage.player.respawn(Vector2(1300.0, 0.0))
	await frames(40)
	for way: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2(1, -1).normalized()]:
		var outside: Vector2 = stick.home + way * stick.radius * (TouchJoystick.FIELD + 0.1)
		send_touch(0, outside, true)
		await frames(2)
		check(not _is_moving(), "a touch at %s, outside the field, does nothing" % outside)
		send_drag(0, stick.home)
		await frames(2)
		check(not _is_moving(), "and sliding into the field does not start it either")
		send_touch(0, stick.home, false)
		await frames(2)
	send_touch(0, stick.home + Vector2(120, -120), true)
	await frames(2)
	check(stick.is_held() and Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down").is_zero_approx(), "inside, it centres itself under the thumb")
	send_drag(0, touch.get_control(&"jump").home)
	await frames(2)
	check(not touch.get_control(&"jump").is_held() and Input.is_action_pressed(&"sprint"), "a thumb that slides across a button still steers")
	send_touch(0, Vector2.ZERO, false)
	await frames(2)
	check(not _is_moving() and stick.position.is_equal_approx(stick.home), "and the stick goes home")
	send_touch(0, Vector2(4, thumb.y), true)
	await frames(2)
	check(Input.get_action_strength(&"move_left") > 0.5, "at the very edge of the screen he can still go left")
	send_touch(0, Vector2.ZERO, false)
	await frames(2)


func _test_moving_and_pressing() -> void:
	for action: StringName in HOLD:
		stage.player.respawn(Vector2(1300.0, 0.0))
		await frames(20)
		send_touch(0, thumb, true)
		send_drag(0, thumb + Vector2(85, 0))
		await frames(4)
		var button: TouchControl = touch.get_control(action)
		send_touch(1, button.home, true)
		await frames(2)
		check(Input.is_action_pressed(action) and Input.is_action_pressed(&"move_right"), "%s while moving" % action)
		send_touch(1, button.home, false)
		await frames(2)
		check(not Input.is_action_pressed(action) and Input.is_action_pressed(&"move_right"), "%s: let go, still moving" % action)
		send_touch(0, thumb, false)
		await frames(2)
		check(not _is_moving(), "%s: all released" % action)
	# Every button at the same time, let go in another order.
	for i: int in HOLD.size():
		send_touch(i, touch.get_control(HOLD[i]).home, true)
	await frames(2)
	for action: StringName in HOLD:
		check(Input.is_action_pressed(action), "%s is down together with the others" % action)
	for i: int in [4, 0, 8, 2, 6, 1, 3, 5, 7]:
		send_touch(i, Vector2.ZERO, false)
		await frames(1)
		check(not Input.is_action_pressed(HOLD[i]), "%s goes up with its own finger" % HOLD[i])
	check(touch._owners.is_empty(), "no finger is left over")
	# Aiming belongs to the finger on Shoot alone.
	var shoot: Vector2 = touch.get_control(&"shoot").home
	send_touch(3, shoot, true)
	send_drag(3, shoot + Vector2(-90, 0))
	send_touch(0, thumb, true)
	send_drag(0, thumb + Vector2(80, 0))
	await frames(2)
	check(Input.is_action_pressed(&"aim_left") and Input.is_action_pressed(&"move_right"), "aims left while walking right")
	send_touch(3, shoot, false)
	await frames(2)
	check(not Input.is_action_pressed(&"aim_left") and Input.is_action_pressed(&"move_right"), "aiming ends alone")
	send_touch(0, thumb, false)
	await frames(2)


## There only at a full meter. Before that its place is as empty as the rest of the screen.
func _test_fury_button() -> void:
	var button: TouchButton = touch.get_control(&"ghost_fury") as TouchButton
	var fury: GhostFury = stage.player.combat.fury
	fury.gauge = 0.0
	check(not button.visible and touch.find_owner(button.home) == null, "no Fury button at an empty meter, and nothing to press")
	fury.add(99.9)
	check(not button.visible, "none at 99.9%")
	await _tap(4, button.home)
	check(is_equal_approx(fury.gauge, 99.9) and not fury.is_active, "a tap on its place does nothing")
	fury.add(1.0)
	check(button.visible and button.is_highlighted and touch.find_owner(button.home) == button, "it appears at 100%")
	await frames(30)
	check(button.scale.is_equal_approx(Vector2.ONE), "at its full size")
	send_touch(4, button.home, true)
	await frames(3)
	check(fury.gauge == 0.0 and not button.visible, "it unleashes Ghost Fury and is gone, %.0f left" % fury.gauge)
	send_touch(4, button.home, false)
	await frames(2)
	check(not button.is_held() and not Input.is_action_pressed(&"ghost_fury"), "and nothing stays pressed")
	await frames(240)
	# A new try starts without a meter.
	fury.add(100.0)
	fury.gauge = 0.0
	check(not button.visible, "a meter that is taken away takes the button along")
	var editor: TouchControls = TouchControls.new()
	editor.is_preview = true
	add_child(editor)
	check((editor.get_control(&"ghost_fury") as TouchButton).visible, "the layout editor always shows it")
	editor.queue_free()
	await frames(2)


func _test_same_button() -> void:
	var presses: Array[int] = [0]
	var count: Callable = func(action: StringName) -> void: presses[0] += int(action == &"attack_light")
	stage.player.input.action_pressed.connect(count)
	var light: Vector2 = touch.get_control(&"attack_light").home
	send_touch(1, light, true)
	await frames(2)
	send_touch(2, light + Vector2(20, 0), true)
	await frames(2)
	check(presses[0] == 2, "a second finger on a button presses it again, %d" % presses[0])
	check(not _is_moving(), "and does not fall through to the stick")
	send_touch(1, light, false)
	await frames(2)
	check(Input.is_action_pressed(&"attack_light"), "it stays down while one finger is on it")
	send_touch(2, light, false)
	await frames(2)
	check(not Input.is_action_pressed(&"attack_light"), "and comes up with the last")
	stage.player.input.action_pressed.disconnect(count)
	send_touch(1, thumb, true)
	send_drag(1, thumb + Vector2(80, 0))
	send_touch(2, thumb, true)
	send_touch(2, thumb, false)
	await frames(2)
	check(Input.is_action_pressed(&"move_right"), "a second finger on the stick changes nothing")
	send_touch(1, thumb, false)
	await frames(2)


func _hold_two() -> void:
	send_touch(0, thumb, true)
	send_drag(0, thumb + Vector2(80, 0))
	send_touch(1, touch.get_control(&"shoot").home, true)
	await frames(2)
	check(_is_moving() and Input.is_action_pressed(&"shoot"), "two fingers down")


func _check_released(context: String) -> void:
	await frames(3)
	check(not _is_moving() and not Input.is_action_pressed(&"shoot"), "%s releases everything" % context)
	# The fingers may still be on the glass.
	send_drag(0, thumb + Vector2(-90, 0))
	await frames(2)
	check(not _is_moving(), "%s: an old finger does not take hold again" % context)
	send_touch(0, thumb, false)
	send_touch(1, thumb, false)
	await frames(2)


func _test_interrupted() -> void:
	await _hold_two()
	for finger: int in 2:
		var event: InputEventScreenTouch = InputEventScreenTouch.new()
		event.index = finger
		event.canceled = true
		Input.parse_input_event(event)
	await _check_released("a touch taken back by Android")
	for what: int in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		await _hold_two()
		get_tree().root.propagate_notification(what)
		check(InputManager.fingers.is_empty(), "no finger is counted while another app is in front")
		await _check_released("leaving the app")
		stage.pause_menu.close()
		await frames(2)
	await _hold_two()
	stage.pause()
	await _check_released("pausing")
	stage.pause_menu.close()
	await _hold_two()
	stage.get_node("Hud").hide()
	await _check_released("hiding the controls")
	stage.get_node("Hud").show()
	# The same finger number lands again although its release was lost.
	send_touch(0, thumb, true)
	send_drag(0, thumb + Vector2(80, 0))
	send_touch(0, touch.get_control(&"jump").home, true)
	await frames(2)
	check(not _is_moving() and Input.is_action_pressed(&"jump"), "a finger is never on two controls")
	send_touch(0, thumb, false)
	await frames(2)
	var other: TouchControls = TouchControls.new()
	touch.set_process_input(false)
	add_child(other)
	await _hold_two()
	other.free()
	await frames(2)
	check(not Input.is_action_pressed(&"shoot") and not Input.is_action_pressed(&"move_right"), "leaving the level releases everything")
	send_touch(0, thumb, false)
	send_touch(1, thumb, false)
	touch.set_process_input(true)
	await frames(2)


func _test_other_devices() -> void:
	SettingsManager.set_value(&"touch_always_visible", true)
	send_key(KEY_D, true)
	send_key(KEY_J, true)
	await frames(2)
	send_touch(0, thumb, true)
	send_drag(0, thumb + Vector2(0, -80))
	send_touch(1, touch.get_control(&"attack_light").home, true)
	await frames(2)
	send_touch(0, thumb, false)
	send_touch(1, thumb, false)
	await frames(2)
	check(Input.is_action_pressed(&"move_right") and Input.is_action_pressed(&"attack_light"), "lifting fingers does not let go of keys")
	send_key(KEY_D, false)
	send_key(KEY_J, false)
	await frames(2)
	check(not _is_moving() and not Input.is_action_pressed(&"attack_light"), "the keys release themselves")
	send_axis(JOY_AXIS_LEFT_X, 1.0)
	await frames(2)
	await _tap(0, thumb)
	check(Input.is_action_pressed(&"move_right"), "nor of a controller's stick")
	send_axis(JOY_AXIS_LEFT_X, 0.0)
	await frames(2)
	await _stand_at_sign()
	# With a key the attack attacks, as before; X on a controller uses things.
	var before: int = used
	await tap_key(KEY_E)
	check(used == before + 1, "E uses the sign")
	await frames(20)
	await tap_button(JOY_BUTTON_X)
	check(used == before + 2, "X on a controller uses it, too")
	await frames(40)
	await _tap(1, touch.get_control(&"attack_light").home)
	check(used == before + 2, "Light on the screen only attacks")
	await frames(60)
	SettingsManager.set_value(&"touch_always_visible", false)


## The part that reacts is always the part that is drawn.
func _test_sizes() -> void:
	for size: float in [0.7, 1.0, 1.6]:
		_place(&"interact", thumb + Vector2(700, -60), size)
		var button: TouchControl = touch.get_control(&"interact")
		check(is_equal_approx(button.radius, 68.0 * size) and button.position == button.home, "at %d%% it is drawn larger" % (size * 100))
		check(touch.find_owner(button.home + Vector2(button.radius * 0.99, 0)) == button, "and reacts up to its edge")
		check(touch.find_owner(button.home + Vector2(0, button.radius * 1.17)) == null, "but no farther")
	SettingsManager.set_touch_layout({&"shoot": {"fade": 0.9}})
	check(is_equal_approx(touch.get_control(&"shoot").modulate.a, 0.9) and is_equal_approx(touch.get_control(&"jump").modulate.a, 0.6), "opacity of one button")
	SettingsManager.set_touch_layout({})


## Any layout on any screen: inside the usable part, never closer than the gap.
func _test_solver() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var bad: Dictionary = {}
	var layouts: Array[Dictionary] = [{}, {&"interact": {"corner": Vector2(0, 1), "at": Vector2(470, -250)}}]
	for i: int in 30:
		var custom: Dictionary = {}
		for action: StringName in TouchLayout.CONTROLS:
			if rng.randf() < 0.6:
				custom[action] = {
					"corner": Vector2(rng.randi() % 2, rng.randi() % 2), "at": Vector2(rng.randf_range(-900, 900), rng.randf_range(-900, 900)),
					"size": rng.randf_range(0.7, 1.6),
				}
		layouts.append(custom)
	for i: int in layouts.size():
		for screen: Vector2 in SCREENS:
			for fit: float in [0.5, 0.7, 1.0, 1.3, 1.45]:
				# A notch on the left, rounded corners, a bar below.
				var area: Rect2 = Rect2(90, 24, screen.x - 130, screen.y - 48)
				var placed: Dictionary = TouchLayout.solve(layouts[i], area, fit)
				var fault: String = _find_fault(placed, area)
				if not fault.is_empty():
					bad["layout %d on %s at %s" % [i, screen, fit]] = fault
	check(bad.is_empty(), "every layout fits everywhere, but: %s" % str(bad).left(600))
	for screen: Vector2 in SCREENS:
		var placed: Dictionary = TouchLayout.solve({}, Rect2(Vector2.ZERO, screen), 1.0)
		for action: StringName in TouchLayout.CONTROLS:
			var spec: Array = TouchLayout.CONTROLS[action]
			check((placed[action][0] as Vector2).is_equal_approx(screen * spec[1] + spec[2]), "%s keeps its original place on %s" % [action, screen])
	check(is_equal_approx(SafeArea.fit_for_height(2.6), 1.0), "a usual phone is the measure")
	check(SafeArea.fit_for_height(6.0) < 0.7 and SafeArea.fit_for_height(2.0) > 1.1, "tablets shrink the controls, tiny phones enlarge them")


func _find_fault(placed: Dictionary, area: Rect2) -> String:
	for action: StringName in TouchLayout.CONTROLS:
		if not placed.has(action):
			return "%s has no place" % action
		var reach: Vector2 = Vector2.ONE * placed[action][1]
		if not area.encloses(Rect2(placed[action][0] - reach, reach * 2.0)):
			return "%s is cut off" % action
		if not TouchLayout.is_clear(placed, action, placed[action][0], placed[action][1]):
			return "%s is too close to another" % action
	return ""


func _test_storage() -> void:
	SettingsManager.set_touch_layout({"jump": Vector2(-400, -400)})
	var entry: Dictionary = SettingsManager.touch_layout[&"jump"]
	check(entry.at == Vector2(-400, -400) and entry.corner == Vector2.ONE and entry.size == 1.0, "a layout from an older version still works")
	SettingsManager.set_touch_layout({"jump": "left", 4: Vector2.ZERO, "dodge": Vector2(INF, 0), "nope": Vector2.ONE, "parry": {"size": NAN, "at": 3, "fade": "x"}})
	check(SettingsManager.touch_layout.is_empty(), "nonsense is ignored: %s" % SettingsManager.touch_layout)
	SettingsManager.set_touch_layout({"parry": {"size": 90.0, "fade": 0.0}})
	entry = SettingsManager.touch_layout[&"parry"]
	check(entry.size == TouchLayout.SIZES.y and entry.fade == TouchLayout.FADES.x, "sizes and opacity are limited")
	SettingsManager.set_touch_layout({})


func _test_editor() -> void:
	var editor: TouchLayoutMenu = TouchLayoutMenu.new()
	add_child(editor)
	await tap_button(JOY_BUTTON_RIGHT_STICK)
	editor.open()
	await frames(2)
	var preview: TouchControls = editor._preview
	check(preview.visible, "the controls are shown even with a pad")
	check(get_viewport().gui_get_focus_owner() == editor._move, "a pad starts on Move")
	var reached: Dictionary = {}
	# Follow every arrow from every button.
	var open: Array[Control] = [editor._move]
	while not open.is_empty():
		var from: Control = open.pop_back()
		reached[from] = true
		for arrow: JoyButton in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT]:
			from.grab_focus()
			await tap_button(arrow)
			var next: Control = get_viewport().gui_get_focus_owner()
			if not reached.has(next) and next not in open:
				open.append(next)
	var missed: PackedStringArray = []
	for button: Button in editor.content.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and not reached.has(button):
			missed.append(button.text)
	check(missed.is_empty(), "a pad reaches every button of the panel, not %s" % missed)

	# Pad: move with the arrows.
	editor.select(&"jump")
	var jump: TouchControl = preview.get_control(&"jump")
	var before: Vector2 = jump.home
	editor._move.grab_focus()
	await tap_button(JOY_BUTTON_A)
	for i: int in 3:
		await tap_button(JOY_BUTTON_DPAD_DOWN)
	check(jump.home.is_equal_approx(before + Vector2(0, 30)), "a pad moves a control, %s to %s" % [before, jump.home])
	await tap_button(JOY_BUTTON_B)
	check(editor.visible and editor.mode == TouchLayoutMenu.Mode.EDIT, "B ends moving only")

	# Finger: drag Interact beside the stick.
	var interact: TouchControl = preview.get_control(&"interact")
	var target: Vector2 = preview.joystick.home + Vector2(230, -40)
	await _drag(interact.home, target)
	check(interact.home.distance_to(target) < 2.0, "a finger drags Interact to the left, to %s" % interact.home)
	check(not Input.is_action_pressed(&"interact"), "without pressing it")
	check(SettingsManager.touch_layout.is_empty(), "nothing counts before Save")
	await _drag(interact.home, preview.joystick.home)
	check(_find_fault(preview.placed, preview.area).is_empty(), "dropped on the stick, it lands beside it")

	# Size and opacity.
	editor.select(&"interact")
	var radius: float = interact.radius
	for i: int in 3:
		editor.resize(&"interact", 0.1)
	check(is_equal_approx(interact.radius, radius * 1.3), "three steps make it 30% larger")
	for i: int in 12:
		editor.resize(&"interact", 0.1)
	check(is_equal_approx(interact.radius, radius * 1.6) and _find_fault(preview.placed, preview.area).is_empty(), "it stops at 160%, and still has room")
	editor.change_fade(&"interact", 0.2)
	check(is_equal_approx(interact.modulate.a, 0.8), "opacity changes")
	editor.reset_one(&"jump")
	check(jump.home.is_equal_approx(before), "one control can be put back")

	# Trying it.
	editor._set_mode(TouchLayoutMenu.Mode.TRY)
	await frames(2)
	send_touch(1, interact.home, true)
	send_touch(2, preview.joystick.home, true)
	send_drag(2, preview.joystick.home + Vector2(90, 0))
	await frames(3)
	check(interact.is_held() and preview.joystick.is_held() and "Interact" in editor._help.text, "Try it shows what is pressed: %s" % editor._help.text)
	check(not Input.is_action_pressed(&"interact") and not Input.is_action_pressed(&"move_right"), "and the game gets none of it")
	send_touch(1, interact.home, false)
	send_touch(2, interact.home, false)
	await frames(2)
	await _tap(0, editor._stop.get_global_rect().get_center())
	check(editor.mode == TouchLayoutMenu.Mode.EDIT, "Stop trying goes back")

	# Leaving without saving.
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(2)
	check(editor.visible and "Not saved" in editor._help.text, "Back warns first")
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(2)
	check(not editor.visible and SettingsManager.touch_layout.is_empty(), "the second Back drops the changes")

	# Saving, and a restart.
	editor.open()
	await frames(2)
	await _drag(interact.home, target)
	editor.resize(&"interact", 0.2)
	editor.change_fade(&"interact", 0.3)
	var home: Vector2 = interact.home
	editor.save()
	await frames(2)
	check(not editor.visible and SettingsManager.touch_layout.has(&"interact"), "Save keeps it")
	var kept: Dictionary = SettingsManager.touch_layout.duplicate(true)
	SettingsManager.touch_layout = {}
	SettingsManager.load_file()
	check(SettingsManager.touch_layout == kept, "the layout survives a restart")
	var real: TouchControls = TouchControls.new()
	add_child(real)
	var button: TouchControl = real.get_control(&"interact")
	check(button.home.is_equal_approx(home) and is_equal_approx(button.radius, 68.0 * 1.2) and is_equal_approx(button.modulate.a, 0.9), "and the game uses it")
	editor.open()
	editor.reset_all()
	editor.save()
	check(SettingsManager.touch_layout.is_empty() and button.home.is_equal_approx(real.area.end + Vector2(-130, -500)), "Reset all and Save bring back the original layout")
	SettingsManager.set_touch_layout(kept)
	SettingsManager.reset_values()
	check(SettingsManager.touch_layout.is_empty(), "so does Restore defaults")
	real.queue_free()
	editor.queue_free()
	await frames(2)


func _drag(from: Vector2, to: Vector2) -> void:
	send_touch(0, from, true)
	await frames(2)
	for i: int in 4:
		send_drag(0, from.lerp(to, (i + 1) / 4.0))
		await frames(1)
	send_touch(0, to, false)
	await frames(2)

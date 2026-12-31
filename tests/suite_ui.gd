extends TestSuite
## Menus by pad, keyboard and touch, plus touch control layout, multi-touch and disconnection.

const SCREENS: Array[Vector2] = [
	Vector2(1920, 1080), Vector2(2160, 1080), Vector2(2340, 1080), Vector2(2400, 1080), Vector2(1920, 1440),
]


func run() -> void:
	await _test_controls_menu_by_pad()
	await _test_slider_by_keyboard()
	await _test_stage_pause_and_touch()


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _test_controls_menu_by_pad() -> void:
	var menu: MenuScreen = (load("res://scenes/main_menu/main_menu.tscn") as PackedScene).instantiate()
	add_child(menu)
	await tap_button(JOY_BUTTON_RIGHT_STICK)
	check(_focus() is Button and _focus().text == "New game", "a pad gets a focused button")
	for i: int in 3:
		await tap_button(JOY_BUTTON_DPAD_DOWN)
	check(_focus().text == "Settings", "D-pad moves focus")
	await tap_button(JOY_BUTTON_A)
	var controls: ControlsMenu = menu.get_node("Controls")
	check(controls.visible, "A opens Settings")
	check(_focus() is Button and _focus().text == "Controller", "focus moves into the opened menu")

	var reached: Array[Control] = []
	for i: int in 40:
		if _focus() in reached:
			break
		reached.append(_focus())
		await tap_button(JOY_BUTTON_DPAD_DOWN)
	# One of the three pages for devices, 11 sliders, 10 toggles, the way to move, the layout editor and defaults.
	check(reached.size() == 23, "every control is reachable by pad, reached %d" % reached.size())

	controls._back.grab_focus()
	check(_focus() == controls._back, "Back can take the focus")
	controls._find_focusable(controls.content).grab_focus()
	await tap_button(JOY_BUTTON_DPAD_UP)
	check(_focus() == controls._back, "and is reached by going up from the first row")
	await tap_button(JOY_BUTTON_DPAD_DOWN)
	check(controls.content.is_ancestor_of(_focus()), "from where the way leads down again")

	var page: ControllerMenu = controls._controller
	page.open()
	await frames(12)
	page.get_row(&"jump").grab_focus()
	await tap_button(JOY_BUTTON_A)
	check(page.is_listening(), "A starts listening")
	await tap_button(JOY_BUTTON_B)
	check(not page.is_listening() and page.visible, "B is captured instead of going back")
	page._question._yes.grab_focus()
	await tap_button(JOY_BUTTON_A)
	check(InputRemapper.get_event(&"jump", true).button_index == JOY_BUTTON_B, "jump is now B")
	check(InputRemapper.get_event(&"dodge", true).button_index == JOY_BUTTON_A, "dodge took A")
	check(is_instance_valid(_focus()), "focus survives remapping")
	await tap_button(JOY_BUTTON_A)
	check(page.is_listening(), "A still confirms in menus after remapping")
	await frames(320)
	check(not page.is_listening(), "listening times out, so it cannot trap the player")
	await tap_button(JOY_BUTTON_B)
	await frames(12)
	check(not page.visible and controls.visible, "B leads back to Settings")

	await tap_button(JOY_BUTTON_B)
	check(not controls.visible and menu.visible, "B closes Settings")
	check(_focus().text == "Settings", "focus returns to where it was")
	await tap_button(JOY_BUTTON_B)
	check(menu.visible, "B does nothing on the first screen")
	InputRemapper.restore_defaults()
	menu.queue_free()
	await frames(2)


func _test_slider_by_keyboard() -> void:
	var controls: ControlsMenu = (load("res://scenes/ui/controls_menu.tscn") as PackedScene).instantiate()
	add_child(controls)
	await tap_key(KEY_DOWN)
	controls.open()
	await frames(2)
	var slider: HSlider = controls.content.find_children("*", "HSlider", true, false)[0]
	var before: float = slider.value
	slider.grab_focus()
	await tap_key(KEY_RIGHT)
	check(is_equal_approx(SettingsManager.get_value(&"music_volume"), before + 0.05), "right arrow raises the slider")
	controls._restore_defaults()
	check(is_equal_approx(slider.value, before), "restore defaults refreshes the slider")
	controls.queue_free()
	await frames(2)


func _test_stage_pause_and_touch() -> void:
	var stage: Node = (load("res://scenes/gameplay/movement_test.tscn") as PackedScene).instantiate()
	add_child(stage)
	stage.process_mode = Node.PROCESS_MODE_PAUSABLE
	await frames(2)
	var touch: TouchControls = stage.get_node("Hud/TouchControls")
	var player: Player = stage.player
	_test_layout(touch)

	await tap_button(JOY_BUTTON_RIGHT_STICK)
	check(not touch.visible, "touch controls hide for a pad")
	SettingsManager.set_value(&"touch_always_visible", true)
	check(touch.visible, "the override shows them anyway")
	SettingsManager.set_value(&"touch_always_visible", false)
	send_touch(0, Vector2(900, 300), true)
	send_touch(0, Vector2(900, 300), false)
	await frames(2)
	check(touch.visible, "a tap brings them back")

	# Finger 0 steers while finger 1 jumps.
	var thumb: Vector2 = touch.joystick.home
	var jump: TouchButton = _button(touch, &"jump")
	send_touch(0, thumb, true)
	send_drag(0, thumb + Vector2(70, 0))
	await frames(20)
	check(player.velocity.x > 0.0 and player.visual.animation == &"run", "the joystick runs, half pushed as well")
	send_drag(0, thumb + Vector2(200, 0))
	await frames(20)
	check(player.visual.animation == &"run", "and at its edge")
	send_touch(1, jump.position, true)
	await frames(3)
	check(player.state_machine.current.name == &"Jump", "a second finger jumps while steering")
	send_touch(1, jump.position, false)
	await frames(2)
	check(Input.is_action_pressed(&"move_right"), "lifting the jump finger keeps steering")
	send_touch(0, thumb, false)
	await frames(80)
	check(player.velocity.is_zero_approx(), "lifting the thumb stops")

	# Pause with a finger still on the stick.
	send_touch(0, thumb, true)
	send_drag(0, thumb + Vector2(100, 0))
	send_touch(1, _button(touch, &"pause").position, true)
	await frames(3)
	check(get_tree().paused and stage.pause_menu.visible, "the touch pause button pauses")
	check(not Input.is_action_pressed(&"move_right"), "pausing releases the joystick")
	send_touch(1, Vector2.ZERO, false)
	send_touch(0, Vector2.ZERO, false)
	await frames(2)

	await tap_button(JOY_BUTTON_START)
	check(not get_tree().paused, "Start resumes")
	check(touch.visible == false, "and the pad hides touch controls")
	await tap_button(JOY_BUTTON_START)
	check(get_tree().paused and _focus() != null and _focus().text == "Resume", "Start pauses with focus")
	await tap_button(JOY_BUTTON_B)
	check(not get_tree().paused, "B resumes")
	check(player.state_machine.current.name == &"Ground", "that B press does not also dodge")

	# Unplug the active pad mid-run.
	send_axis(JOY_AXIS_LEFT_X, 1.0)
	await frames(15)
	InputManager.handle_connection_change(InputManager.active_pad, false)
	await frames(2)
	check(get_tree().paused and stage.pause_menu.visible, "unplugging the pad pauses")
	await tap_key(KEY_DOWN)
	check(_focus() != null, "the keyboard can take over the pause menu")
	stage.pause_menu.close()
	await frames(30)
	check(player.velocity.is_zero_approx(), "Mabullet does not keep running afterwards")

	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
	check(get_tree().paused, "suspending the app pauses")
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(2)
	check(not get_tree().paused, "Android Back closes the pause menu")
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(2)
	check(get_tree().paused, "Android Back pauses during play")
	get_tree().paused = false
	stage.queue_free()
	await frames(2)


func _button(touch: TouchControls, action: StringName) -> TouchButton:
	for button: TouchButton in touch.buttons:
		if button.action == action:
			return button
	return null


func _test_layout(touch: TouchControls) -> void:
	for size_scale: float in [0.7, 1.0, 1.3]:
		SettingsManager.set_value(&"touch_scale", size_scale)
		for screen: Vector2 in SCREENS:
			# A 90 px notch on the left and a 40 px one on the right.
			var area: Rect2 = Rect2(90, 0, screen.x - 130, screen.y)
			touch.layout(area)
			var context: String = "%s at %d%%" % [screen, size_scale * 100]
			for i: int in touch.buttons.size():
				var button: TouchButton = touch.buttons[i]
				var reach: Vector2 = Vector2.ONE * button.radius
				check(area.encloses(Rect2(button.position - reach, reach * 2.0)), "%s fits, %s" % [button.action, context])
				for j: int in range(i + 1, touch.buttons.size()):
					var other: TouchButton = touch.buttons[j]
					check(
						button.position.distance_to(other.position) > button.radius + other.radius,
						"%s overlaps %s, %s" % [button.action, other.action, context]
					)
	SettingsManager.set_value(&"touch_scale", 1.0)
	touch.refresh()

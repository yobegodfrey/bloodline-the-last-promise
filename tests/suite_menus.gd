extends TestSuite
## The comic look of the menus: lettering, buttons, transitions that never hold the player up, and pages that fit every screen.

const SCREENS: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(2400, 1080), Vector2i(1440, 1080), Vector2i(2520, 1080), Vector2i(1280, 800)]

var main: MenuScreen


func run() -> void:
	_test_letters()
	_test_cards()
	await _test_buttons()
	await _test_transitions()
	await _test_calm()
	await _test_screens()
	await _test_way_back()
	await _test_results()
	await _test_defeat_page()
	await _test_memory()


func _test_letters() -> void:
	for letter: String in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,:!?'-+/%<>()":
		check(InkLetters.has_letter(letter) and not InkLetters._get_strokes(letter, 0.0).is_empty(), "the letter %s can be drawn" % letter)
		for stroke: PackedVector2Array in InkLetters._get_strokes(letter, 0.1):
			check(not InkBatch._stroke(stroke, 0.4).is_empty(), "and has an outline: %s" % letter)
	check(InkLetters.get_width("Weapons", 50.0) > InkLetters.get_width("Axe", 50.0), "longer words are wider")
	check(InkLetters.get_width("A LONG LINE", InkLetters.fit("A long line", 60.0, 200.0)) < 200.5, "words shrink to fit")
	check(InkLetters.fit("Hi", 60.0, 900.0) == 60.0, "but never grow")


func _test_cards() -> void:
	for level: Dictionary in Campaign.get_levels():
		check(CardArt._find_boss(level.boss) != &"thug", "%s has a picture of its boss" % level.id)
	for weapon: Resource in WeaponsMenu.WEAPONS:
		check(WeaponArt.get_bounds(weapon.id).size.x > 40.0, "%s has a picture" % weapon.id)
	for sound: StringName in [&"menu_select", &"menu_back", &"page_turn", &"bubble", &"title_slam", &"star_hit", &"voice_mabullet", &"voice_nia", &"voice_low"]:
		check(AudioManager.get_sound(sound) != null, "sound %s exists" % sound)


func _open_main() -> void:
	SaveManager.start_new(1)
	SaveManager.data.checkpoint = "market"
	SaveManager.save()
	main = (load("res://scenes/main_menu/main_menu.tscn") as PackedScene).instantiate()
	add_child(main)
	await tap_button(JOY_BUTTON_RIGHT_STICK)


func _close_main() -> void:
	main.queue_free()
	await frames(2)


func _test_buttons() -> void:
	var button: ComicButton = ComicButton.new("Difficulty:  Hard")
	button.size = Vector2(700, 88)
	add_child(button)
	var pressed: Array[int] = [0]
	button.pressed.connect(func() -> void: pressed[0] += 1)
	button.appear(0.0)
	button.grab_focus()
	await frames(20)
	check(is_equal_approx(button._heat, 1.0), "the chosen button lights up")
	send_button(JOY_BUTTON_A, true)
	await frames(6)
	check(button._push > 0.9, "goes down with the finger")
	send_button(JOY_BUTTON_A, false)
	await frames(2)
	check(pressed[0] == 1 and button._flash > 0.0, "and answers the press")
	button.release_focus()
	await frames(40)
	check(not button.is_processing() and is_zero_approx(button._heat), "at rest it costs nothing")
	button.queue_free()


## The colours sweep for a third of a second. The game listens all the time.
func _test_transitions() -> void:
	await _open_main()
	main._weapons.open()
	check(main._weapons.visible and main._weapons.modulate.a == 0.0, "the page waits behind the colours")
	check(get_viewport().gui_get_focus_owner() == main._weapons._buttons[0], "but the focus is there at once")
	await tap_button(JOY_BUTTON_DPAD_RIGHT)
	check(get_viewport().gui_get_focus_owner() == main._weapons._buttons[1], "and moves during the sweep")
	await frames(10)
	check(main._weapons.modulate.a == 1.0 and not main.backdrop.visible, "then it shows, and the cover behind is no longer drawn")
	main._weapons.close()
	check(not main._weapons.visible and main.backdrop.visible, "closing is immediate, too")
	await frames(10)
	check(main._margin.modulate.a == 1.0, "the buttons of the cover are back")
	check((main.backdrop as CoverArt)._age >= 2.0, "and the name does not slam again")
	# As fast as anyone can press.
	for i: int in 6:
		main._weapons.open()
		await frames(i % 3)
		main._weapons.close()
		main._levels.open()
		await frames(i % 2)
		main._levels.close()
	await frames(30)
	check(main._margin.modulate.a == 1.0 and main._margin.visible and main.backdrop.visible and SceneRouter._turn >= 2.0, "hasty presses leave nothing half open")
	main._collection.open()
	SceneRouter._finish_turn()
	main._weapons.open()
	main._weapons.close()
	main._collection.close()
	await _close_main()
	await frames(20)
	check(SceneRouter._turn >= 2.0 and not SceneRouter._at_cover.is_valid(), "a sweep outlives its menu without harm")


func _test_calm() -> void:
	SettingsManager.set_value(&"reduced_effects", true)
	await _open_main()
	main._weapons.open()
	check(main._weapons.modulate.a == 1.0 and SceneRouter._turn >= 2.0, "with reduced effects a page is simply there")
	check(main._weapons._buttons[0]._age > ComicButton.POP_TIME, "and nothing pops")
	main._weapons.close()
	check(main._margin.modulate.a == 1.0, "in both directions")
	SettingsManager.set_value(&"reduced_effects", false)
	await _close_main()


## Every page on every shape: the buttons stand inside the screen, wide enough and tall enough for a thumb.
func _test_screens() -> void:
	var before: Vector2i = get_tree().root.size
	await _open_main()
	for shape: Vector2i in SCREENS:
		get_tree().root.size = shape
		await frames(3)
		var view: Rect2 = get_viewport().get_visible_rect()
		for menu: MenuScreen in [main, main._new_game, main._levels, main._weapons, main._collection, main._practice, main._credits, main._controls]:
			if menu != main:
				menu.open()
			await frames(3)
			var narrow: String = ""
			for button: Button in menu.content.find_children("*", "Button", true, false):
				var box: Rect2 = button.get_global_rect()
				if button.is_visible_in_tree() and (box.position.x < 0.0 or box.end.x > view.end.x or box.size.x < 200.0 or box.size.y < 84.0):
					narrow = "%s at %s" % [button.text, box]
			check(narrow.is_empty(), "%s on %s: %s" % [menu.get_script().resource_path.get_file(), shape, narrow])
			var scroll: Control = menu.content.get_parent().get_parent()
			check(menu.content.size.x <= scroll.size.x, "nothing hangs over the side")
			if menu != main:
				menu.close()
		var exit: Array[Node] = main.content.find_children("*", "Button", true, false)
		check(exit.back().get_global_rect().end.y <= view.end.y + 1.0, "the whole cover fits without scrolling on %s" % shape)
	get_tree().root.size = before
	await _close_main()


## The way back stands still while everything else scrolls, on every page and every shape of screen.
func _test_way_back() -> void:
	var before: Vector2i = get_tree().root.size
	await _open_main()
	for shape: Vector2i in SCREENS:
		get_tree().root.size = shape
		await frames(3)
		for menu: MenuScreen in [main._new_game, main._levels, main._weapons, main._collection, main._practice, main._credits, main._controls]:
			menu.open()
			await frames(3)
			var name_: String = "%s on %s" % [menu.title.words, shape]
			check(menu.content.find_children("*", "Button", true, false).all(func(button: Button) -> bool: return button.mouse_filter == Control.MOUSE_FILTER_PASS), "%s: a swipe may start on any button" % name_)
			var place: Rect2 = menu._back.get_global_rect()
			var bar: VScrollBar = menu._scroll.get_v_scroll_bar()
			var steps: int = 6 if menu == main._controls else 2
			for i: int in steps + 1:
				menu._scroll.scroll_vertical = int((bar.max_value - bar.page) * i / steps)
				await frames(1)
				check(menu._back.get_global_rect() == place and menu._back.is_visible_in_tree(), "%s: Back stands still, %d of %d" % [name_, i, steps])
				check(menu.find_button(place.get_center()) == menu._back, "%s: and nothing covers it" % name_)
			check(get_viewport().get_visible_rect().encloses(place) and place.size.x >= 200.0 and place.size.y >= 84.0, "%s: Back is on the screen and large enough" % name_)
			check(place.end.y <= menu._scroll.get_global_rect().position.y + 1.0, "%s: above everything that scrolls" % name_)
			menu.close()
	get_tree().root.size = before
	await _close_main()
	# In the middle of a game: settings lead back to the pause menu, not into the fight, and keep what was changed.
	var stage: PlayableStage = (load("res://scenes/gameplay/movement_test.tscn") as PackedScene).instantiate()
	add_child(stage)
	stage.process_mode = Node.PROCESS_MODE_PAUSABLE
	await frames(3)
	stage.pause()
	var controls: ControlsMenu = stage.pause_menu._controls
	for finger: int in [0, 1]:
		controls.open()
		await frames(20)
		SettingsManager.set_value(&"music_volume", 0.35)
		controls._scroll.scroll_vertical = 900
		await frames(2)
		var point: Vector2 = controls._back.get_global_rect().get_center()
		if finger == 1:
			# The other thumb still rests on the glass.
			send_touch(0, Vector2(300, 900), true)
			await frames(2)
		send_touch(finger, point, true)
		await frames(3)
		send_touch(finger, point, false)
		await frames(3)
		if finger == 1:
			send_touch(0, Vector2(300, 900), false)
			await frames(2)
		check(not controls.visible and stage.pause_menu.visible and stage.pause_menu._margin.visible, "finger %d: Back leads to the pause menu" % finger)
		check(get_tree().paused, "finger %d: the game does not go on" % finger)
		check(is_equal_approx(SettingsManager.get_value(&"music_volume"), 0.35), "finger %d: and the settings are kept" % finger)
	# The two answers to one question.
	controls.open()
	await frames(20)
	var options: Array[ComicButton] = []
	for button: Button in controls.content.find_children("*", "Button", true, false):
		if button.text in ["Analog Joystick", "Left/Right Buttons"]:
			options.append(button)
	check(options.size() == 2 and options[0].symbol == &"check" and options[1].symbol == &"ring", "the stick is chosen at first")
	options[1].pressed.emit()
	check(stage.touch.uses_arrows and options[1].symbol == &"check" and options[0].symbol == &"ring", "one press changes the controls behind the menu")
	options[1].pressed.emit()
	check(stage.touch.uses_arrows, "pressing it again changes nothing")
	controls._layout_editor.open()
	await frames(3)
	check(controls._layout_editor._preview.uses_arrows and controls._layout_editor._preview.get_control(&"move_left") != null, "the layout editor shows them, too")
	controls._layout_editor._back.pressed.emit()
	check(not controls._layout_editor.visible and controls.visible, "and leads back to the settings")
	options[0].pressed.emit()
	check(not stage.touch.uses_arrows, "and back to the stick")
	controls.close()
	stage.pause_menu.close()
	SettingsManager.reset_values()
	stage.queue_free()
	await frames(2)


func _test_results() -> void:
	var results: ResultsMenu = ResultsMenu.new()
	add_child(results)
	await tap_button(JOY_BUTTON_RIGHT_STICK)
	results.show_results(Campaign.get_level("level_02"), SaveManager.TEMPLATE.run, 2, 60)
	check(results._goals._items.size() == Campaign.get_goals(Campaign.get_level("level_02"), SaveManager.TEMPLATE.run).size(), "every goal is listed")
	check(get_viewport().gui_get_focus_owner() == results._next, "the next level can be chosen at once")
	await frames(100)
	check(results._heard == 2, "one stroke of the hammer for each star")
	get_tree().paused = false
	results.queue_free()
	await frames(2)


func _test_defeat_page() -> void:
	var level: Node = (load("res://scenes/levels/level_02.tscn") as PackedScene).instantiate()
	SaveManager.start_new(1)
	SaveManager.begin_level("level_02", 1)
	add_child(level)
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	await frames(5)
	level.titles.show_defeat("Down!", "Get up.", 1.0)
	check(level.titles._headline == "Down!" and level.titles._title_left == 1.0, "a defeat has a page of its own")
	level.titles.show_title("A name", "", 1.0)
	check(level.titles._headline == "", "which the next title replaces")
	level.queue_free()
	get_tree().paused = false
	await frames(2)


## Menus are opened hundreds of times.
func _test_memory() -> void:
	await _open_main()
	for i: int in 3:
		main._levels.open()
		await frames(2)
		main._levels.close()
	await frames(30)
	var nodes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	for i: int in 12:
		main._levels.open()
		await frames(2)
		main._levels.close()
	await frames(30)
	check(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) == nodes, "opening a page again leaves nothing behind")
	await _close_main()

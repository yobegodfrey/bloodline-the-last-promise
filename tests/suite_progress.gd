extends LevelSuite
## Mastery, upgrades, ratings, notes, level selection and every menu by controller.

const WEAPONS: Array[Resource] = WeaponsMenu.WEAPONS


func run() -> void:
	_test_mastery_data()
	_test_buying()
	_test_persistence()
	_test_rating()
	await _test_mastery_moves()
	await _test_tracker()
	await _test_notes()
	await _test_level_select()
	await _test_weapon_menus()
	await _test_every_menu_by_pad()
	await _test_pause_weapons()
	await _test_touch_editor()
	await _test_settings()


func _fresh() -> void:
	SaveManager.data = SaveManager.TEMPLATE.duplicate(true)
	GameSession.set_difficulty(1)


func _test_mastery_data() -> void:
	check([0, 39, 40, 110, 219, 220, 380, 9999].map(WeaponProgress.get_stage) == [1, 1, 2, 3, 3, 4, 5, 5], "stages start at the right experience")
	for weapon: Resource in WEAPONS:
		var plain: Resource = WeaponProgress.build(weapon, 0, [])
		check(plain.get_damage() == weapon.get_damage() and plain.color == weapon.color, "%s: stage 1 is the original" % weapon.id)
		var before: float = weapon.damage
		var ids: Array = WeaponProgress.get_upgrades(weapon).keys()
		var best: Resource = WeaponProgress.build(weapon, 380, ids)
		check(weapon.damage == before and weapon.mastery_stage == 1, "%s: the resource itself never changes" % weapon.id)
		var gain: float = best.get_damage() / weapon.get_damage()
		check(gain > 1.15 and gain < 1.25, "%s: everything together adds %.0f%% damage, a modest gain" % [weapon.id, (gain - 1.0) * 100.0])
		check(best.color == WeaponProgress.GOLD, "%s: full mastery shows" % weapon.id)
		check(WeaponProgress.get_rewards(weapon).size() == 5 and ids.size() == 3, "%s: five stages and three upgrades" % weapon.id)
		if weapon is MeleeWeaponData:
			check(best.get_time_scale() < weapon.get_time_scale() and best.get_stagger() > weapon.get_stagger(), "%s: faster and heavier" % weapon.id)
		else:
			check(best.reload_time < weapon.reload_time and best.magazine > weapon.magazine and best.spread_degrees < weapon.spread_degrees, "%s: handles better" % weapon.id)


func _test_buying() -> void:
	_fresh()
	var katana: Resource = WEAPONS[0]
	check(not SaveManager.buy_upgrade(katana, "edge"), "no parts, no upgrade")
	SaveManager.data.parts = 45
	check(SaveManager.buy_upgrade(katana, "edge") and SaveManager.data.parts == 5, "an upgrade costs its price")
	SaveManager.data.parts = 500
	check(not SaveManager.buy_upgrade(katana, "edge") and SaveManager.data.parts == 500, "nothing is sold twice")
	check(SaveManager.get_upgrades(&"axe").is_empty(), "other weapons are unaffected")


func _test_persistence() -> void:
	_fresh()
	SaveManager.data.parts = 77
	SaveManager.add_xp(&"rifle", 130)
	SaveManager._get_weapon(&"rifle").upgrades.append("feed")
	SaveManager.collect("level_01_note_2")
	SaveManager.data.run.objectives.append("drums")
	check(SaveManager.complete_level("level_01", 2, 700.0) == 60, "new stars pay parts")
	_fresh()
	check(SaveManager.load_save(), "progress loads again")
	check(SaveManager.data.parts == 137 and SaveManager.get_xp(&"rifle") == 130 and SaveManager.get_upgrades(&"rifle") == ["feed"], "with parts, mastery and upgrades")
	check(SaveManager.data.collectibles == ["level_01_note_2"] and int(SaveManager.data.levels.level_01.stars) == 2, "notes and stars")
	check(SaveManager.complete_level("level_01", 1, 900.0) == 0 and SaveManager.data.levels.level_01.stars == 2 and SaveManager.data.levels.level_01.best_time == 700.0, "a worse replay changes nothing")
	check(SaveManager.complete_level("level_01", 3, 800.0) == 30, "only the new star pays")
	SaveManager.begin_level("level_01", 2)
	check(SaveManager.data.parts == 167 and SaveManager.data.run.objectives.is_empty(), "replaying keeps what was earned")
	SaveManager.start_new(0)
	check(SaveManager.data.parts == 0 and SaveManager.data.weapons.is_empty() and SaveManager.data.levels.is_empty() and SaveManager.data.collectibles.is_empty(), "a new game starts from nothing")
	# A step 7 save has none of the new fields. A damaged one has nonsense in them.
	var file: FileAccess = FileAccess.open(SaveManager.folder.path_join("slot_1.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 1, "difficulty": "hard", "checkpoint": "yard", "run": {"time": 5.0, "damage": 1.0, "defeats": 0, "best_combo": 3}}))
	file.close()
	check(SaveManager.load_save() and SaveManager.data.checkpoint == "yard" and SaveManager.data.parts == 0 and SaveManager.data.run.objectives == [], "older saves still load")
	file = FileAccess.open(SaveManager.folder.path_join("slot_1.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 1, "parts": -9, "collectibles": [1, "a"], "weapons": {"katana": {"xp": -50, "upgrades": ["edge", "cheat", 4]}, "axe": 7, "pistol": {"xp": "lots"}}}))
	file.close()
	check(SaveManager.load_save() and SaveManager.data.parts == 0 and SaveManager.data.collectibles == ["a"], "impossible progress is corrected")
	check(SaveManager.get_xp(&"katana") == 0 and SaveManager.get_upgrades(&"katana") == ["edge"] and not SaveManager.data.weapons.has("axe") and not SaveManager.data.weapons.has("pistol"), "weapon by weapon")


func _test_rating() -> void:
	var level: Dictionary = Campaign.get_level("level_01")
	var clean: Dictionary = {"time": 600.0, "damage": 50.0, "defeats": 0, "best_combo": 20, "objectives": ["drums"]}
	check(Campaign.rate(level, clean) == 3, "a clean run earns three stars")
	var rough: Dictionary = {"time": 5000.0, "damage": 900.0, "defeats": 6, "best_combo": 3, "objectives": []}
	check(Campaign.rate(level, rough) == 1, "finishing always earns one")
	clean.objectives = []
	check(Campaign.rate(level, clean) == 3, "optional objectives are not required for three")
	clean.merge({"damage": 900.0, "defeats": 1}, true)
	check(Campaign.rate(level, clean) == 2, "a mixed run earns two")
	check(Campaign.get_levels().size() == 12, "the campaign lists twelve levels")


func _load_arena() -> Node:
	var arena: Node = (load("res://scenes/gameplay/combat_arena.tscn") as PackedScene).instantiate()
	arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(arena)
	arena.set_attacks(false)
	await frames(2)
	return arena


func _play_moves(combat: PlayerCombat, buttons: Array) -> Array[AttackData]:
	var seen: Array[AttackData] = []
	var record: Callable = func(attack: AttackData) -> void: seen.append(attack)
	combat.swing_started.connect(record)
	for button: JoyButton in buttons:
		var before: int = seen.size()
		await tap_button(button)
		for i: int in 80:
			if seen.size() > before:
				break
			await frames(1)
	for i: int in 200:
		if combat.player.state_machine.current.name == &"Ground":
			break
		await frames(1)
	combat.swing_started.disconnect(record)
	return seen


func _test_mastery_moves() -> void:
	for weapon: Resource in WEAPONS.slice(0, 3):
		for stage: int in [1, 5]:
			_fresh()
			SaveManager.data.weapons = {String(weapon.id): {"xp": WeaponProgress.STAGE_XP[stage - 1], "upgrades": []}}
			SettingsManager.set_value(&"hit_stop", false)
			var arena: Node = await _load_arena()
			var combat: PlayerCombat = arena.player.combat
			combat.loadout.select(weapon.id)
			var built: MeleeWeaponData = combat.loadout.melee
			var seen: Array[AttackData] = await _play_moves(combat, [JOY_BUTTON_Y, JOY_BUTTON_Y, JOY_BUTTON_X])
			check((seen.back() == built.mastery_combo) == (stage >= 2), "%s stage %d: heavy, heavy, light" % [weapon.id, stage])
			var chain: Array = []
			chain.resize(built.light_combo.size())
			chain.fill(JOY_BUTTON_X)
			seen = await _play_moves(combat, chain + [JOY_BUTTON_Y])
			check(seen.back() == (built.mastery_finisher if stage >= 4 else built.combo_finisher), "%s stage %d: the finisher after a full chain" % [weapon.id, stage])
			arena.queue_free()
			await frames(2)


func _open_section(checkpoint: String) -> void:
	SaveManager.data.checkpoint = checkpoint
	SaveManager.save()
	await open_level()
	while level.dialogue.is_playing():
		level.dialogue._can_skip = true
		level.dialogue.skip()
		await frames(2)


func _test_tracker() -> void:
	SaveManager.start_new(1)
	await _open_section("street")
	var combat: PlayerCombat = level.player.combat
	var enemy: Enemy = level.director.spawn(load("res://resources/enemies/street_fighter.tres"), level.player.position + Vector2(110, 0))
	enemy.brain._react_cooldown = INF
	level.director._gap_left = INF
	combat._safe_time = INF
	await tap_button(JOY_BUTTON_X)
	await frames(30)
	check(SaveManager.get_xp(&"katana") == 1, "a hit earns one point, got %d" % SaveManager.get_xp(&"katana"))
	enemy.health.current = 1.0
	enemy.position = level.player.position + Vector2(110, 0)
	await tap_button(JOY_BUTTON_X)
	await frames(30)
	check(SaveManager.get_xp(&"katana") == 7, "a takedown earns five more, got %d" % SaveManager.get_xp(&"katana"))
	check(SaveManager.data.parts == ProgressTracker.PARTS_PER_ENEMY, "and a few parts")
	SaveManager._get_weapon(&"katana").xp = 109
	combat.loadout.rebuild()
	combat.loadout._magazines[&"pistol"] = 5
	var damage: float = combat.loadout.melee.get_damage()
	enemy = level.director.spawn(load("res://resources/enemies/bruiser.tres"), level.player.position + Vector2(110, 0))
	enemy.brain._react_cooldown = INF
	await tap_button(JOY_BUTTON_X)
	await frames(30)
	check(combat.loadout.melee.mastery_stage == 3 and combat.loadout.melee.get_damage() > damage, "a new stage takes effect at once")
	check("Katana mastery 3" in level.hud._notice, "and is announced")
	check(combat.loadout.get_magazine() == 5, "ammunition is untouched")
	await close_level()
	var arena: Node = await _load_arena()
	var before: int = SaveManager.get_xp(&"katana")
	arena.get_node("Actors/Plain").position = arena.player.position + Vector2(110, 0)
	await tap_button(JOY_BUTTON_X)
	await frames(30)
	check(arena.get_node("Actors/Plain").health.current < 160.0 and SaveManager.get_xp(&"katana") == before, "practice earns nothing")
	arena.queue_free()
	await frames(2)


func _test_notes() -> void:
	SaveManager.start_new(1)
	await _open_section("street")
	check(get_tree().get_nodes_in_group(&"notes").size() == 3, "three notes are hidden")
	var note: Node2D = level.get_node("Actors/level_01_note_1")
	level.player.position = note.position + Vector2(0, 60)
	level.camera.snap()
	await frames(3)
	while level.dialogue.is_playing():
		level.dialogue._can_skip = true
		level.dialogue.skip()
		await frames(2)
	level.director.clear()
	await frames(3)
	await tap_key(KEY_E)
	check("level_01_note_1" in SaveManager.data.collectibles and level.dialogue.is_playing(), "a note is collected and read")
	level.dialogue._end()
	await frames(2)
	check(not "notes" in SaveManager.data.run.objectives, "one note is not all of them")
	level.pause()
	check("[  ]  Optional: Find all three" in level.pause_menu._notice.text, "the pause menu lists optional objectives")
	level.pause_menu.close()
	await close_level()
	SaveManager.collect("level_01_note_2")
	SaveManager.collect("level_01_note_3")
	await _open_section("street")
	await frames(2)
	check(get_tree().get_nodes_in_group(&"notes").is_empty() and "notes" in SaveManager.data.run.objectives, "found notes stay found and complete the objective")
	await close_level()


func _test_level_select() -> void:
	SaveManager.start_new(1)
	var menu: LevelSelectMenu = LevelSelectMenu.new()
	add_child(menu)
	var picked: Array = []
	menu.chosen.connect(func(id: String, difficulty: int) -> void: picked.append([id, difficulty]))
	await tap_button(JOY_BUTTON_RIGHT_STICK)
	menu.open()
	check(menu._buttons.size() == 12 and "Not finished" in menu._buttons[0].text, "all twelve levels are listed")
	menu._buttons[1].pressed.emit()
	check(picked.is_empty() and "Finish The Last Night first" in menu._status.text, "a locked level says what opens it")
	await tap_button(JOY_BUTTON_A)
	check("Hard" in menu._difficulty_button.text, "the difficulty can be changed")
	await tap_button(JOY_BUTTON_DPAD_DOWN)
	await tap_button(JOY_BUTTON_A)
	check(picked == [["level_01", 2]], "a level starts on that difficulty")
	SaveManager.complete_level("level_01", 2, 754.0)
	menu.open()
	check("2 of 3 stars" in menu._buttons[0].text and "12:34" in menu._buttons[0].text, "results are shown")
	check(Campaign.is_unlocked(1) and not Campaign.is_unlocked(2), "finishing a level opens only the next")
	menu.queue_free()
	await frames(2)


func _test_weapon_menus() -> void:
	SaveManager.start_new(1)
	SaveManager.data.parts = 100
	var menu: WeaponsMenu = WeaponsMenu.new()
	add_child(menu)
	menu.open()
	check("Carried" in menu._buttons[0].text and not "Carried" in menu._buttons[1].text, "the carried weapon is marked")
	await tap_button(JOY_BUTTON_DPAD_DOWN)
	await tap_button(JOY_BUTTON_A)
	var details: WeaponDetailsMenu = menu._details
	check(details.visible and "Axe" in details._heading.text, "a pad opens the axe")
	await tap_button(JOY_BUTTON_A)
	check(SaveManager.data.loadout.melee == "axe", "carries it")
	await tap_button(JOY_BUTTON_DPAD_DOWN)
	await tap_button(JOY_BUTTON_A)
	check(SaveManager.get_upgrades(&"axe") == ["edge"] and SaveManager.data.parts == 60, "and buys an upgrade")
	await tap_button(JOY_BUTTON_A)
	check(SaveManager.data.parts == 60 and "Already" in details._status.text, "pressing again costs nothing")
	SaveManager.data.parts = 0
	await tap_button(JOY_BUTTON_DPAD_DOWN)
	await tap_button(JOY_BUTTON_A)
	check("Not enough" in details._status.text, "too expensive is explained")
	await tap_button(JOY_BUTTON_B)
	check(not details.visible and menu.visible, "B goes back one screen only")
	check(get_viewport().gui_get_focus_owner() == menu._buttons[1], "to the same weapon")
	check("Carried" in menu._buttons[1].text, "with the list up to date")
	menu.queue_free()
	await frames(2)


func _get_focusable(from: Node) -> Array[Control]:
	var found: Array[Control] = []
	for child: Node in from.get_children():
		if child is Control and child.visible:
			if child.focus_mode == Control.FOCUS_ALL:
				found.append(child)
			found.append_array(_get_focusable(child))
	return found


## Walks down a menu with the D-pad and checks that nothing is left out.
func _crawl(menu: MenuScreen, name_text: String) -> void:
	var expected: Array[Control] = _get_focusable(menu.content)
	var reached: Array[Control] = []
	for i: int in expected.size() + 5:
		var focus: Control = get_viewport().gui_get_focus_owner()
		if focus == null or focus in reached:
			break
		reached.append(focus)
		send_button(JOY_BUTTON_DPAD_DOWN, true)
		await frames(1)
		send_button(JOY_BUTTON_DPAD_DOWN, false)
		await frames(1)
	check(expected.size() > 0 and reached.size() == expected.size(), "%s: a pad reaches %d of %d controls" % [name_text, reached.size(), expected.size()])
	await tap_button(JOY_BUTTON_B)


func _test_every_menu_by_pad() -> void:
	SaveManager.start_new(1)
	SaveManager.data.checkpoint = "market"
	SaveManager.save()
	var main: MenuScreen = (load("res://scenes/main_menu/main_menu.tscn") as PackedScene).instantiate()
	add_child(main)
	await tap_button(JOY_BUTTON_RIGHT_STICK)
	await _crawl(main, "Main menu")
	check(main.visible and not main.has_open_submenu(), "B does nothing on the main menu")
	var screens: Dictionary = {
		"New game": main._new_game, "Level selection": main._levels, "Weapons": main._weapons, "Collection": main._collection,
		"Practice": main._practice, "Credits": main._credits, "Settings": main._controls,
	}
	for title: String in screens:
		for button: Control in _get_focusable(main.content):
			if button is Button and button.text == title:
				button.grab_focus()
		await tap_button(JOY_BUTTON_A)
		check(screens[title].visible, "%s: opens with A" % title)
		await _crawl(screens[title], title)
		check(not screens[title].visible, "%s: closes with B" % title)
		var focus: Control = get_viewport().gui_get_focus_owner()
		check(focus is Button and focus.text == title, "%s: focus returns to its button" % title)
	main._credits.open()
	main._credits._show_notices()
	var text: String = ""
	for label: Control in _get_focusable(main._credits.content):
		text += label.text
	check("Permission is hereby granted" in text and "FreeType" in text, "the licence notices are complete")
	check("open source under the MIT licence" in text, "the credits name the licence of the game")
	main.queue_free()
	await frames(2)

	var results: ResultsMenu = ResultsMenu.new()
	add_child(results)
	results.show_results(Campaign.get_level("level_01"), SaveManager.TEMPLATE.run, 2, 60)
	await _crawl(results, "Results")
	check(not results.visible, "Results: closes with B")
	get_tree().paused = false
	results.queue_free()
	await frames(2)


func _test_pause_weapons() -> void:
	SaveManager.start_new(1)
	SaveManager.data.parts = 40
	await _open_section("market")
	level.pause()
	level.pause_menu.weapons_requested.emit()
	var weapons: WeaponsMenu = null
	for child: Node in level.pause_menu.get_children():
		if child is WeaponsMenu:
			weapons = child
	check(weapons.visible and get_tree().paused, "weapons open from the pause menu")
	weapons._details.show_weapon(WEAPONS[2])
	weapons._details._carry_weapon()
	weapons._details._buy(0)
	check(level.player.combat.loadout.melee.id == &"knives", "changing weapon takes effect in play")
	check(is_equal_approx(level.player.combat.loadout.melee.damage, WEAPONS[2].damage * 1.1), "and so does an upgrade")
	await tap_button(JOY_BUTTON_START)
	check(get_tree().paused and weapons.visible, "Start cannot unpause from inside a sub-menu")
	await tap_button(JOY_BUTTON_B)
	await tap_button(JOY_BUTTON_B)
	check(level.pause_menu.visible and not weapons.visible, "B steps back to the pause menu")
	await _crawl(level.pause_menu, "Pause menu")
	check(not get_tree().paused, "and then to the game")
	await close_level()


func _test_touch_editor() -> void:
	var editor: TouchLayoutMenu = TouchLayoutMenu.new()
	add_child(editor)
	await tap_button(JOY_BUTTON_RIGHT_STICK)
	editor.open()
	await frames(2)
	var preview: TouchControls = editor._preview
	check(preview.visible, "the buttons are shown even with a pad")
	for button: TouchButton in preview.buttons:
		check(preview.is_clear(button), "%s: the default place is free" % button.action)
	var first: TouchButton = preview.buttons[0]
	var before: Vector2 = first.position
	await tap_button(JOY_BUTTON_DPAD_LEFT)
	check(first.position.is_equal_approx(before + Vector2(-10, 0)), "a pad can move a button")
	await tap_button(JOY_BUTTON_A)
	check(editor._selected == 1, "and choose another")
	var fury: TouchButton
	for button: TouchButton in preview.buttons:
		if button.action == &"ghost_fury":
			fury = button
	var start: Vector2 = fury.position
	var target: Vector2 = Vector2(960, start.y)
	send_touch(0, start, true)
	await frames(2)
	send_drag(0, target)
	await frames(2)
	send_touch(0, target, false)
	await frames(2)
	check(fury.position.distance_to(target) < 2.0, "a finger can drag one, now at %s" % fury.position)
	check(not Input.is_action_pressed(&"ghost_fury"), "without triggering it")
	send_touch(0, fury.position, true)
	await frames(2)
	send_drag(0, first.position)
	await frames(2)
	send_touch(0, first.position, false)
	await frames(2)
	check(fury.position.distance_to(target) < 2.0, "a button dropped on another goes back")
	await tap_button(JOY_BUTTON_B)
	check(not editor.visible, "B saves and closes")
	var kept: Vector2 = SettingsManager.touch_layout[&"ghost_fury"]
	SettingsManager.touch_layout = {}
	SettingsManager.load_file()
	check(SettingsManager.touch_layout[&"ghost_fury"].is_equal_approx(kept), "the layout survives a restart")
	var real: TouchControls = TouchControls.new()
	add_child(real)
	for button: TouchButton in real.buttons:
		if button.action == &"ghost_fury":
			check(button.position.distance_to(target) < 2.0, "and the game uses it")
	real.layout(Rect2(0, 0, 900, 500))
	for button: TouchButton in real.buttons:
		check(Rect2(0, 0, 900, 500).has_point(button.position), "%s: stays on even a tiny screen" % button.action)
	SettingsManager.set_touch_layout({"jump": "left", 4: Vector2.ZERO, "dodge": Vector2(INF, 0)})
	check(SettingsManager.touch_layout.is_empty(), "nonsense positions are ignored")
	SettingsManager.reset_values()
	real.queue_free()
	editor.queue_free()
	await frames(2)


func _test_settings() -> void:
	SettingsManager.set_value(&"hud_scale", 9.0)
	check(is_equal_approx(SettingsManager.get_value(&"hud_scale"), 1.2), "HUD size is limited")
	SettingsManager.set_value(&"performance_mode", true)
	SettingsManager.save_file()
	SettingsManager.reset_values()
	check(not SettingsManager.get_value(&"performance_mode"), "quality graphics by default")
	SettingsManager.load_file()
	check(SettingsManager.get_value(&"performance_mode") and is_equal_approx(SettingsManager.get_value(&"hud_scale"), 1.2), "graphics and HUD choices are remembered")
	SettingsManager.reset_values()

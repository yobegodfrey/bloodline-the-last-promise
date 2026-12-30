extends LevelSuite
## Saving, dialogue, audio, menus and the story rules of Level 1.


func run() -> void:
	_test_save_roundtrip()
	_test_damaged_saves()
	_test_save_validation()
	await _test_story_data()
	await _test_audio()
	await _test_opening()
	await _test_checkpoint_resume()
	await _test_chase()
	await _test_defeat()
	await _test_second_finger()
	await _test_boss_gates()
	await _test_title_menu()
	await _test_street_blocks()


func _path(suffix: String = "") -> String:
	return SaveManager.folder.path_join("slot_1.json" + suffix)


func _write(text: String, suffix: String = "") -> void:
	var file: FileAccess = FileAccess.open(_path(suffix), FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _test_save_roundtrip() -> void:
	check(not SaveManager.has_save(), "there is no save at first")
	SaveManager.start_new(2)
	SaveManager.data.checkpoint = "market"
	SaveManager.data.run.damage = 41.5
	SaveManager.data.loadout.ammo = {"rifle": [7, 33]}
	SaveManager.mark_seen("opening")
	check(SaveManager.save(), "saving works")
	SaveManager.data = SaveManager.TEMPLATE.duplicate(true)
	GameSession.set_difficulty(0)
	check(SaveManager.load_save(), "loading works")
	check(SaveManager.data.checkpoint == "market" and SaveManager.data.run.damage == 41.5, "progress comes back")
	check(GameSession.difficulty.level == 2, "so does the difficulty")
	check(SaveManager.has_seen("opening"), "and the scenes already seen")
	check(not FileAccess.file_exists(_path(".tmp")), "no temporary file is left behind")
	SaveManager.start_new(1)
	check(SaveManager.data.checkpoint == "" and SaveManager.has_seen("opening"), "a new game resets progress but remembers scenes")


func _test_damaged_saves() -> void:
	SaveManager.data.checkpoint = "yard"
	SaveManager.save()
	SaveManager.save()
	_write("{\"version\": 1, \"checkpoint\": \"bo")
	check(SaveManager.load_save() and SaveManager.data.checkpoint == "yard", "a cut-off file falls back to the previous save")
	check(not SaveManager.notice.is_empty(), "and the player is told")
	check(FileAccess.file_exists(_path(".damaged")), "the damaged file is kept")
	_write("")
	_write("not json", ".bak")
	check(not SaveManager.load_save() and not SaveManager.notice.is_empty(), "two damaged files are reported, without a crash")
	_write("{\"version\": 99}")
	check(not SaveManager.load_save(), "a save from a newer version is not guessed at")
	_clear_saves()


func _test_save_validation() -> void:
	SaveManager.save()
	_write(JSON.stringify({
		"version": 1, "difficulty": "impossible", "checkpoint": 12, "run": {"time": -5, "damage": "lots"},
		"loadout": {"melee": "spoon", "gauge": 900, "ammo": {"pistol": [999, -4], "rifle": "all"}}, "levels": {"level_01": {"stars": 77.0, "best_time": 3.0}, "x": 3},
		"seen_scenes": ["opening", 5], "extra": true,
	}))
	check(SaveManager.load_save(), "a strange but readable save loads")
	var data: Dictionary = SaveManager.data
	check(data.difficulty == "medium" and data.checkpoint == "", "wrong values become defaults")
	check(data.run.time == 0.0 and data.run.damage == 0.0, "numbers are checked")
	check(data.loadout.gauge == 100.0 and data.levels.level_01.stars == 3, "and limited")
	check(not data.levels.has("x") and data.seen_scenes == ["opening"] and not data.has("extra"), "unknown content is dropped")
	var loadout: WeaponLoadout = (load("res://scenes/player/player.tscn") as PackedScene).instantiate().get_node("Combat/Loadout")
	loadout.melee = loadout.melee_weapons[0]
	loadout.ranged = loadout.ranged_weapons[0]
	loadout.from_data(data.loadout)
	check(loadout.melee.id == &"katana" and loadout.get_magazine() == 12 and loadout.get_reserve() == 0, "impossible weapons and ammunition are corrected")
	loadout.owner.free()
	_clear_saves()


func _test_story_data() -> void:
	var player: DialoguePlayer = DialoguePlayer.new()
	add_child(player)
	player.load_scenes("res://data/dialogue/level_01.json")
	check(player.scenes.size() >= 14, "the story loads")
	var letters: int = 0
	for id: String in player.scenes:
		for line: Dictionary in player.scenes[id]:
			letters += line.text.length()
			check(line.text.length() <= 90, "%s: short enough for a panel" % id)
			if line.has("picture"):
				check(StringName(line.picture) in ComicArt.PICTURES, "%s: picture %s exists" % [id, line.picture])
			if line.has("speaker"):
				check(Cast.NAMES.has(StringName(line.speaker)), "%s: speaker %s exists" % [id, line.speaker])
			if line.has("sound"):
				check(AudioManager.get_sound(StringName(line.sound)) != null, "%s: sound %s exists" % [id, line.sound])
	print("STORY %d letters, about %.1f min to read" % [letters, letters / 5.5 / 170.0])

	SaveManager.data.seen_scenes = []
	player.play("box")
	await frames(3)
	check(get_tree().paused and player.is_playing(), "a scene pauses the game")
	check(player._text.visible_characters < player._text.text.length(), "text is typed out")
	check(not player._skip.visible, "a new scene cannot be skipped")
	await tap_button(JOY_BUTTON_B)
	check(player.is_playing(), "not even with B")
	await frames(10)
	await tap_button(JOY_BUTTON_A)
	check(player._index == 0 and player._is_complete(), "the first press completes the text")
	await tap_button(JOY_BUTTON_A)
	check(player._index == 1, "the second turns the page")
	for i: int in 2:
		await frames(12)
		await tap_key(KEY_ENTER)
		await tap_key(KEY_ENTER)
	check(not player.is_playing() and not get_tree().paused, "the scene ends and play resumes")
	player.play("box")
	await frames(3)
	check(player._skip.visible, "a seen scene can be skipped")
	await tap_button(JOY_BUTTON_B)
	check(not player.is_playing(), "with one button")
	player.play("box")
	await frames(12)
	send_touch(0, Vector2(900, 500), true)
	await frames(3)
	send_touch(0, Vector2(900, 500), false)
	await frames(3)
	check(player._is_complete(), "a tap works like a button")
	# A thumb that stays on the screen must not block the other one.
	player.play("box")
	await frames(12)
	send_touch(1, Vector2(200, 900), true)
	await frames(12)
	var page: int = player._index
	for i: int in 2:
		send_touch(2, Vector2(900, 500), true)
		send_touch(2, Vector2(900, 500), false)
		await frames(12)
	check(player._index > page or not player.is_playing(), "any finger turns the page")
	send_touch(1, Vector2(200, 900), false)
	player.skip()
	await frames(3)
	# The largest text on the narrowest supported screen must stay inside its balloon.
	SettingsManager.set_value(&"subtitle_scale", 1.5)
	for id: String in player.scenes:
		for i: int in player.scenes[id].size():
			player._lines = player.scenes[id]
			player._index = i
			player._text.text = player._line().text
			player._layout()
			player._layout()
			check(player._get_balloon().encloses(Rect2(player._text.position, Vector2(player._text.size.x, player._text.get_line_count() * player._text.get_line_height()))), "%s %d fits at 150%%" % [id, i])
	SettingsManager.set_value(&"subtitle_scale", 1.0)
	player._end()
	player.queue_free()
	await frames(2)


func _test_audio() -> void:
	for id: StringName in [&"home", &"street", &"chase", &"boss", &"sorrow", &"victory"]:
		AudioManager.play_music(id, 1.0)
		var stream: AudioStreamSynchronized = AudioManager._decks[AudioManager._deck].stream
		check(AudioManager.music == id and stream.get_sync_stream(0).get_length() > 5.0, "music %s plays" % id)
		check(stream.stream_count == (3 if id in [&"street", &"boss"] else 1), "music %s has its layers" % id)
		if stream.stream_count == 3:
			check(is_equal_approx(stream.get_sync_stream(0).get_length(), stream.get_sync_stream(1).get_length()) and is_equal_approx(stream.get_sync_stream(0).get_length(), stream.get_sync_stream(2).get_length()), "%s layers stay in step" % id)
	await frames(100)
	check(not AudioManager._decks[1 - AudioManager._deck].playing, "the previous theme fades out completely")
	SettingsManager.set_value(&"music_volume", 0.0)
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), "music can be silenced")
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")), "separately from effects")
	SettingsManager.set_value(&"music_volume", 0.7)
	for script_path: String in ["res://scripts/combat/combat_debug_draw.gd"]:
		check(ResourceLoader.exists(script_path), "scripts load")
	for sound: StringName in [&"alert", &"warning", &"block", &"guard_break", &"enemy_pistol", &"slam", &"roar", &"step", &"pickup", &"checkpoint", &"ui_move", &"ui_accept", &"blip", &"page", &"crash", &"rain", &"tyres"]:
		check(AudioManager.get_sound(sound) != null, "sound %s exists" % sound)


func _finish_talk() -> void:
	for i: int in 200:
		if not level.dialogue.is_playing():
			break
		level.dialogue._can_skip = true
		level.dialogue.skip()
		await frames(2)


func _test_opening() -> void:
	SaveManager.start_new(1)
	await open_level()
	check(level.section == &"home" and level.dialogue.is_playing(), "a new game opens with the story")
	level.pause()
	check(not level.pause_menu.visible, "losing focus during a scene does not stack a menu")
	await _finish_talk()
	var player: Player = level.player
	check(not player.combat.is_armed, "he is unarmed at home")
	await tap_key(KEY_J)
	await tap_key(KEY_Q)
	send_key(KEY_U, true)
	await frames(3)
	check(player.state_machine.current.name == &"Ground", "and cannot fight or aim")
	send_key(KEY_U, false)
	player.position = level.get_node("Actors/DoorUse").position
	await frames(3)
	check(not player.input.can_interact, "the door is not usable yet")
	player.position = Vector2(1560, 730)
	await frames(3)
	await tap_key(KEY_E)
	await frames(3)
	check(level.dialogue.is_playing(), "the photograph is an optional moment")
	await _finish_talk()
	player.position = Vector2(420, 730)
	await frames(3)
	check(level.get_node("Actors/Drawer/Use/Prompt").visible, "things in reach show a prompt")
	# On a phone the Interact button uses things.
	send_touch(0, Vector2(900, 300), true)
	send_touch(0, Vector2(900, 300), false)
	await frames(2)
	for button: TouchButton in level.touch.buttons:
		if button.action == &"interact":
			send_touch(1, button.position, true)
			await frames(3)
			send_touch(1, button.position, false)
	await frames(3)
	check(level.dialogue.is_playing(), "touch can use the drawer")
	check(LevelHud.expand("{attack_heavy}") == "[Heavy]", "hints name the touch buttons")
	await _finish_talk()
	check(level.hud.objective == "Take the candles to Nia", "the objective moves on")
	level.pause()
	check("Take the candles" in level.pause_menu._notice.text, "the pause menu shows the objective")
	level.pause_menu.close()
	await close_level()


func _open_at(checkpoint: String, difficulty: int = 1) -> void:
	SaveManager.start_new(difficulty)
	SaveManager.data.checkpoint = checkpoint
	SaveManager.save()
	await open_level()
	await _finish_talk()


func _test_checkpoint_resume() -> void:
	var starts: Dictionary = {"aftermath": 1000.0, "street": 5500.0, "chase": 9000.0, "market": 24800.0, "yard": 31200.0, "boss": 36000.0}
	for id: String in starts:
		await _open_at(id)
		check(level.section == StringName(id), "%s: resumes there" % id)
		check(absf(level.player.position.x - starts[id]) < 60.0, "%s: at the right place" % id)
		check(level.player.combat.is_armed == (id != "aftermath"), "%s: with the right equipment" % id)
		await close_level()
	await _open_at("nonsense")
	check(level.section == &"home", "an unknown checkpoint starts the level")
	await close_level()
	SaveManager.data.loadout = {"melee": "axe", "ranged": "shotgun", "gauge": 60.0, "ammo": {"shotgun": [2, 9]}}
	SaveManager.data.checkpoint = "market"
	await open_level()
	var combat: PlayerCombat = level.player.combat
	check(combat.loadout.melee.id == &"axe" and combat.loadout.get_magazine() == 2 and combat.loadout.get_reserve() == 9, "weapons and ammunition are restored")
	check(is_equal_approx(combat.fury.gauge, 60.0), "and the Ghost Fury gauge")
	await _finish_talk()
	await close_level()


func _test_chase() -> void:
	await _open_at("chase")
	var chase: Chase = level._chase
	check(chase.is_running, "the chase starts")
	level.player.position = Vector2(12000, 1000)
	level.player.combat._safe_time = 0.0
	var drum: RollingHazard = RollingHazard.new()
	drum.player = level.player
	drum.position = level.player.position + Vector2(200, 0)
	level.get_node("Actors").add_child(drum)
	await frames(50)
	check(drum._has_hit and level.player.combat.health.current < 100.0, "a drum hurts someone standing in its lane")
	level.player.combat.make_safe(0.0)
	level.player.combat._safe_time = 0.0
	var before: float = level.player.combat.health.current
	await frames(30)
	drum = RollingHazard.new()
	drum.player = level.player
	drum.position = level.player.position + Vector2(90, 0)
	level.player.launch(1080.0)
	level.player.state_machine.change_to(&"Jump")
	await frames(6)
	level.get_node("Actors").add_child(drum)
	await frames(28)
	check(not drum._has_hit and level.player.combat.health.current == before, "and can be jumped over")
	# Standing still loses the van.
	_wants_restart = false
	for i: int in 900:
		await get_tree().physics_frame
		level.player.position.y = 690.0
		if _wants_restart:
			break
	check(_wants_restart, "standing still loses the van and restarts the chase")
	SaveManager.load_save()
	check(SaveManager.data.checkpoint == "chase", "from its own checkpoint")
	_wants_restart = false
	await close_level()


func _test_second_finger() -> void:
	await _open_at("street")
	send_touch(0, Vector2(250, 850), true)
	await frames(3)
	level.pause()
	await frames(5)
	var resume: Button = level.pause_menu._find_focusable(level.pause_menu.content)
	send_touch(1, resume.get_global_rect().get_center(), true)
	await frames(2)
	send_touch(1, resume.get_global_rect().get_center(), false)
	send_touch(0, Vector2(250, 850), false)
	await frames(4)
	check(not level.pause_menu.visible and not get_tree().paused, "Resume works with the left thumb still down")
	check(InputManager.fingers.is_empty(), "no finger is remembered after it left")
	await close_level()


func _test_defeat() -> void:
	await _open_at("street")
	var hit: HitData = HitData.new()
	hit.damage = 9999.0
	hit.source = level
	level.player.combat._safe_time = 0.0
	level.player.combat.hurtbox.receive(hit)
	await frames(150)
	check(_wants_restart, "defeat restarts from the checkpoint")
	SaveManager.load_save()
	check(SaveManager.data.run.defeats == 1.0 and SaveManager.data.checkpoint == "street", "and is remembered for the rating")
	_wants_restart = false
	await close_level()


func _test_boss_gates() -> void:
	await _open_at("boss")
	check(level.get_node("Gates/Left").collision_layer == 0, "the gates start open")
	level.player.position = Vector2(37350, 830)
	await frames(4)
	await _finish_talk()
	await frames(4)
	check(level.get_node("Gates/Left").collision_layer == 1, "they close behind him")
	check(AudioManager.music == &"boss" and level.director.enemies.size() == 1, "and the boss fight begins with its own music")
	check(level.director.enemies[0].position.x > 36100 and level.director.enemies[0].position.x < 38700, "inside the arena")
	await close_level()


func _test_title_menu() -> void:
	var scene: PackedScene = load("res://scenes/main_menu/main_menu.tscn")
	_clear_saves()
	var menu: MenuScreen = scene.instantiate()
	add_child(menu)
	check(not menu._continue.visible, "no Continue without a save")
	menu.queue_free()
	await frames(2)
	SaveManager.start_new(1)
	SaveManager.data.checkpoint = "market"
	SaveManager.save()
	menu = scene.instantiate()
	add_child(menu)
	await tap_button(JOY_BUTTON_RIGHT_STICK)
	check(menu._continue.visible and get_viewport().gui_get_focus_owner() == menu._continue, "Continue comes first when there is a save")
	await tap_button(JOY_BUTTON_DPAD_DOWN)
	await tap_button(JOY_BUTTON_A)
	check(menu._new_game.visible and "erases" in menu._new_game._notice.text, "New game warns before erasing progress")
	check(menu._new_game.size == get_viewport().get_visible_rect().size, "and fills the screen, so taps reach it")
	await tap_button(JOY_BUTTON_B)
	check(not menu._new_game.visible and SaveManager.data.checkpoint == "market", "and can be cancelled")
	menu.queue_free()
	await frames(2)


func _test_street_blocks() -> void:
	await _open_at("chase")
	for x: float in [9000.0, 15000.0, 24000.0, 12000.0]:
		level.player.position.x = x
		level.camera.snap()
		await frames(4)
		var drawn: Array = level.get_node("Street").get_children().filter(func(block: StreetArt) -> bool: return block._is_drawn)
		var left: float = INF
		var right: float = -INF
		for block: StreetArt in drawn:
			left = minf(left, block.global_position.x)
			right = maxf(right, block.global_position.x + block.width)
		var middle: float = level.camera.global_position.x
		check(left <= middle - 1250.0 and right >= middle + 1250.0, "street at %d is drawn beyond the widest screen" % int(x))
		check(drawn.size() <= 6, "street at %d keeps only nearby blocks, %d" % [int(x), drawn.size()])
	await close_level()

extends LevelSuite
## Presses everything at random in every section of every level. Nothing may break, whatever the player does.
## The runner fails a suite that causes a script error.

const KEYS: Array[Key] = [KEY_J, KEY_K, KEY_L, KEY_F, KEY_Q, KEY_SPACE, KEY_E, KEY_I, KEY_U, KEY_R, KEY_1, KEY_2, KEY_X, KEY_Z, KEY_4, KEY_C, KEY_A, KEY_D, KEY_W, KEY_S, KEY_ENTER, KEY_ESCAPE, KEY_TAB]
const PRESSES: int = 90

## Changed by hand to try other random presses.
var offset: int = 0


func run() -> void:
	SettingsManager.set_value(&"hit_stop", false)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	for i: int in 12:
		level_id = "level_%02d" % (i + 1)
		rng.seed = 500 + i + offset
		SaveManager.start_new(rng.randi() % 3)
		SaveManager.begin_level(level_id, rng.randi() % 3)
		await open_level()
		var sections: Array[StringName] = level.sections.duplicate()
		await close_level()
		for section: StringName in sections:
			await _mash(section, rng)


func _mash(section: StringName, rng: RandomNumberGenerator) -> void:
	SaveManager.begin_level(level_id, rng.randi() % 3)
	SaveManager.data.checkpoint = String(section)
	SaveManager.save()
	await open_level()
	_wants_restart = false
	var held: Dictionary = {}
	for i: int in PRESSES:
		var key: Key = KEYS[rng.randi() % KEYS.size()]
		held[key] = not held.get(key, false)
		send_key(key, held[key])
		match rng.randi() % 40:
			0:
				level.pause()
			1:
				send_touch(3, Vector2(rng.randf() * 1900.0, rng.randf() * 1000.0), true)
				send_touch(3, Vector2(rng.randf() * 1900.0, rng.randf() * 1000.0), false)
			2:
				InputManager.handle_connection_change(0, false)
			3:
				await tap_button([JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_START].pick_random())
			4:
				level.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
			5:
				level.player.combat.fury.add(100.0)
		await frames(rng.randi_range(1, 6))
		if _wants_restart or not is_instance_valid(level):
			break
	for key: Key in held:
		send_key(key, false)
	await frames(2)
	var player: Player = level.player
	var place: String = "%s %s" % [level_id, section]
	check(player.position.is_finite() and player.position.x >= level._area.x - 60.0 and player.position.x <= level._area.y + 60.0, "%s: he is still in the level" % place)
	check(player.position.y > 600.0 and player.position.y < 1080.0 and player.height >= 0.0, "%s: and on the ground plane" % place)
	check(player.combat.health.current >= 0.0 and player.combat.fury.gauge <= 100.0, "%s: his values make sense" % place)
	check(player.state_machine.current != null and is_equal_approx(Engine.time_scale, 1.0) or Engine.time_scale > 0.0, "%s: time still runs" % place)
	# It may have quit to the menu, or started a game from there.
	await frames(60)
	if get_tree().current_scene != null:
		get_tree().current_scene.queue_free()
		get_tree().current_scene = null
	await close_level()
	check(not get_tree().paused, "%s: leaving it leaves nothing paused" % place)

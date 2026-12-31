class_name LevelSuite
extends TestSuite
## Opens a level the way the game does, including restarts from checkpoints.

const GAME_MINUTES: int = 45
## Gives up when a section takes this long, so a blocked level fails quickly.
const SECTION_MINUTES: int = 12

var level_id: String = "level_01"
var level: Level
var bot: LevelBot
## The run as it was just before the level ended, for the report.
var _run: Dictionary = {}
var _wants_restart: bool = false


func open_level() -> void:
	level = (load(Campaign.get_level(level_id).scene) as PackedScene).instantiate()
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	level.restart_requested.connect(func() -> void: _wants_restart = true)
	add_child(level)
	await frames(2)


func close_level() -> void:
	level.queue_free()
	get_tree().paused = false
	await frames(2)


## Plays from the save to the results screen. Returns what happened.
func play_through(difficulty: int, skill: float, seed_value: int, player_bot: LevelBot = null, keeps_progress: bool = false) -> Dictionary:
	seed(seed_value)
	if not keeps_progress:
		SaveManager.start_new(difficulty)
	if level_id != "level_01" or keeps_progress:
		SaveManager.begin_level(level_id, difficulty)
	await open_level()
	bot = player_bot if player_bot != null else LevelBot.new()
	bot.skill = skill
	add_child(bot)
	_follow()
	var log_entries: Dictionary = {}
	var frame: int = 0
	var restarts: int = 0
	while not level.is_finished and frame < GAME_MINUTES * 3600 and log_entries.get(level.section, 0) < SECTION_MINUTES * 3600:
		await get_tree().physics_frame
		frame += 1
		if not level.is_finished:
			_run = SaveManager.data.run
		log_entries[level.section] = log_entries.get(level.section, 0) + 1
		if _wants_restart:
			_wants_restart = false
			restarts += 1
			bot.release()
			await close_level()
			SaveManager.load_save()
			await open_level()
			_follow()
	if not level.is_finished:
		print("STOPPED at %s, goal %s, state %s, enemies %d, height %.0f, rise %.0f, fighting %s, left %d, away %s, paused %s, speech %s, can use %s, in reach %s" % [level.player.position, level.goal, level.player.state_machine.current.name, level.director.enemies.size(), level.player.height, level.goal_rise, level.is_fighting, level.director.count_left(), level.is_away, get_tree().paused, level.is_reading(), level.player.input.can_interact, level.player._nearby.map(func(item: Interactable) -> String: return "%s of %s at %s" % [item.verb, item.get_parent().name, item.global_position])])
		print("  away %s, visiting %s, in %s, fury %s, step %d" % [level.is_away, level.is_visiting, level.stage.current.get("id", "none"), level.player.combat.fury.gauge, SaveManager.data.run.step])
		for enemy: Enemy in level.director.enemies:
			print("  enemy %s at %s, %s, health %.0f" % [enemy.data.id, enemy.position, Enemy.State.keys()[enemy.state], enemy.health.current])
		print("  can interact %s, nearby %s, fighting %s, area %s, held %s, fingers %s" % [level.player.input.can_interact, level.player._nearby, level.is_fighting, level._area, bot._held.keys().filter(func(key: Key) -> bool: return bot._held[key]), level.touch._owners.keys()])
	# Stopped first, or it would press its keys again in the same moment.
	bot.set_physics_process(false)
	bot.release()
	var times: PackedStringArray = []
	for id: StringName in log_entries:
		times.append("%s %ds" % [id, log_entries[id] / 60])
	print("%s difficulty %d: finished %s after %.1f min, %d restarts, %d scenes, %d damage, tally %s, weapons %s\n  %s" % [
		level_id, difficulty, level.is_finished, frame / 3600.0, restarts, bot.scenes_read, _run.damage, _run.tally, bot.weapons_used.keys(), ", ".join(times),
	])
	return {"finished": level.is_finished, "restarts": restarts, "sections": log_entries.keys(), "minutes": frame / 3600.0}


func check_playthrough(result: Dictionary, name_text: String) -> void:
	check(result.finished, "%s: the level can be finished" % name_text)
	check(result.sections.size() == level.sections.size(), "%s: every section is played" % name_text)
	var record: Dictionary = SaveManager.data.levels.get(level_id, {})
	check(record.get("completed", false) and record.stars >= 1, "%s: completion is recorded" % name_text)
	check(level.results.visible, "%s: results are shown" % name_text)
	bot.queue_free()
	await close_level()


func _follow() -> void:
	bot.level = level
	bot.stage = level
	bot.director = level.director

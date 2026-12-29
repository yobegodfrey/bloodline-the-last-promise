class_name LevelSuite
extends TestSuite
## Opens Level 1 the way the game does, including restarts from checkpoints.

const SCENE: String = "res://scenes/levels/level_01.tscn"
const GAME_MINUTES: int = 30
## Gives up when a section takes this long, so a blocked level fails quickly.
const SECTION_MINUTES: int = 5

var level: Level
var bot: LevelBot
var _wants_restart: bool = false


func open_level() -> void:
	level = (load(SCENE) as PackedScene).instantiate()
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	level.restart_requested.connect(func() -> void: _wants_restart = true)
	add_child(level)
	await frames(2)


func close_level() -> void:
	level.queue_free()
	get_tree().paused = false
	await frames(2)


## Plays from the save to the results screen. Returns what happened.
func play_through(difficulty: int, skill: float, seed_value: int) -> Dictionary:
	seed(seed_value)
	SaveManager.start_new(difficulty)
	await open_level()
	bot = LevelBot.new()
	bot.skill = skill
	add_child(bot)
	_follow()
	var log_entries: Dictionary = {}
	var frame: int = 0
	var restarts: int = 0
	while not level.is_finished and frame < GAME_MINUTES * 3600 and log_entries.get(level.section, 0) < SECTION_MINUTES * 3600:
		await get_tree().physics_frame
		frame += 1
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
		print("STOPPED at %s, goal %s, state %s, enemies %d" % [level.player.position, level.goal, level.player.state_machine.current.name, level.director.enemies.size()])
	bot.release()
	var times: PackedStringArray = []
	for id: StringName in log_entries:
		times.append("%s %ds" % [id, log_entries[id] / 60])
	print("LEVEL difficulty %d: finished %s after %.1f min, %d restarts, %d scenes, weapons %s\n  %s" % [
		difficulty, level.is_finished, frame / 3600.0, restarts, bot.scenes_read, bot.weapons_used.keys(), ", ".join(times),
	])
	return {"finished": level.is_finished, "restarts": restarts, "sections": log_entries.keys(), "minutes": frame / 3600.0}


func check_playthrough(result: Dictionary, name_text: String) -> void:
	check(result.finished, "%s: the level can be finished" % name_text)
	check(result.sections.size() == 7, "%s: all seven sections are played" % name_text)
	var record: Dictionary = SaveManager.data.levels.get("level_01", {})
	check(record.get("completed", false) and record.stars >= 1, "%s: completion is recorded" % name_text)
	check(level.results.visible, "%s: results are shown" % name_text)
	bot.queue_free()
	await close_level()


func _follow() -> void:
	bot.level = level
	bot.stage = level
	bot.director = level.director

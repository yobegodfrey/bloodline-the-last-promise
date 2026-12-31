extends LevelSuite
## The bot plays one section of a level and nothing else, starting from its checkpoint as a player does after a break. Named after
## it: part_02_medium_fish_hall. All sections together are a whole playthrough that can run in parallel.

const SKILLS: Array[float] = [0.7, 0.8, 0.9]
const NAMES: Array[String] = ["easy", "medium", "hard"]
const LONGEST: int = 8 * 3600


func run() -> void:
	var parts: PackedStringArray = suite_name.split("_", true, 3)
	level_id = "level_%s" % parts[1]
	var difficulty: int = NAMES.find(parts[2])
	# "~3" at the end only changes the luck, and "@touch" or "@pad" before it the way of playing.
	var luck: int = int(parts[3].get_slice("~", 1)) if "~" in parts[3] else 0
	var wanted: StringName = StringName(parts[3].get_slice("~", 0).get_slice("@", 0))
	SettingsManager.set_value(&"hit_stop", false)
	seed(7 + difficulty + luck * 31)
	SaveManager.start_new(difficulty)
	SaveManager.begin_level(level_id, difficulty)
	SaveManager.data.checkpoint = String(wanted)
	SaveManager.save()
	if "@touch" in suite_name:
		send_touch(0, Vector2(900, 300), true)
		send_touch(0, Vector2(900, 300), false)
		await frames(3)
	await open_level()
	check(level.section == wanted, "%s: opens there" % suite_name)
	bot = TouchBot.new() if "@touch" in suite_name else (PadBot.new() if "@pad" in suite_name else LevelBot.new())
	bot.skill = SKILLS[difficulty]
	add_child(bot)
	_follow()
	var frame: int = 0
	var fighting: int = 0
	var restarts: int = 0
	while level.section == wanted and not level.is_finished and frame < LONGEST:
		await get_tree().physics_frame
		frame += 1
		fighting += int(level.is_fighting)
		if _wants_restart:
			_wants_restart = false
			restarts += 1
			bot.release()
			await close_level()
			SaveManager.load_save()
			await open_level()
			_follow()
	var is_done: bool = level.section != wanted or level.is_finished
	check(is_done, "%s: can be finished" % suite_name)
	if not is_done:
		print("STOPPED at %s, goal %s rise %.0f, state %s, enemies %d, fighting %s, away %s, visiting %s, area %s, targets %d, height %.0f, in reach %s" % [level.player.position, level.goal, level.goal_rise, level.player.state_machine.current.name, level.director.enemies.size(), level.is_fighting, level.is_away, level.is_visiting, level.get_area(), level.stage.targets.size(), level.player.height, level.player._nearby.map(func(item: Interactable) -> String: return "%s of %s at %s" % [item.verb, item.get_parent().name, item.global_position])])
		for enemy: Enemy in level.director.enemies:
			print("  enemy %s at %s, %s" % [enemy.data.id, enemy.position, Enemy.State.keys()[enemy.state]])
	print("TIME %s %d s, of it fighting %d s, %d restarts, damage %d, defeated %d" % [suite_name, frame / 60, fighting / 60, restarts, SaveManager.data.run.damage, SaveManager.data.run.tally.get("defeated", 0)])
	bot.release()
	bot.queue_free()
	await close_level()

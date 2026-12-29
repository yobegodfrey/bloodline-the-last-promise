extends LevelSuite
## The bot plays one whole level on one difficulty. The runner makes one of these for each combination,
## named after it: level_05_hard.

const SKILLS: Array[float] = [0.7, 0.8, 0.9]
const NAMES: Array[String] = ["easy", "medium", "hard"]


func run() -> void:
	var parts: PackedStringArray = suite_name.split("_")
	var difficulty: int = NAMES.find(parts[2])
	level_id = "level_%s" % parts[1]
	SettingsManager.set_value(&"hit_stop", false)
	await check_playthrough(await play_through(difficulty, SKILLS[difficulty], 1 + difficulty), "%s on %s" % [level_id, parts[2]])

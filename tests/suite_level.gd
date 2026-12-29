extends LevelSuite
## The bot plays one whole level on one difficulty. The runner makes one of these for each combination,
## named after it: level_05_hard, or level_05_medium_pad and level_05_medium_touch for one kind of input only.

const SKILLS: Array[float] = [0.7, 0.8, 0.9]
const NAMES: Array[String] = ["easy", "medium", "hard"]


func run() -> void:
	var parts: PackedStringArray = suite_name.split("_")
	var difficulty: int = NAMES.find(parts[2])
	var input: String = parts[3] if parts.size() > 3 else "keys"
	level_id = "level_%s" % parts[1]
	SettingsManager.set_value(&"hit_stop", false)
	var player_bot: LevelBot = PadBot.new() if input == "pad" else (TouchBot.new() if input == "touch" else LevelBot.new())
	if input == "touch":
		# Touching the screen once makes touch the active device, as on a phone.
		send_touch(0, Vector2(900, 300), true)
		send_touch(0, Vector2(900, 300), false)
		await frames(3)
	elif input == "pad":
		await tap_button(JOY_BUTTON_RIGHT_STICK)
	var kinds: Dictionary = {}
	InputManager.device_changed.connect(func(kind: InputManager.DeviceKind) -> void: kinds[kind] = true)
	await check_playthrough(await play_through(difficulty, SKILLS[difficulty], 1 + difficulty, player_bot), "%s on %s by %s" % [level_id, parts[2], input])
	if input != "keys":
		check(kinds.is_empty(), "%s: no other device was ever needed" % suite_name)

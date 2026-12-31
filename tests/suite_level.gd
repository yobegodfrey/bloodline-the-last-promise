extends LevelSuite
## The bot plays one whole level on one difficulty. The runner makes one of these for each combination,
## named after it: level_05_hard, or level_05_medium_pad, _touch and _mouse for one kind of input only. "arrows" is touch with the two arrows in place of the stick.

const SKILLS: Array[float] = [0.7, 0.8, 0.9]
const NAMES: Array[String] = ["easy", "medium", "hard"]


func run() -> void:
	var parts: PackedStringArray = suite_name.split("_")
	var difficulty: int = NAMES.find(parts[2])
	var input: String = parts[3] if parts.size() > 3 else "keys"
	level_id = "level_%s" % parts[1]
	SettingsManager.set_value(&"hit_stop", false)
	var player_bot: LevelBot = _create_bot(input)
	SettingsManager.set_value(&"touch_arrows", input == "arrows")
	if input in ["touch", "arrows"]:
		# Touching the screen once makes touch the active device, as on a phone.
		send_touch(0, Vector2(900, 300), true)
		send_touch(0, Vector2(900, 300), false)
		await frames(3)
	elif input == "pad":
		await tap_button(JOY_BUTTON_RIGHT_STICK)
	var kinds: Dictionary = {}
	InputManager.device_changed.connect(func(kind: InputManager.DeviceKind) -> void: kinds[kind] = true)
	var result: Dictionary = await play_through(difficulty, SKILLS[difficulty], 1 + difficulty, player_bot)
	if not result.finished and difficulty == 2:
		# Hard depends on luck. The bot may be unlucky once, but not twice.
		print("%s: gave up once, second try with other luck" % suite_name)
		await close_level()
		result = await play_through(difficulty, SKILLS[difficulty], 101)
	await check_playthrough(result, "%s on %s by %s" % [level_id, parts[2], input])
	if input != "keys":
		check(kinds.is_empty(), "%s: no other device was ever needed" % suite_name)


func _create_bot(input: String) -> LevelBot:
	match input:
		"pad":
			return PadBot.new()
		"touch", "arrows":
			return TouchBot.new()
		"mouse":
			return MouseBot.new()
	return LevelBot.new()

extends LevelSuite
## The bot plays all of Level 1 on Medium.


func run() -> void:
	SettingsManager.set_value(&"hit_stop", false)
	await check_playthrough(await play_through(1, 0.85, 2), "Medium")

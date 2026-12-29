extends LevelSuite
## The bot plays all of Level 1 on Hard.


func run() -> void:
	SettingsManager.set_value(&"hit_stop", false)
	await check_playthrough(await play_through(2, 0.92, 3), "Hard")

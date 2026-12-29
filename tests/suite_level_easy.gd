extends LevelSuite
## The bot plays all of Level 1 on Easy.


func run() -> void:
	SettingsManager.set_value(&"hit_stop", false)
	await check_playthrough(await play_through(0, 0.7, 1), "Easy")

extends EncounterSuite
## Whole group fights played by a bot, watching that the crowd stays fair.


func run() -> void:
	await load_arena()
	for id: String in ["street_brawl", "alley_ambush", "elite_crew"]:
		for level: int in 3:
			var result: Dictionary = await play(get_encounter(id), level, 0.85, 11 + level)
			print("GROUP %s level %d: %s" % [id, level, result])
			check(result.seconds > 0.0, "%s, level %d: nobody gets stuck" % [id, level])
			check(result.crowded == 0, "%s, level %d: never too many attackers" % [id, level])
			check(result.shortest >= 0.35, "%s, level %d: warnings stay readable" % [id, level])

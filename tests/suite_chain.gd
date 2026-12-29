extends LevelSuite
## The whole campaign in one save, as a player lives it. Between levels the save is read back from the file, as after
## closing the game.

const SKILLS: Array[float] = [0.8, 0.9, 0.95]


func run() -> void:
	# chain, chain_easy or chain_hard.
	var difficulty: int = 0 if suite_name.ends_with("easy") else (2 if suite_name.ends_with("hard") else 1)
	SettingsManager.set_value(&"hit_stop", false)
	SaveManager.start_new(difficulty)
	var bought: int = 0
	var parts_seen: int = 0
	for i: int in Campaign.get_levels().size():
		level_id = Campaign.get_levels()[i].id
		check(Campaign.is_unlocked(i), "%s is open when its turn comes" % level_id)
		check(i == Campaign.get_levels().size() - 1 or not Campaign.is_unlocked(i + 1), "%s: the one after is still closed" % level_id)
		var result: Dictionary = await play_through(difficulty, SKILLS[difficulty], 40 + i, null, true)
		check(result.finished, "%s is finished" % level_id)
		if not result.finished:
			return
		check(SaveManager.data.levels.size() == i + 1, "%s is on record with the others" % level_id)
		var following: Dictionary = Campaign.get_following(level_id)
		check(following.is_empty() == (i == 11), "%s leads on to the next" % level_id)
		bot.queue_free()
		await close_level()
		parts_seen = maxi(parts_seen, int(SaveManager.data.parts))
		bought += _shop()
		# Closing and opening the game.
		var before: String = JSON.stringify(SaveManager.data)
		SaveManager.data = SaveManager.TEMPLATE.duplicate(true)
		check(SaveManager.load_save() and SaveManager.notice.is_empty(), "%s: the save opens again" % level_id)
		check(JSON.stringify(JSON.parse_string(before)) == JSON.stringify(JSON.parse_string(JSON.stringify(SaveManager.data))), "%s: nothing is lost on the way" % level_id)
		if i < 11:
			check(Campaign.get_continue().get("id", "") == following.id, "%s: Continue leads to %s" % [level_id, following.id])
	check(GameSession.shows_credits, "the campaign ends with the credits")
	GameSession.shows_credits = false
	check(bought >= 3 and parts_seen > 100, "parts add up to upgrades along the way, %d bought" % bought)
	var stages: Array = SaveManager.data.weapons.keys().map(func(id: String) -> int: return WeaponProgress.get_stage(SaveManager.get_xp(StringName(id))))
	check(stages.max() >= 3, "and use leads to mastery, %s" % [stages])
	print("CHAIN stages %s, upgrades %d, stars %s" % [stages, bought, SaveManager.data.levels.values().map(func(entry: Dictionary) -> int: return entry.stars)])


func _shop() -> int:
	var count: int = 0
	var loadout: WeaponLoadout = (load("res://scenes/player/player.tscn") as PackedScene).instantiate().get_node("Combat/Loadout")
	for weapon: Resource in loadout.melee_weapons + loadout.ranged_weapons:
		for id: String in WeaponProgress.get_upgrades(weapon):
			count += int(SaveManager.buy_upgrade(weapon, id))
	loadout.owner.free()
	return count

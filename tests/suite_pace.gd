extends EncounterSuite
## How long ordinary enemies last against the bot, now and with the health they had before 0.18.0. Not part of the full run:
## it measures rather than checks. run_tests.gd -- pace

const BEFORE: Dictionary = {"street_fighter": 112.0, "gunman": 80.0, "knifer": 96.0, "acrobat": 88.0, "assassin": 78.0, "grenadier": 108.0, "rifleman": 104.0, "shield_bearer": 140.0, "warden": 145.0, "elite_fighter": 195.0, "bruiser": 310.0}


func run() -> void:
	await load_arena()
	remove_barrels()
	for level: int in [1, 2]:
		var sums: Array[float] = [0.0, 0.0]
		for id: String in BEFORE:
			var times: Array[float] = [0.0, 0.0]
			for k: int in 2:
				for run_: int in 6:
					seed(run_ * 31 + 7)
					var enemy: Enemy = await place(id, Vector2(260, 0), level)
					if k == 0:
						var scale: float = float(BEFORE[id]) / enemy.data.health
						enemy.health.maximum *= scale
						enemy.health.current *= scale
					player.combat.loadout.select([&"katana", &"axe", &"knives"][run_ % 3])
					director._gap_left = 0.0
					enemy.brain._react_cooldown = 0.0
					var bot: FightBot = FightBot.new()
					bot.stage = arena
					bot.director = director
					add_child(bot)
					var ticks: int = 0
					while is_instance_valid(enemy) and not enemy.health.is_dead() and ticks < 60 * 60:
						await get_tree().physics_frame
						player.combat.health.current = player.combat.health.maximum
						ticks += 1
					times[k] += ticks / 360.0
					bot.set_physics_process(false)
					bot.release()
					bot.queue_free()
					await frames(2)
			print("PACE level %d %s: %.1f s before, %.1f s now, %d%%" % [level, id, times[0], times[1], roundi(100.0 * times[1] / times[0] - 100.0)])
			check(times[1] < 60.0, "%s falls" % id)
			sums[0] += times[0]
			sums[1] += times[1]
		print("PACE level %d together: %d%%" % [level, roundi(100.0 * sums[1] / sums[0] - 100.0)])

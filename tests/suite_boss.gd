extends EncounterSuite
## The Street Enforcer: presentation, phases, and whole fights on every difficulty.

const LEVELS: Array[String] = ["Easy", "Medium", "Hard"]


func run() -> void:
	await load_arena()
	await _test_phases()
	await _test_barrel()
	remove_barrels()
	await _test_slam()
	await _test_charge_crash()
	await _test_fights()


func _test_phases() -> void:
	seed(3)
	GameSession.set_difficulty(1)
	arena.begin(get_encounter("street_enforcer"))
	await frames(2)
	var boss: Boss = director.enemies[0]
	check(boss.state == Enemy.State.SCRIPTED, "the boss gets an introduction")
	check(arena._hud._title == "The Street Enforcer", "with his name on screen")
	check(absf(boss.position.x - player.position.x) < 800.0, "and he is in view")
	check(strike(boss, 50.0) == Hurtbox.Result.IGNORED, "nobody can hurt him during it")
	await frames(140)
	check(boss.state != Enemy.State.SCRIPTED, "then he fights")
	boss.change_state(Enemy.State.ENGAGE)
	strike(boss, 9999.0, 0.0, {"is_fury": true})
	check(is_equal_approx(boss.health.current, boss.health.maximum * 0.5), "even a huge hit cannot skip a phase")
	check(boss.phase_index == 1 and boss.state == Enemy.State.SCRIPTED, "phase two begins")
	check(boss.attack.move == null and not boss.attack.hitbox.is_open, "his attack is cancelled")
	check(boss.get_moves().size() > boss.data.phases[0].moves.size(), "with more moves")
	await frames(110)
	boss.change_state(Enemy.State.ENGAGE)
	strike(boss, 9999.0)
	check(not boss.health.is_dead() and boss.phase_index == 2, "on Medium he makes a last stand")
	await frames(110)
	boss.change_state(Enemy.State.ENGAGE)
	strike(boss, 9999.0)
	check(boss.health.is_dead(), "and he can be beaten")
	await frames(2)
	check(player.state_machine.current.name == &"Victory", "which wins the fight")
	check(Engine.time_scale < 1.0, "with a slow-motion finish")
	await frames(200)
	check(Engine.time_scale == 1.0, "that ends")


func _test_barrel() -> void:
	var boss: Boss = await place("street_enforcer", Vector2(300, 0))
	var barrel: ExplosiveBarrel = arena.get_node("Actors/BarrelA")
	barrel.position = boss.position + Vector2(100, 30)
	boss.change_state(Enemy.State.ENGAGE)
	boss.attack.start(boss.data.phases[1].moves.back())
	await frames(100)
	check(not barrel.visible and boss.health.current < boss.health.maximum, "his slam can set off a barrel beside him")


func _slam(jump_at: float) -> float:
	var boss: Boss = await place("street_enforcer", Vector2(200, 0))
	boss.change_state(Enemy.State.ENGAGE)
	var slam: EnemyMove = boss.data.phases[1].moves.back()
	boss.attack.start(slam)
	while boss.state == Enemy.State.WINDUP:
		if jump_at > 0.0 and boss.attack.warning_time - boss.time <= jump_at:
			send_key(KEY_SPACE, true)
		await get_tree().physics_frame
	send_key(KEY_SPACE, false)
	await frames(10)
	return player.combat.health.maximum - player.combat.health.current


func _test_slam() -> void:
	check(await _slam(0.0) > 0.0, "the ground slam hits someone standing")
	check(await _slam(0.2) == 0.0, "and can be jumped over")


func _test_charge_crash() -> void:
	var boss: Boss = await place("street_enforcer", Vector2(300, 0))
	player.position.x = 200.0
	boss.position = Vector2(520, 820)
	boss.change_state(Enemy.State.ENGAGE)
	boss.attack.start(boss.data.phases[0].moves[2])
	await frames(40)
	player.position.y = 980.0
	for i: int in 130:
		if boss.state == Enemy.State.STAGGER:
			break
		await frames(1)
	check(boss.state == Enemy.State.STAGGER, "baiting his charge into a wall stuns him")


func _test_fights() -> void:
	for level: int in 3:
		for skill: float in [0.5, 0.85]:
			var wins: int = 0
			# On Hard a good player wins about every second fight, so four would say little.
			var fights: int = 12 if level == 2 and skill > 0.8 else 4
			var report: PackedStringArray = []
			for seed_value: int in fights:
				var result: Dictionary = await play(get_encounter("street_enforcer"), level, skill, seed_value)
				wins += int(result.won)
				report.append("%s %.0fs %.0f%%" % ["won" if result.won else "lost", result.seconds, result.health * 100.0])
				check(result.seconds > 0.0, "%s: the fight ends" % LEVELS[level])
				check(result.shortest >= 0.35, "%s: warnings are never shorter than 0.35 s" % LEVELS[level])
			print("BOSS %s, reacts to %.0f%%: %s" % [LEVELS[level], skill * 100.0, ", ".join(report)])
			if skill > 0.8:
				check(wins >= fights / 4, "a good player can beat the boss on %s, %d of %d" % [LEVELS[level], wins, fights])
	var lucky: int = 0
	for seed_value: int in 24:
		lucky += int((await play(get_encounter("street_enforcer"), 1, 0.0, seed_value)).won)
	print("BOSS Medium, never defending: won %d of 24" % lucky)
	# Measured over 192 fights: about one in five is won this way when no barrel stands nearby.
	check(lucky <= 10, "mashing without defending is not enough")

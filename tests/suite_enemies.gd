extends EncounterSuite
## Enemy behaviour, reactions, coordination and difficulty, one rule at a time.

const TYPES: Array[String] = [
	"street_fighter", "gunman", "bruiser", "assassin", "elite_fighter", "shield_bearer", "mini_boss", "street_enforcer",
	"duelist", "knifer", "acrobat", "warden", "breaker", "ringleader",
]


func run() -> void:
	seed(7)
	await load_arena()
	remove_barrels()
	_test_data()
	await _test_patrol_and_detection()
	await _test_every_move()
	await _test_reactions()
	await _test_defence()
	await _test_shield()
	await _test_shots()
	await _test_slots()
	await _test_spacing()
	await _test_waves()
	await _test_difficulty()
	await _test_flow()


func _all_moves(data: EnemyData) -> Array[EnemyMove]:
	var pending: Array[EnemyMove] = data.moves.duplicate()
	pending.append_array(data.specials)
	if data is BossData:
		for phase: BossPhase in data.phases:
			pending.append_array(phase.moves)
	var found: Array[EnemyMove] = []
	while not pending.is_empty():
		var move: EnemyMove = pending.pop_back()
		if move != null and not move in found:
			found.append(move)
			pending.append(move.follow_up)
			pending.append(move.alternate)
	return found


func _test_data() -> void:
	for id: String in TYPES:
		var data: EnemyData = get_enemy(id)
		check(String(data.id) == id and not data.display_name.is_empty(), "%s is named" % id)
		for move: EnemyMove in _all_moves(data):
			check(move.attack.startup >= 0.4, "%s: every attack is announced" % id)
			check(move.damage * 1.5 < 85.0 * 0.5, "%s: no single blow takes half his health, even on Hard" % id)
	var fighter: EnemyData = get_enemy("street_fighter")
	check(get_enemy("bruiser").poise > fighter.poise * 3.0, "bruisers resist stagger")
	check(get_enemy("assassin").run_speed > fighter.run_speed, "assassins are fast")


func _test_patrol_and_detection() -> void:
	var enemy: Enemy = await place("street_fighter", Vector2(900, 0))
	enemy.change_state(Enemy.State.PATROL)
	enemy.facing = 1
	enemy.brain._home = enemy.position
	var seen: Vector2 = Vector2(INF, -INF)
	for i: int in 400:
		await get_tree().physics_frame
		seen = Vector2(minf(seen.x, enemy.position.x), maxf(seen.y, enemy.position.x))
	check(enemy.state == Enemy.State.PATROL and seen.y - seen.x > 250.0, "patrols back and forth, unaware")
	enemy.position = SPOT + Vector2(600, 0)
	enemy.facing = 1
	enemy.brain._patrol_wait = 1.0
	await frames(2)
	check(enemy.state == Enemy.State.PATROL, "does not see behind him")
	enemy.facing = -1
	await frames(2)
	check(enemy.state == Enemy.State.ALERT, "sees the player ahead")
	await frames(40)
	check(enemy.state == Enemy.State.ENGAGE, "then joins the fight")
	enemy.change_state(Enemy.State.PATROL)
	enemy.position = SPOT + Vector2(150, 0)
	enemy.facing = 1
	await frames(2)
	check(enemy.state == Enemy.State.ALERT, "notices someone right behind him")
	enemy.change_state(Enemy.State.PATROL)
	enemy.position = SPOT + Vector2(1200, 0)
	strike(enemy, 1.0)
	check(enemy.state == Enemy.State.ALERT, "being hit wakes him")


## Starts every move of every enemy at its own distance and checks that it warns, connects and ends.
func _test_every_move() -> void:
	for id: String in TYPES:
		for move: EnemyMove in _all_moves(get_enemy(id)):
			var name_text: String = "%s %s" % [id, EnemyMove.Kind.keys()[move.kind]]
			var distance: float = clampf(move.distance.y * 0.8, 90.0, 500.0)
			var enemy: Enemy = await place(id, Vector2(distance, 0), 0)
			enemy.attack.start(move)
			var warned: float = 0.0
			while enemy.state == Enemy.State.WINDUP:
				await get_tree().physics_frame
				warned += 1.0 / 60.0
			check(warned >= move.attack.startup * 1.3 - 0.04, "%s: full warning on Easy" % name_text)
			check(player.combat.health.current == player.combat.health.maximum, "%s: nothing hurts before it ends" % name_text)
			for i: int in 240:
				if enemy.state == Enemy.State.ENGAGE:
					break
				await get_tree().physics_frame
			check(player.combat.health.current < player.combat.health.maximum, "%s: hits someone who stands still" % name_text)
			check(enemy.state == Enemy.State.ENGAGE and not enemy.attack.hitbox.is_open, "%s: ends cleanly" % name_text)
			check(not enemy in director.attackers, "%s: gives its turn back" % name_text)
			if move.kind == EnemyMove.Kind.SHOT:
				check(move.can_parry, "%s: the bullet can be sent back" % name_text)
				continue
			# The same move against someone who rolls through at the last moment.
			enemy = await place(id, Vector2(distance, 0), 0)
			enemy.attack.start(move)
			var travel: float = maxf(distance - move.reach, 0.0) / maxf(move.attack.lunge, 1.0) if move.kind == EnemyMove.Kind.CHARGE else 0.0
			await frames(maxi(int((enemy.attack.warning_time + travel - 0.07) * 60.0), 1))
			player.state_machine.change_to(&"Dodge")
			var is_safe: bool = true
			for i: int in 20:
				await get_tree().physics_frame
				is_safe = is_safe and player.combat.health.current == player.combat.health.maximum
			check(is_safe, "%s: can be dodged" % name_text)


func _test_reactions() -> void:
	var enemy: Enemy = await place("street_fighter")
	strike(enemy, 5.0, 32.0)
	check(enemy.state == Enemy.State.STAGGER, "a katana hit staggers a street fighter")
	await frames(40)
	check(enemy.state == Enemy.State.ENGAGE, "he recovers")
	var before: float = enemy.position.x
	strike(enemy, 5.0, 60.0, {"knocks_down": true, "knockback": Vector2(400, 0)})
	await frames(5)
	check(enemy.state == Enemy.State.KNOCKDOWN and enemy.height > 0.0, "a finisher launches him")
	await frames(28)
	check(enemy.position.x > before + 60.0, "and throws him back")
	check(strike(enemy, 5.0) == Hurtbox.Result.IGNORED, "no hits on the ground")
	await frames(70)
	check(enemy.state == Enemy.State.ENGAGE, "he gets up")
	enemy.attack.start(enemy.data.moves[0])
	await frames(5)
	strike(enemy, 5.0, 32.0)
	check(enemy.attack.move == null and enemy.brain.chosen == null, "stagger cancels his attack and his plan")
	strike(enemy, 500.0)
	check(enemy.state == Enemy.State.DEAD and not enemy in director.enemies, "he dies and leaves the group")
	await frames(130)
	check(not is_instance_valid(enemy), "and is removed")

	enemy = await place("bruiser")
	strike(enemy, 5.0, 32.0)
	check(enemy.state != Enemy.State.STAGGER, "one light hit does not stop a bruiser")
	for i: int in 3:
		strike(enemy, 5.0, 32.0)
	check(enemy.state == Enemy.State.STAGGER, "several do")

	enemy = await place("street_enforcer")
	enemy.change_state(Enemy.State.ENGAGE)
	strike(enemy, 1.0, 200.0)
	check(enemy.state == Enemy.State.STAGGER, "enough force staggers a boss")
	await frames(40)
	strike(enemy, 1.0, 200.0, {"knocks_down": true})
	check(enemy.state != Enemy.State.STAGGER, "but not twice in a row")
	enemy.on_parried()
	check(enemy.state == Enemy.State.STAGGER, "though a parry always works")

	enemy = await place("mini_boss")
	strike(enemy, 5.0, 200.0, {"armour_damage": 20.0})
	check(enemy.state != Enemy.State.STAGGER, "armour prevents stagger")
	strike(enemy, 5.0, 200.0, {"armour_damage": 50.0})
	check(enemy.state == Enemy.State.STAGGER, "until it breaks")


func _test_defence() -> void:
	var enemy: Enemy = await place("assassin")
	var dodges: int = 0
	var blocks: int = 0
	for i: int in 300:
		enemy.brain._react_cooldown = 0.0
		enemy.change_state(Enemy.State.ENGAGE)
		enemy.position = SPOT + Vector2(110, 0)
		enemy.brain.on_player_swing(null)
		dodges += int(enemy.state == Enemy.State.DODGE)
	check(dodges > 95 and dodges < 175, "assassins dodge often but not always (%d of 300)" % dodges)
	enemy.change_state(Enemy.State.DODGE)
	check(strike(enemy, 5.0) == Hurtbox.Result.DODGED, "a dodge avoids damage")
	enemy.change_state(Enemy.State.ENGAGE)
	enemy.position = SPOT + Vector2(-110, 0)
	enemy.brain._react_cooldown = 0.0
	enemy.brain.on_player_swing(null)
	check(enemy.state == Enemy.State.ENGAGE, "nobody reacts to a swing aimed elsewhere")

	enemy = await place("elite_fighter")
	for i: int in 300:
		enemy.brain._react_cooldown = 0.0
		enemy.change_state(Enemy.State.ENGAGE)
		enemy.position = SPOT + Vector2(110, 0)
		enemy.brain.on_player_swing(null)
		blocks += int(enemy.state == Enemy.State.BLOCK)
	check(blocks > 50 and blocks < 135, "elites block sometimes (%d of 300)" % blocks)
	enemy.face_player()
	enemy.change_state(Enemy.State.BLOCK)
	check(strike(enemy, 5.0) == Hurtbox.Result.BLOCKED and enemy.health.current == enemy.health.maximum, "a block stops light hits")
	check(strike(enemy, 5.0, 40.0, {"kind": HitData.Kind.HEAVY}) == Hurtbox.Result.HIT, "a heavy attack breaks it")
	check(enemy.state == Enemy.State.STAGGER, "and leaves him open")
	await frames(45)
	strike(enemy, 5.0, 60.0)
	await frames(10)
	check(enemy.state == Enemy.State.STAGGER, "hits during the opening do not end it early")
	await frames(60)
	check(enemy.state == Enemy.State.ENGAGE, "but it does end")


func _test_shield() -> void:
	var enemy: Enemy = await place("shield_bearer")
	check(strike(enemy, 5.0) == Hurtbox.Result.BLOCKED, "the shield stops light hits")
	check(strike(enemy, 5.0, 0.0, {"kind": HitData.Kind.RANGED}) == Hurtbox.Result.BLOCKED, "and bullets")
	check(strike(enemy, 5.0, 0.0, {"kind": HitData.Kind.EXPLOSIVE}) == Hurtbox.Result.HIT, "but not explosions")
	enemy.change_state(Enemy.State.ENGAGE)
	enemy.facing = 1
	check(strike(enemy, 5.0) == Hurtbox.Result.HIT, "it does not cover his back")
	enemy.change_state(Enemy.State.ENGAGE)
	enemy.face_player()
	enemy.attack.start(enemy.data.moves[0])
	check(strike(enemy, 5.0) == Hurtbox.Result.HIT, "he is open while attacking")
	enemy = await place("shield_bearer")
	var heavy: Dictionary = {"kind": HitData.Kind.HEAVY}
	check(strike(enemy, 5.0, 50.0, heavy) == Hurtbox.Result.BLOCKED, "the first heavy blow is held")
	check(strike(enemy, 5.0, 50.0, heavy) == Hurtbox.Result.HIT and enemy.shield_left <= 0.0, "the second breaks the shield")
	enemy.change_state(Enemy.State.ENGAGE)
	check(strike(enemy, 5.0) == Hurtbox.Result.HIT, "for good")


func _count_bullets() -> int:
	return arena.get_node("Actors").get_children().filter(func(node: Node) -> bool: return node is EnemyProjectile).size()


func _test_shots() -> void:
	var enemy: Enemy = await place("gunman", Vector2(500, 0))
	var shot: EnemyMove = enemy.data.moves[0]
	enemy.attack.start(shot)
	await frames(65)
	check(player.combat.health.current == 100.0 and _count_bullets() == 1, "bullets take time to arrive")
	await tap_key(KEY_SPACE)
	await frames(20)
	check(player.combat.health.current < 100.0 or player.height > 0.0, "a bullet is in play while he jumps")

	enemy = await place("gunman", Vector2(500, 0))
	EnemyProjectile.spawn(enemy, Vector2.LEFT, shot)
	for i: int in 60:
		var bullets: Array = arena.get_node("Actors").get_children().filter(func(node: Node) -> bool: return node is EnemyProjectile)
		if bullets.is_empty() or bullets[0].position.x - player.position.x < 110.0:
			break
		await get_tree().physics_frame
	await tap_key(KEY_F)
	await frames(50)
	check(player.combat.health.current == 100.0, "a bullet can be parried")
	check(enemy.health.current < enemy.health.maximum, "and flies back at the gunman")

	enemy = await place("gunman", Vector2(500, 0))
	var crate: Node2D = arena.get_node("Actors/CrateA")
	var home: Vector2 = crate.position
	crate.position = SPOT + Vector2(250, 0)
	await frames(2)
	EnemyProjectile.spawn(enemy, Vector2.LEFT, shot)
	await frames(50)
	check(player.combat.health.current == 100.0 and _count_bullets() == 0, "crates stop bullets")
	crate.position = home
	await frames(2)


func _test_slots() -> void:
	for level: int in 3:
		var first: Enemy = await place("street_fighter", Vector2(200, 0), level)
		var group: Array[Enemy] = [first]
		for i: int in 4:
			group.append(director.spawn(get_enemy("street_fighter"), SPOT + Vector2(300 + i * 60, i * 20)))
		var granted: int = 0
		for enemy: Enemy in group:
			director._gap_left = 0.0
			granted += int(director.request_slot(enemy))
		check(granted == GameSession.difficulty.melee_slots, "level %d: only %d may attack at once" % [level, granted])
		director._gap_left = 0.0
		var gunman: Enemy = director.spawn(get_enemy("gunman"), SPOT + Vector2(500, 0))
		check(director.request_slot(gunman), "level %d: gunmen have their own slot" % level)
		director.release_slot(first)
		check(not director.request_slot(group.back()), "level %d: attacks are spaced out in time" % level)
		director._gap_left = 0.0
		check(director.request_slot(group.back()), "level %d: a free slot is reused" % level)
		strike(director.attackers[0], 500.0)
		check(director.attackers.all(func(e: Enemy) -> bool: return not e.health.is_dead()), "level %d: the dead free their slot" % level)


func _test_spacing() -> void:
	var gunman: Enemy = await place("gunman", Vector2(150, 0))
	await frames(200)
	check(gunman.position.distance_to(player.position) > 400.0, "gunmen keep their distance")
	player.position.x = 200.0
	gunman.position = Vector2(300, 820)
	await frames(240)
	check(gunman.position.distance_to(player.position) > 400.0, "even near the end of the street")
	var first: Enemy = await place("street_fighter", Vector2(400, 0))
	var second: Enemy = director.spawn(first.data, SPOT + Vector2(420, 5))
	second.wake_up()
	await frames(240)
	check((first.position.x - SPOT.x) * (second.position.x - SPOT.x) < 0.0, "a pair waits on both sides")
	check(first.position.distance_to(second.position) > 80.0, "without standing inside each other")

	var crate: Node2D = arena.get_node("Actors/CrateA")
	var home: Vector2 = crate.position
	crate.position = SPOT + Vector2(550, 0)
	var walker: Enemy = await place("street_fighter", Vector2(900, 0))
	walker.station = Vector2(1, 0)
	await frames(300)
	check(walker.position.x < crate.position.x and walker.is_grounded(), "enemies climb over a crate")
	crate.position = home
	await frames(2)


func _test_waves() -> void:
	GameSession.set_difficulty(1)
	var waves: Array[int] = []
	var record: Callable = func(number: int, _total: int) -> void: waves.append(number)
	var done: Array[bool] = []
	var finish: Callable = func() -> void: done.append(true)
	director.wave_started.connect(record)
	director.finished.connect(finish)
	arena.begin(get_encounter("street_brawl"))
	for x: float in director.enemies.map(func(e: Enemy) -> float: return absf(e.position.x - player.position.x)):
		check(x > 1000.0, "enemies arrive from outside the view")
	for i: int in 3:
		check(waves.size() == i + 1 and not director.enemies.is_empty(), "wave %d arrives" % (i + 1))
		for enemy: Enemy in director.enemies.duplicate():
			strike(enemy, 9999.0)
		await frames(80)
	check(done.size() == 1 and not director.is_running(), "the encounter finishes once")
	check(player.state_machine.current.name == &"Victory", "Mabullet celebrates")
	director.wave_started.disconnect(record)
	director.finished.disconnect(finish)
	await frames(90)
	check(arena.select.visible and get_tree().paused, "and the menu returns")


func _test_difficulty() -> void:
	var levels: Array[DifficultyData] = GameSession.DIFFICULTIES
	check(levels.map(func(d: DifficultyData) -> float: return d.enemy_damage) == [0.65, 1.0, 1.5], "enemy damage follows the GDD")
	check(levels.map(func(d: DifficultyData) -> float: return d.player_health) == [1.25, 1.0, 0.85], "player health follows the GDD")
	var warnings: Array[float] = []
	var health: Array[float] = []
	var counts: Array[int] = []
	for level: int in 3:
		var enemy: Enemy = await place("street_fighter", Vector2(110, 0), level)
		health.append(enemy.health.maximum)
		check(is_equal_approx(player.combat.health.maximum, 100.0 * levels[level].player_health), "level %d: player health applied" % level)
		var move: EnemyMove = enemy.data.moves[1]
		enemy.attack.start(move)
		warnings.append(enemy.attack.warning_time)
		while enemy.state != Enemy.State.RECOVER and enemy.attack.strikes == 1:
			await get_tree().physics_frame
		var expected: float = move.damage * levels[level].enemy_damage
		check(is_equal_approx(player.combat.health.maximum - player.combat.health.current, expected), "level %d: damage is %.1f" % [level, expected])
		director.start(get_encounter("elite_crew"))
		director._wave = 2
		director.clear()
		director._encounter = get_encounter("elite_crew")
		director._wave = 2
		director._start_wave()
		counts.append(director.enemies.size())
	check(warnings[0] > warnings[1] and warnings[1] > warnings[2], "warnings shorten with difficulty")
	check(health[0] < health[1] and health[1] < health[2], "enemies withstand more on harder levels, %s" % [health])
	check(counts == [1, 1, 2], "Hard adds an elite to the last wave")
	GameSession.set_difficulty(1)


func _test_flow() -> void:
	arena.begin(get_encounter("street_brawl"))
	await frames(5)
	arena.pause()
	check(arena.pause_menu.visible, "a fight can be paused")
	arena.pause_menu.close()
	arena.open_select("")
	arena.pause()
	check(not arena.pause_menu.visible, "losing focus does not stack a pause menu on the fight menu")
	arena.begin(get_encounter("street_brawl"))
	var hit: HitData = HitData.new()
	hit.damage = 9999.0
	hit.source = player
	player.combat._safe_time = 0.0
	player.combat.hurtbox.receive(hit)
	await frames(170)
	check(arena.select.visible and "defeated" in arena.select._result.text, "defeat returns to the menu")
	arena.begin(get_encounter("street_brawl"))
	await frames(2)
	check(not player.combat.health.is_dead() and director.enemies.size() == 2, "and a retry starts fresh")
	arena.open_select("")
	send_button(JOY_BUTTON_DPAD_DOWN, true)
	await frames(2)
	send_button(JOY_BUTTON_DPAD_DOWN, false)
	await frames(2)
	check(get_viewport().gui_get_focus_owner() is Button, "a pad can use the fight menu")

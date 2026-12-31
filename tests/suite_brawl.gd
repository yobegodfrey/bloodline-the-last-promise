extends EncounterSuite
## The brawl itself: long chains, directions, launching, juggling, knockdowns, finishers, blood, bullets and ledges.

const BLADES: Array[StringName] = [&"katana", &"axe", &"knives", &"fists"]
const GUNS: Array[StringName] = [&"pistol", &"rifle", &"shotgun"]

var _swings: Array[AttackData] = []


func run() -> void:
	await load_arena()
	remove_barrels()
	player.combat.swing_started.connect(func(attack: AttackData) -> void: _swings.append(attack))
	_test_moves()
	for id: StringName in BLADES:
		await _test_long_chain(id)
		await _test_directions(id)
		await _test_air(id)
	await _test_uppercut()
	await _test_uppercut_with_company()
	await _test_launch_after_switching()
	await _test_who_can_fly()
	await _test_juggle_limit()
	await _test_knockdowns()
	await _test_flinching()
	for id: StringName in BLADES + GUNS:
		await _test_finisher(id)
	await _test_finisher_rules()
	await _test_nobody_gets_stuck()
	await _test_barrel()
	await _test_blood()
	await _test_bullets()
	arena.queue_free()
	await frames(2)
	await _test_terrain()


func _press(key: Key, held: Key = KEY_NONE) -> void:
	if held != KEY_NONE:
		send_key(held, true)
		await frames(2)
	await tap_key(key)
	if held != KEY_NONE:
		send_key(held, false)


func _wait_until(condition: Callable, limit: int = 240) -> bool:
	for i: int in limit:
		if condition.call():
			return true
		await frames(1)
	return false


func _stand() -> bool:
	return await _wait_until(func() -> bool: return player.state_machine.is_in(&"Ground"))


## An enemy who does nothing by himself.
func _dummy(id: String, distance: float = 110.0, health: float = 0.0) -> Enemy:
	var enemy: Enemy = await place(id, Vector2(distance, 0))
	enemy.brain._cooldown = INF
	player.combat._safe_time = INF
	if health > 0.0:
		enemy.health.maximum = health
		enemy.health.current = health
	_swings.clear()
	return enemy


## Every blade has its own full set, and no two attacks of one blade look the same by accident.
func _test_moves() -> void:
	var owners: Dictionary = {}
	for id: StringName in BLADES:
		player.combat.loadout.select(id)
		var weapon: MeleeWeaponData = player.combat.loadout.melee
		var special: Array = weapon.enders + weapon.air_combo + weapon.combo_extensions + [weapon.launcher, weapon.low_attack, weapon.ground_attack, weapon.back_attack, weapon.air_heavy]
		check(weapon.light_combo.size() >= 4 and weapon.combo_extensions.size() >= 2 and weapon.enders.size() >= 2 and weapon.air_combo.size() >= 2, "%s has long chains" % id)
		for attack: AttackData in special + weapon.light_combo + weapon.heavy_combo + [weapon.combo_finisher]:
			check(attack != null and SwingArt.has_move(attack.animation), "%s: %s can be drawn" % [id, attack.animation])
			check(attack.get_duration() * weapon.get_time_scale() < 1.05, "%s: %s does not lock him for long" % [id, attack.animation])
		for attack: AttackData in [weapon.launcher, weapon.air_heavy, weapon.low_attack, weapon.ground_attack, weapon.back_attack] + weapon.enders:
			check(not owners.has(attack.animation), "%s: %s belongs to this blade alone" % [id, attack.animation])
			owners[attack.animation] = id
	for weapon: StringName in BLADES + GUNS:
		check(FinisherLibrary.MOVES.has(weapon), "%s has a finisher" % weapon)
		var move: Dictionary = FinisherLibrary.MOVES[weapon]
		check(move.seconds >= 0.9 and move.seconds <= 1.5, "%s: its finisher is short" % weapon)
		check(move.beats.back()[0] < 0.8, "%s: and leaves time to recover" % weapon)
		for beat: Array in move.beats:
			check(AudioManager.get_sound(beat[1]) != null, "%s: %s can be heard" % [weapon, beat[1]])
	var last_sounds: Dictionary = {}
	for weapon: StringName in FinisherLibrary.MOVES:
		last_sounds[FinisherLibrary.MOVES[weapon].beats.back()[1]] = true
	check(last_sounds.size() == FinisherLibrary.MOVES.size(), "every finisher ends in a sound of its own")


## The chain grows while the combo is hot, and the number of light hits decides the ender.
func _test_long_chain(id: StringName) -> void:
	player.combat.loadout.select(id)
	var weapon: MeleeWeaponData = player.combat.loadout.melee
	for heat: int in [0, ComboCounter.TIERS[0]]:
		await _dummy("street_enforcer", 100.0, 90000.0)
		player.combat.combo.count = heat
		player.combat.combo._time_left = 99.0
		for i: int in 90:
			await _press(KEY_J)
			if not player.state_machine.is_in(&"Attack"):
				break
		var wanted: Array = weapon.light_combo + (weapon.combo_extensions if heat > 0 else [])
		check(_swings.slice(0, wanted.size()) == wanted, "%s: %d light attacks in one chain at %d hits, got %d" % [id, wanted.size(), heat, _swings.size()])
		await _stand()
	var enders: Dictionary = {2: weapon.combo_finisher, 3: weapon.enders[0], 4: weapon.enders[1]}
	for lights: int in enders:
		await _dummy("street_enforcer", 100.0, 90000.0)
		for i: int in lights + 1:
			var before: int = _swings.size()
			await _press(KEY_J if i < lights else KEY_K)
			await _wait_until(func() -> bool: return _swings.size() > before, 90)
		check(_swings.back() == enders[lights], "%s: %d lights and a heavy end in %s" % [id, lights, enders[lights].animation])
		await _stand()


func _test_directions(id: StringName) -> void:
	player.combat.loadout.select(id)
	var weapon: MeleeWeaponData = player.combat.loadout.melee
	await _dummy("street_fighter", 110.0, 900.0)
	await _press(KEY_J, KEY_S)
	await _stand()
	check(_swings == [weapon.low_attack], "%s: down and light strikes low" % id)
	await _dummy("street_fighter", -110.0, 900.0)
	await _press(KEY_J)
	await _stand()
	check(_swings == [weapon.back_attack] and player.facing == -1, "%s: someone behind him is answered" % id)
	var enemy: Enemy = await _dummy("street_fighter", 110.0, 900.0)
	enemy.change_state(Enemy.State.KNOCKDOWN)
	await _press(KEY_J)
	await _wait_until(func() -> bool: return not _swings.is_empty(), 60)
	await frames(8)
	check(_swings.front() == weapon.ground_attack and enemy.health.current < 900.0, "%s: someone on the ground is struck there" % id)
	await _stand()


## Up and heavy, then light until the chain ends, then heavy: launch, juggle, slam.
func _test_air(id: StringName) -> void:
	player.combat.loadout.select(id)
	var weapon: MeleeWeaponData = player.combat.loadout.melee
	var enemy: Enemy = await _dummy("street_fighter", 110.0, 900.0)
	await _press(KEY_K, KEY_W)
	check(await _wait_until(func() -> bool: return enemy.state == Enemy.State.LAUNCHED, 60), "%s: up and heavy launches" % id)
	check(_swings == [weapon.launcher], "%s: with its own launcher" % id)
	var peak: float = 0.0
	var hits: int = 0
	var last: float = enemy.health.current
	for i: int in 160:
		if player.combat.air_steps < weapon.air_combo.size():
			send_key(KEY_J, i % 4 < 2)
		peak = maxf(peak, enemy.height)
		if enemy.health.current < last:
			hits += 1
			last = enemy.health.current
		if player.is_airborne() and player.combat.air_steps >= weapon.air_combo.size() and player.state_machine.current.attack in weapon.air_combo and player.state_machine.current._finished_active:
			break
		await frames(1)
	send_key(KEY_J, false)
	check(player.is_airborne() and hits >= 2, "%s: light follows him up, %d hits in the air" % [id, hits])
	check(peak > 150.0 and peak < 620.0, "%s: he flies high, but stays in view, %.0f" % [id, peak])
	check(enemy.state == Enemy.State.LAUNCHED and not enemy.is_grounded(), "%s: the hits hold him up" % id)
	var before: float = enemy.health.current
	await _press(KEY_K)
	check(await _wait_until(func() -> bool: return enemy._is_slammed, 60), "%s: heavy in the air slams him down" % id)
	check(await _wait_until(func() -> bool: return enemy.state == Enemy.State.KNOCKDOWN, 90), "%s: and he stays down" % id)
	check(enemy.health.current < before - 14.0, "%s: which hurts" % id)
	check(await _stand() and player.height == 0.0, "%s: Mabullet lands" % id)


## The knives launch with a rising strike: down first, then up, and he flies in the tick the knife arrives.
func _test_uppercut() -> void:
	player.combat.loadout.select(&"knives")
	var weapon: MeleeWeaponData = player.combat.loadout.melee
	var impact: float = weapon.launcher.startup / weapon.launcher.get_duration()
	for side: int in [1, -1]:
		var enemy: Enemy = await _dummy("street_fighter", 110.0 * side, 900.0)
		player.facing = side
		await _press(KEY_K, KEY_W)
		var lowest: float = -INF
		var hand_at_impact: float = 0.0
		var highest: float = INF
		var flew_at: float = -1.0
		var spun: float = 0.0
		var loose: float = 0.0
		var start: float = enemy.position.x
		while player.state_machine.is_in(&"Attack"):
			await frames(1)
			var visual: PlayerVisual = player.visual
			if visual.animation != &"n_rise":
				break
			var pose: PackedFloat32Array = visual._pose
			var share: float = visual._time / visual._duration
			var hand: float = FigureArt.get_hand(pose).y + pose[Pose.ROOT_Y]
			spun = maxf(spun, absf(pose[Pose.ROOT]))
			loose = maxf(loose, absf(wrapf(PI * 0.5 - pose[Pose.ARM_F] - pose[Pose.ELBOW_F] - pose[Pose.WEAPON], -PI, PI)))
			if flew_at < 0.0:
				lowest = maxf(lowest, hand)
				if enemy.state == Enemy.State.LAUNCHED:
					flew_at = share
					hand_at_impact = hand
			highest = minf(highest, hand)
		check(player.facing == side, "uppercut %d: he keeps facing him" % side)
		check(spun < 0.01, "uppercut %d: no spin, %.2f" % [side, spun])
		check(loose < 0.6, "uppercut %d: the knife stays in line with the hand, %.2f" % [side, loose])
		check(absf(flew_at - impact) < 0.08, "uppercut %d: he flies when the knife arrives, %.2f and %.2f" % [side, flew_at, impact])
		check(lowest > hand_at_impact + 20.0 and highest < hand_at_impact - 50.0, "uppercut %d: from low, through him, to overhead, %.0f %.0f %.0f" % [side, lowest, hand_at_impact, highest])
		await _wait_until(func() -> bool: return enemy._vertical_speed <= 0.0, 90)
		check(enemy.height > 250.0, "uppercut %d: he is thrown high, %.0f" % [side, enemy.height])
		check(absf(enemy.position.x - start) < 60.0, "uppercut %d: and nearly straight up, %.0f" % [side, enemy.position.x - start])
		await _stand()


func _test_uppercut_with_company() -> void:
	player.combat.loadout.select(&"knives")
	var first: Enemy = await _dummy("street_fighter", 95.0, 900.0)
	var second: Enemy = director.spawn(get_enemy("street_fighter"), player.position + Vector2(125.0, 0.0))
	second.is_aware = true
	second.brain._cooldown = INF
	second.health.maximum = 900.0
	second.health.current = 900.0
	await _press(KEY_K, KEY_W)
	check(await _wait_until(func() -> bool: return first.state == Enemy.State.LAUNCHED and second.state == Enemy.State.LAUNCHED, 40), "one uppercut lifts everyone it reaches")
	await _stand()


## Whatever is in his hand decides the launcher, also right after a change and right out of a roll.
func _test_launch_after_switching() -> void:
	var loadout: WeaponLoadout = player.combat.loadout
	loadout.select(&"katana")
	for i: int in 4:
		await _dummy("street_fighter", 110.0, 900.0)
		loadout.cycle_melee()
		await _press(KEY_K, KEY_W)
		await _wait_until(func() -> bool: return not _swings.is_empty(), 60)
		check(_swings == [loadout.melee.launcher], "after changing to %s: its own launcher" % loadout.melee.id)
		check((player.visual.animation == &"n_rise") == (loadout.melee.id == &"knives"), "only the knives have the uppercut, not %s" % loadout.melee.id)
		await _stand()
	loadout.select(&"knives")
	await _dummy("street_fighter", 420.0, 900.0)
	send_key(KEY_L, true)
	await frames(3)
	send_key(KEY_L, false)
	send_key(KEY_W, true)
	await tap_key(KEY_K)
	await _wait_until(func() -> bool: return not _swings.is_empty(), 60)
	send_key(KEY_W, false)
	check(_swings == [loadout.melee.launcher], "up and heavy during a roll becomes the uppercut")
	await _stand()


func _test_who_can_fly() -> void:
	player.combat.loadout.select(&"knives")
	var hit: Dictionary = {"launch": 1100.0, "kind": HitData.Kind.HEAVY, "knockback": Vector2(200, 0)}
	var bruiser: Enemy = await _dummy("bruiser")
	strike(bruiser, 5.0, 50.0, hit)
	check(bruiser.state != Enemy.State.LAUNCHED, "a heavy man stays on the ground")
	bruiser.stagger()
	strike(bruiser, 5.0, 50.0, hit)
	check(bruiser.state == Enemy.State.LAUNCHED, "unless he is off balance")
	var boss: Enemy = await _dummy("street_enforcer")
	boss.stagger()
	strike(boss, 5.0, 500.0, hit)
	check(boss.state != Enemy.State.LAUNCHED, "bosses never fly")
	var bearer: Enemy = await _dummy("shield_bearer")
	strike(bearer, 5.0, 60.0, hit)
	check(bearer.state != Enemy.State.LAUNCHED, "nor does anyone behind a shield")


func _test_juggle_limit() -> void:
	var enemy: Enemy = await _dummy("street_fighter", 110.0, 9000.0)
	strike(enemy, 5.0, 60.0, {"launch": 1100.0, "kind": HitData.Kind.HEAVY})
	var ticks: int = 0
	while enemy.state == Enemy.State.LAUNCHED and ticks < 900:
		# Someone who never misses, ten times a second.
		if ticks % 6 == 0:
			strike(enemy, 1.0, 20.0, {"knockback": Vector2(90, 0)})
		ticks += 1
		await frames(1)
	check(ticks < 60 * 5, "nobody can be kept in the air for ever, %.1f s" % (ticks / 60.0))
	check(enemy.state == Enemy.State.KNOCKDOWN, "he comes down in the end")
	check(await _wait_until(func() -> bool: return enemy.state == Enemy.State.ENGAGE, 200), "and gets up again")


func _test_knockdowns() -> void:
	var blow: Dictionary = {"knocks_down": true, "kind": HitData.Kind.HEAVY, "knockback": Vector2(400, 0)}
	for id: String in ["street_fighter", "bruiser"]:
		var enemy: Enemy = await _dummy(id, 110.0, 90000.0)
		var falls: int = 0
		var was_down: bool = false
		for i: int in 60 * 20:
			if i % 20 == 0:
				strike(enemy, 1.0, 90.0, blow)
			var is_down: bool = enemy.state == Enemy.State.KNOCKDOWN
			falls += int(is_down and not was_down)
			was_down = is_down
			await get_tree().physics_frame
		check(falls >= 2 and falls <= 6, "%s: constant heavy blows fell him %d times in 20 s" % [id, falls])
	var light: Enemy = await _dummy("street_fighter")
	strike(light, 1.0, 90.0, blow)
	await frames(6)
	var low: float = light.height
	light = await _dummy("street_fighter")
	strike(light, 1.0, 90.0, blow.merged({"knockback": Vector2(780, 0)}, true))
	await frames(6)
	check(light.height > low, "a harder blow throws him higher")


## One button is not enough: after a few quick blows he fights back. A heavy one still moves him.
func _test_flinching() -> void:
	var enemy: Enemy = await _dummy("street_fighter", 110.0, 9000.0)
	for i: int in GameSession.difficulty.flinches + 1:
		strike(enemy, 5.0, 40.0)
	check(enemy.state == Enemy.State.ENGAGE, "he shakes off the fifth quick blow")
	strike(enemy, 5.0, 40.0)
	check(enemy.state == Enemy.State.ENGAGE, "and the next")
	strike(enemy, 5.0, 60.0, {"kind": HitData.Kind.HEAVY})
	check(enemy.state == Enemy.State.STAGGER, "but not a heavy one")
	enemy = await _dummy("street_fighter")
	strike(enemy, enemy.health.maximum * 0.82, 1.0)
	check(enemy.is_finishable(), "someone nearly beaten reels and can be finished")
	check(await _wait_until(func() -> bool: return not enemy.is_finishable(), 120), "but only for a moment")


func _test_finisher(id: StringName) -> void:
	player.combat.loadout.select(id)
	player.combat.loadout.refill()
	var is_gun: bool = id in GUNS
	for is_lying: bool in [false, true]:
		var enemy: Enemy = await _dummy("street_fighter", 130.0)
		player.combat.health.current = 50.0
		enemy.health.current = 20.0
		if is_lying:
			enemy.change_state(Enemy.State.KNOCKDOWN)
		else:
			enemy.stagger(1.4)
		await frames(2)
		var rounds: int = player.combat.loadout.get_magazine()
		await _press(KEY_I if is_gun else KEY_K)
		var how: String = "%s, %s" % [id, "lying" if is_lying else "standing"]
		check(player.state_machine.is_in(&"Execute") and enemy.state == Enemy.State.EXECUTED, "%s: the finisher begins" % how)
		check(strike(enemy, 5.0) == Hurtbox.Result.IGNORED, "%s: nobody else interferes" % how)
		var together: bool = true
		var is_first: bool = true
		while is_instance_valid(enemy) and enemy.state == Enemy.State.EXECUTED:
			together = together and absf(enemy.position.x - player.position.x) < 175.0 and (is_first or player.combat.health.current == 50.0)
			await frames(1)
		check(together, "%s: both stay together" % how)
		check(enemy.state == Enemy.State.DEAD and enemy.last_hit.is_execution and enemy.last_hit.weapon == id, "%s: it kills" % how)
		check(player.combat.health.current > 50.0, "%s: and gives some health back" % how)
		check(not is_gun or player.combat.loadout.get_magazine() == rounds - 1, "%s: a gun uses a round" % how)
		check(await _wait_until(func() -> bool: return player.state_machine.is_in(&"Ground"), 90), "%s: he is free again" % how)


func _test_finisher_rules() -> void:
	player.combat.loadout.select(&"katana")
	var enemy: Enemy = await _dummy("street_fighter", 130.0)
	enemy.stagger(1.4)
	await _press(KEY_K)
	check(not player.state_machine.is_in(&"Execute"), "a healthy man cannot be finished")
	await _stand()
	enemy = await _dummy("street_fighter", 700.0)
	enemy.health.current = 10.0
	enemy.stagger(1.4)
	await _press(KEY_K)
	check(not player.state_machine.is_in(&"Execute"), "nor one far away")
	await _stand()
	var boss: Enemy = await _dummy("street_enforcer", 130.0)
	boss.health.current = 10.0
	boss.stagger(1.4)
	check(not boss.is_finishable(), "bosses fall in their own way")
	enemy = await _dummy("street_fighter", 130.0)
	enemy.health.current = 10.0
	enemy.stagger(1.4)
	await frames(2)
	await _press(KEY_K)
	player.combat.last_hit = HitData.new()
	player.state_machine.change_to(&"Hurt")
	check(enemy.state == Enemy.State.STAGGER, "an interrupted finisher lets go")
	await _stand()
	# Beside a wall both have to fit.
	enemy = await _dummy("street_fighter", 130.0)
	player.position.x = 3680.0
	enemy.position.x = 3780.0
	enemy.health.current = 10.0
	enemy.stagger(1.4)
	await frames(2)
	await _press(KEY_K)
	await _stand()
	check(player.position.x < 3830.0 and player.position.y == Ledge.PLANE_Y, "a finisher never carries him through a wall")


## Random blows of every kind. Whatever happens, everybody ends up fighting or dead.
func _test_nobody_gets_stuck() -> void:
	seed(77)
	for id: String in ["street_fighter", "bruiser", "assassin", "shield_bearer", "elite_fighter", "gunman", "heavy_gunner"]:
		var enemy: Enemy = await _dummy(id, 200.0, 90000.0)
		var on_line: bool = true
		for i: int in 60 * 12:
			if randf() < 0.09:
				strike(enemy, 1.0, [10.0, 40.0, 120.0].pick_random(), {
					"kind": [HitData.Kind.LIGHT, HitData.Kind.HEAVY, HitData.Kind.RANGED, HitData.Kind.EXPLOSIVE].pick_random(), "knocks_down": randf() < 0.3, "launch": 1100.0 if randf() < 0.2 else 0.0,
					"slams": randf() < 0.15, "hits_downed": randf() < 0.3, "knockback": Vector2(randf_range(-600, 600), 0),
				})
			on_line = on_line and enemy.position.y == Ledge.PLANE_Y and enemy.height >= 0.0 and enemy.height < 900.0
			await get_tree().physics_frame
		check(on_line, "%s: stays on the line" % id)
		check(await _wait_until(func() -> bool: return enemy.state == Enemy.State.ENGAGE and enemy.is_grounded(), 300), "%s: recovers from anything, %s" % [id, Enemy.State.keys()[enemy.state]])


## Barrels stand where people fight, so only a deliberate blow may light one.
func _test_barrel() -> void:
	var barrel: ExplosiveBarrel = (load("res://scenes/gameplay/explosive_barrel.tscn") as PackedScene).instantiate()
	barrel.position = Vector2(SPOT.x + 100.0, Ledge.PLANE_Y)
	arena.get_node("Actors").add_child(barrel)
	var enemy: Enemy = await _dummy("street_fighter", 160.0)
	var hit: HitData = HitData.new()
	hit.source = player
	hit.damage = 10.0
	check(barrel.get_node("Hurtbox").receive(hit) == Hurtbox.Result.IGNORED, "a quick swing leaves a barrel alone")
	hit.kind = HitData.Kind.HEAVY
	hit.source = enemy
	check(barrel.get_node("Hurtbox").receive(hit) == Hurtbox.Result.IGNORED, "and so do enemies")
	hit.source = player
	check(barrel.get_node("Hurtbox").receive(hit) == Hurtbox.Result.HIT, "a heavy blow lights it")
	player.combat._safe_time = 0.0
	await frames(50)
	var mine: float = 1.0 - player.combat.health.current / player.combat.health.maximum
	check(mine > 0.0 and mine < 0.3 and enemy.health.current < enemy.health.maximum * 0.6, "it hurts him, and his enemies more, %.2f" % mine)
	director.clear()
	await _stand()


func _test_blood() -> void:
	var layer: BloodLayer = get_tree().get_first_node_in_group(&"blood")
	check(layer != null, "the arena has a layer for blood")
	var amounts: Array[int] = []
	for id: StringName in [&"knives", &"katana", &"axe", &"shotgun"]:
		layer._drops.clear()
		layer.spill(Vector2(1500, 740), Vector2.RIGHT, id, 1.0)
		amounts.append(layer._drops.size())
		check(layer._drops.all(func(drop: Array) -> bool: return drop[1].x > 0.0), "%s: blood flies away from the blow" % id)
	check(amounts[0] < amounts[1] and amounts[1] < amounts[2] and amounts[2] < amounts[3], "every weapon bleeds differently, %s" % [amounts])
	for i: int in 60:
		layer.spill(Vector2(1500, 740), Vector2.LEFT, &"shotgun", 2.0)
	check(layer._drops.size() <= BloodLayer.MOST_DROPS, "there is never too much in the air")
	await frames(120)
	check(layer._drops.is_empty() and not layer._stains.is_empty() and layer._stains.size() <= BloodLayer.MOST_STAINS, "it lands, and old stains make room, %d" % layer._stains.size())
	SettingsManager.set_value(&"blood", false)
	layer.spill(Vector2(1500, 740), Vector2.RIGHT, &"axe", 1.0)
	check(layer._drops.is_empty(), "blood can be turned off")
	SettingsManager.set_value(&"blood", true)


func _test_bullets() -> void:
	check(EnemyProjectile.LENGTH <= 20.0 and EnemyProjectile.THICKNESS <= 6.0, "bullets are small")
	check(EnemyProjectile.GOLD.r > 0.9 and EnemyProjectile.GOLD.g > 0.6 and EnemyProjectile.GOLD.b < 0.4, "and golden")
	var gunman: Enemy = await _dummy("gunman", 500.0)
	var move: EnemyMove = gunman.data.moves.filter(func(item: EnemyMove) -> bool: return item.kind == EnemyMove.Kind.SHOT)[0]
	player.combat._safe_time = 0.0
	player.position.x = SPOT.x
	EnemyProjectile.spawn(gunman, Vector2.LEFT, move)
	await frames(60)
	check(player.combat.health.current < player.combat.health.maximum, "they still hit")
	# A crate stops one, and someone higher up is aimed at.
	gunman = await _dummy("gunman", 500.0)
	player.combat._safe_time = 0.0
	var crate: Ledge = arena.get_node("Actors/CrateA")
	var home: float = crate.position.x
	crate.position.x = SPOT.x + 250.0
	EnemyProjectile.spawn(gunman, Vector2.LEFT, move)
	await frames(60)
	check(player.combat.health.current == player.combat.health.maximum, "a crate stops them")
	crate.position.x = SPOT.x
	player.height = crate.height
	await frames(3)
	gunman.attack.move = move
	check(gunman.attack._aim().y < -0.1, "he aims up at someone on a crate")
	gunman.attack.move = null
	crate.position.x = home
	director.clear()


## Every ledge can be reached. Solid ones never stand in a hazard, over a gap or in front of something to use.
## Thin platforms may hang over a hazard: they are the way out of it.
func _test_terrain() -> void:
	var table: Dictionary = (load(Level.TERRAIN) as JSON).data
	var jump: float = player_jump_height()
	for info: Dictionary in Campaign.get_levels():
		SaveManager.start_new(1)
		SaveManager.begin_level(info.id, 1)
		var level: Level = (load(info.scene) as PackedScene).instantiate()
		level.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(level)
		await frames(2)
		var ledges: Array = level.get_node("Actors").get_children().filter(func(node: Node) -> bool: return node is Ledge and not node is LiftGate)
		check(ledges.size() >= 4 and ledges.size() == table[info.id].size(), "%s: has things to climb, %d" % [info.id, ledges.size()])
		# From the ground first, then from whatever has been reached.
		var reached: Array = []
		for lap: int in 4:
			for ledge: Ledge in ledges:
				var limit: float = jump + (PlayerClimbState.REACH if ledge.is_solid else 0.0) - 12.0
				if not ledge in reached and (ledge.height <= limit or reached.any(func(other: Ledge) -> bool:
					return absf(other.position.x - ledge.position.x) < (other.width + ledge.width) * 0.5 + 60.0 and ledge.height - other.height <= limit)):
					reached.append(ledge)
		for ledge: Ledge in ledges:
			var where: String = "%s, %s at %.0f" % [info.id, ledge.kind, ledge.position.x]
			check(ledge in reached, "%s: can be reached" % where)
			if not ledge.is_solid:
				continue
			for node: Node in level.get_node("Actors").find_children("*", "Node2D", true, false):
				var margin: float = 0.0
				if node is HazardZone:
					margin = node.half.x
				elif node is Gap:
					margin = node.width * 0.5
				elif node is Interactable:
					margin = 40.0
				if margin > 0.0:
					check(absf(node.global_position.x - ledge.position.x) > ledge.width * 0.5 + margin, "%s: keeps clear of %s" % [where, node.name])
		level.queue_free()
		get_tree().paused = false
		await frames(2)


func player_jump_height() -> float:
	var data: PlayerMovementData = load("res://resources/player/mabullet_movement.tres")
	return data.jump_velocity * data.jump_velocity / (2.0 * data.gravity)

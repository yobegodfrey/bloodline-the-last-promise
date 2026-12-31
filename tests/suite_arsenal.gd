extends EncounterSuite
## Combos across weapons, difficulty, ambushes, things to throw, bosses, blinking, notes, gun warnings and dodged bullets.

## Set for 0.18.0, when ordinary enemies became a little less sturdy on every difficulty.
const EASY_HEALTH: Dictionary = {"street_fighter": 95.0, "gunman": 68.0, "bruiser": 310.0, "elite_fighter": 184.0, "street_enforcer": 2550.0, "victor_cross": 2320.0, "don_alessandro": 2320.0}
const BOSSES: Array[String] = [
	"street_enforcer", "gang_lieutenant", "warehouse_boss", "butcher", "rico", "commander_hayes", "razor", "dockmaster", "collector", "blackout", "victor_cross", "don_alessandro",
]

var _combo: ComboCounter
var _ends: Array = []
var _tags: Array[String] = []
var _swings: Array[AttackData] = []


func run() -> void:
	_test_note_captions()
	_test_blinking()
	await load_arena()
	_combo = player.combat.combo
	_combo.ended.connect(func(count: int, reason: StringName) -> void: _ends.append([count, reason]))
	_combo.tagged.connect(func(label: String) -> void: _tags.append(label))
	player.combat.swing_started.connect(func(attack: AttackData) -> void: _swings.append(attack))
	await _test_objects()
	remove_barrels()
	await _test_combo_rules()
	await _test_switching()
	await _test_guns_in_strings()
	await _test_difficulty()
	await _test_boss_scaling()
	await _test_waves()
	await _test_warnings()
	await _test_dodging()
	await _test_wall_finisher()
	arena.queue_free()
	await frames(2)
	await _test_note_reader()


func _dummy(id: String = "street_fighter", distance: float = 110.0, level: int = 1, health: float = 900.0) -> Enemy:
	var enemy: Enemy = await place(id, Vector2(distance, 0), level)
	enemy.brain._cooldown = INF
	director._gap_left = INF
	player.combat._safe_time = 0.0
	if health > 0.0:
		enemy.health.maximum = health
		enemy.health.current = health
	_combo.reset()
	_ends.clear()
	_tags.clear()
	_swings.clear()
	return enemy


func _until(condition: Callable, limit: int = 120) -> bool:
	for i: int in limit:
		if condition.call():
			return true
		await frames(1)
	return false


func _hurt_player(damage: float = 5.0) -> void:
	var hit: HitData = HitData.new()
	hit.damage = damage
	hit.source = director.enemies[0]
	player.combat.hurtbox.receive(hit)


# --- 1. The string of hits

func _test_combo_rules() -> void:
	await _dummy()
	for i: int in 3:
		await tap_key(KEY_J)
		await _until(func() -> bool: return _combo.count > i, 40)
	check(_combo.count == 3, "each blow that lands counts, %d" % _combo.count)
	_hurt_player()
	check(_combo.count == 0 and _ends == [[3, ComboCounter.HURT]], "a blow taken breaks the string, %s" % [_ends])
	# Time.
	await _dummy()
	_combo.add()
	_combo.add()
	await frames(int(_combo.get_rhythm() * 60.0) - 12)
	check(_combo.count == 2, "the string waits for the next hit")
	await frames(20)
	check(_combo.count == 0 and _ends == [[2, ComboCounter.OUT_OF_TIME]], "and then ends")
	_combo.count = 40
	check(_combo.get_rhythm() < _combo.window and _combo.get_rhythm() > 1.7, "a long string asks for a quicker rhythm, but a fair one: %.2f s" % _combo.get_rhythm())
	_combo.reset()
	# Misses.
	await _dummy("street_fighter", 900.0)
	_combo.add()
	_combo.add()
	await tap_key(KEY_J)
	await _until(func() -> bool: return player.state_machine.is_in(&"Ground"))
	check(_combo.count == 2 and _combo._time_left < _combo.window * 0.6, "one swing at nothing is forgiven, but costs time")
	await tap_key(KEY_J)
	await _until(func() -> bool: return _combo.count == 0, 60)
	check(_ends == [[2, ComboCounter.MISSED]], "the second one breaks it, %s" % [_ends])
	await _until(func() -> bool: return player.state_machine.is_in(&"Ground"))
	# Reloading.
	_combo.add()
	_combo.add()
	_ends.clear()
	player.combat.loadout._magazines[player.combat.loadout.ranged.id] = 1
	player.state_machine.change_to(&"Reload")
	check(_ends == [[2, ComboCounter.STOPPED]], "loading ends it")
	player.state_machine.change_to(&"Ground")
	# Tiers and round numbers.
	var tiers: Array[int] = []
	var rounds: Array[int] = []
	_combo.tier_reached.connect(func(tier: int) -> void: tiers.append(tier))
	_combo.milestone_reached.connect(func(count: int) -> void: rounds.append(count))
	for i: int in 76:
		_combo.add()
	check(tiers == [1, 2, 3, 4] and rounds == [25, 75], "four tiers and round numbers are celebrated, %s %s" % [tiers, rounds])
	check(ComboCounter.NAMES.size() == ComboCounter.TIERS.size() + 1 and ComboCounter.ENDER_BONUS.size() == ComboCounter.TIERS.size() + 1 and ComboDisplay.COLORS.size() == ComboCounter.TIERS.size() + 1, "every tier has a name, a colour and a bonus")
	_combo.reset(ComboCounter.OUT_OF_TIME)
	check(arena.get_node("Hud").find_children("*", "CombatHud", true, false)[0]._combo.is_ending(), "the end of a long string is shown")
	for sound: StringName in [&"tier_up_2", &"tier_up_3", &"tier_up_4", &"milestone", &"combo_end", &"combo_break", &"switch_blade", &"throw", &"lift", &"wood_break", &"drum_hit", &"rope_snap", &"aim_raise", &"aim_lock", &"bullet_by", &"perfect", &"note_open"]:
		check(AudioManager.get_sound(sound) != null, "there is a sound for %s" % sound)


func _test_switching() -> void:
	var loadout: WeaponLoadout = player.combat.loadout
	var attacks: Array[AttackData] = []
	for i: int in 3:
		loadout.select([&"katana", &"axe", &"knives"][i])
		await _dummy()
		var before: MeleeWeaponData = loadout.melee
		await tap_key(KEY_J)
		await frames(3)
		await tap_key(KEY_X)
		await tap_key(KEY_J)
		await _until(func() -> bool: return _swings.size() >= 2, 60)
		check(loadout.melee != before, "%s: the blade changes in the middle of a string" % before.id)
		check(_swings.size() == 2 and _swings[1] == loadout.melee.switch_attack, "%s to %s: with an attack of its own" % [before.id, loadout.melee.id])
		check("SWITCH" in _tags and _combo.count >= 1 and _ends.is_empty(), "%s: the string goes on and names the switch" % before.id)
		var had: int = _combo.count
		await tap_key(KEY_J)
		await _until(func() -> bool: return _swings.size() >= 3 and _combo.count > had, 70)
		check(_swings.size() >= 3 and _swings[2] in loadout.melee.light_combo and _combo.count > had, "%s: and the new blade carries on" % loadout.melee.id)
		attacks.append(loadout.melee.switch_attack)
		check(SwingArt.has_move(loadout.melee.switch_attack.animation), "%s: drawn" % loadout.melee.id)
		await _until(func() -> bool: return player.state_machine.is_in(&"Ground"))
	check(attacks[0].animation != attacks[1].animation and attacks[1].animation != attacks[2].animation, "each blade is drawn in its own way")
	# Without a string there is nothing to carry on.
	loadout.select(&"katana")
	await _dummy()
	await tap_key(KEY_X)
	await tap_key(KEY_J)
	await _until(func() -> bool: return not _swings.is_empty(), 60)
	check(_swings[0] == loadout.melee.light_combo[0], "a change before the fight is only a change")
	await _until(func() -> bool: return player.state_machine.is_in(&"Ground"))


func _test_guns_in_strings() -> void:
	var loadout: WeaponLoadout = player.combat.loadout
	loadout.select(&"knives")
	loadout.select(&"pistol")
	loadout.refill()
	var enemy: Enemy = await _dummy()
	await tap_key(KEY_J)
	await _until(func() -> bool: return _combo.count >= 1, 40)
	var health: float = enemy.health.current
	await tap_key(KEY_I)
	await _until(func() -> bool: return enemy.health.current < health, 60)
	check(loadout.get_magazine() == loadout.ranged.magazine - 1 and _combo.count >= 2, "knives, then a shot, in one string")
	check("GUN" in _tags, "which is named")
	check(health - enemy.health.current > loadout.ranged.get_damage() * 1.1, "and the shot hits harder for it")
	check(player.visual.keeps_blade, "the blade stays in the other hand")
	await tap_key(KEY_J)
	await _until(func() -> bool: return _swings.size() >= 2, 60)
	check(_swings.back() == loadout.melee.switch_attack and _ends.is_empty(), "and back to the blade with the switch attack")
	await _until(func() -> bool: return player.state_machine.is_in(&"Ground"))
	check(not player.visual.keeps_blade, "the hands are as before")
	# Up, shoot, and shoot again.
	loadout.refill()
	enemy = await _dummy()
	send_key(KEY_W, true)
	await tap_key(KEY_K)
	await _until(func() -> bool: return enemy.state == Enemy.State.LAUNCHED, 60)
	send_key(KEY_W, false)
	await tap_key(KEY_J)
	await _until(func() -> bool: return _combo.count >= 2 and player.is_airborne(), 60)
	health = enemy.health.current
	var shots: int = 0
	for i: int in 70:
		if i % 12 == 0:
			send_key(KEY_I, true)
		elif i % 12 == 2:
			send_key(KEY_I, false)
		shots = maxi(shots, player.combat.air_shots)
		if not player.is_airborne():
			break
		await frames(1)
	send_key(KEY_I, false)
	check(shots >= 1 and shots <= 3 and enemy.health.current < health, "someone in the air can be shot from the air, %d times at most" % shots)
	check(_ends.is_empty() and _combo.count >= 3, "still one string, %d hits" % _combo.count)
	await _until(func() -> bool: return player.state_machine.is_in(&"Ground"))
	check(player.combat.air_shots == 0, "landing resets the shots")


# --- 2, 5. Difficulty

func _test_difficulty() -> void:
	var easy: DifficultyData = GameSession.DIFFICULTIES[0]
	for property: StringName in [&"enemy_health", &"enemy_poise", &"fall_guard", &"juggle", &"boss_health", &"boss_guard", &"boss_repeat_damage", &"aim_scale"]:
		check(easy.get(property) == 1.0, "Easy leaves %s alone" % property)
	check(easy.enemy_damage == 0.65 and easy.player_health == 1.25 and easy.cooldown_scale == 1.45 and easy.warning_scale == 1.3 and easy.defence_scale == 0.6, "Easy keeps its old values")
	check(easy.melee_slots == 1 and easy.ranged_slots == 1 and easy.attack_gap == 0.9 and easy.flinches == 4, "and its calm")
	check(not easy.boss_breaks_free and easy.boss_delay_chance == 0.0 and easy.punish_chance == 0.0 and not easy.keeps_distance and not easy.pincers, "with none of the new behaviour")
	for id: String in EASY_HEALTH:
		var found: Array[float] = []
		for level: int in 3:
			var enemy: Enemy = await place(id, Vector2(300, 0), level)
			found.append(enemy.health.maximum)
		check(is_equal_approx(found[0], EASY_HEALTH[id]), "%s: the plain value on Easy, %.0f" % [id, found[0]])
		check(found[1] > found[0] * 1.15 and found[2] > found[1] * 1.1 and found[2] < found[0] * 2.3, "%s: tougher step by step, %s" % [id, found])
	# How long someone who keeps swinging needs.
	var hits: Array[int] = []
	for level: int in 3:
		var enemy: Enemy = await _dummy("street_fighter", 110.0, level, 0.0)
		player.combat.loadout.select(&"katana")
		var count: int = 0
		while not enemy.health.is_dead() and count < 40:
			strike(enemy, player.combat.loadout.melee.get_damage(), 10.0)
			count += 1
		hits.append(count)
	check(hits[0] < hits[1] and hits[1] < hits[2] and hits[2] <= hits[0] * 2.3, "more blows on Medium and Hard, but no sponges: %s" % [hits])
	# Falling again.
	var falls: Array[float] = []
	for level: int in 3:
		falls.append((await _dummy("street_fighter", 110.0, level))._fall_guard_time)
	check(falls[0] == 2.6 and falls[1] > falls[0] and falls[2] > falls[1], "harder to knock down twice, %s" % [falls])


func _test_boss_scaling() -> void:
	for id: String in BOSSES:
		var data: BossData = get_enemy(id)
		var counts: Array[int] = []
		for level: int in 3:
			var boss: Boss = await place(id, Vector2(400, 0), level)
			counts.append(boss.get_phases().size())
		check(counts[0] == data.phases.size() - 1 and counts[1] == data.phases.size() and counts[2] == counts[1], "%s: a last stand on Medium and Hard only, %s" % [id, counts])
		var last: BossPhase = data.phases.back()
		check(last.moves.size() >= data.phases[data.phases.size() - 2].moves.size() + 2 and not last.line.is_empty() and last.counter != null, "%s: with new attacks, words and an answer to mashing" % id)
		for i: int in range(1, data.phases.size()):
			check(data.phases[i].starts_at < data.phases[i - 1].starts_at, "%s: phases follow one another" % id)
	# One great blow for each phase, on every difficulty: none is wasted.
	for id: String in BOSSES:
		for level: int in 3:
			var boss: Boss = await place(id, Vector2(400, 0), level)
			var blows: int = 0
			while not boss.health.is_dead() and blows < 9:
				boss.change_state(Enemy.State.RECOVER)
				strike(boss, 99999.0, 0.0, {"is_fury": true})
				blows += 1
			check(blows == boss.get_phases().size(), "%s, level %d: %d blows for %d phases" % [id, level, blows, boss.get_phases().size()])
	# The slow motion of his fall has to be over.
	await frames(160)
	# The same blow again and again.
	for level: int in [0, 2]:
		var boss: Boss = await place("street_enforcer", Vector2(110, 0), level)
		boss.change_state(Enemy.State.ENGAGE)
		var dealt: Array[float] = []
		for i: int in 6:
			boss.change_state(Enemy.State.RECOVER)
			var before: float = boss.health.current
			strike(boss, 10.0, 0.0, {"move": &"slash_a", "swing_id": HitData.next_swing_id()})
			dealt.append(before - boss.health.current)
		var fresh: float = boss.health.current
		strike(boss, 10.0, 0.0, {"move": &"k_cross", "swing_id": HitData.next_swing_id()})
		fresh -= boss.health.current
		if level == 0:
			check(is_equal_approx(dealt.back(), 10.0), "Easy: a boss does not mind repetition")
		else:
			check(is_equal_approx(dealt[0], 10.0) and dealt.back() < 7.5 and is_equal_approx(fresh, 10.0), "Hard: he learns a blow, but not a new one, %s" % [dealt])
	# Stunned, then free again.
	for level: int in [0, 1]:
		var boss: Boss = await place("street_enforcer", Vector2(110, 0), level)
		boss.change_state(Enemy.State.ENGAGE)
		boss.stagger(0.3)
		await frames(24)
		var is_free: bool = boss.state == Enemy.State.WINDUP and boss.attack.move == boss._shove
		check(is_free == (level > 0), "%s: he %s Mabullet off after a stun" % ["Easy" if level == 0 else "Medium", "never throws" if level == 0 else "throws"])
		if is_free:
			check(boss.attack.warning_time >= 0.5 and boss.attack.move.can_parry, "which is announced and can be parried")


# --- 3. Ambushes

func _test_waves() -> void:
	var ambushes: int = 0
	for path: String in _find_encounters("res://resources/encounters/"):
		var encounter: EncounterData = load(path) as EncounterData
		if encounter == null:
			continue
		var sizes: Array[int] = [0, 0, 0]
		var has_guns: bool = false
		for wave: EncounterWave in encounter.waves:
			for entry: SpawnEntry in wave.entries:
				has_guns = has_guns or entry.enemy.slot == EnemyData.Slot.RANGED
				for level: int in 3:
					if level >= entry.lowest_level and level <= entry.highest_level:
						sizes[level] += entry.count
		if encounter.is_ambush:
			ambushes += 1
			check(sizes[1] > sizes[0] and sizes[2] >= sizes[1], "%s: more of them on Medium and Hard, %s" % [path.get_file(), sizes])
	check(ambushes >= 30, "%d ambushes" % ambushes)
	# One wave of nine, on Hard.
	var wave: EncounterWave = EncounterWave.new()
	for id: String in ["street_fighter", "gunman", "assassin"]:
		var entry: SpawnEntry = SpawnEntry.new()
		entry.enemy = get_enemy(id)
		entry.count = 3 if id != "street_fighter" else 5
		wave.entries.append(entry)
	var big: EncounterData = EncounterData.new()
	big.waves.append(wave)
	for level: int in [1, 2]:
		await place("street_fighter", Vector2(300, 0), level)
		director.clear()
		player.combat._safe_time = INF
		director.start(big)
		check(director.enemies.size() == EncounterDirector.FIRST_GROUP and director.count_left() == 11, "a large wave starts with %d" % director.enemies.size())
		var most: int = 0
		var nearest: float = INF
		var seen: Array[Enemy] = director.enemies.duplicate()
		var felled: int = 0
		for i: int in 1500:
			most = maxi(most, director.enemies.size())
			for enemy: Enemy in director.enemies:
				if not enemy in seen:
					seen.append(enemy)
					nearest = minf(nearest, absf(enemy.position.x - player.position.x))
			if i % 45 == 44 and not director.enemies.is_empty():
				strike(director.enemies[0], 9999.0)
				felled += 1
			if not director.is_running():
				break
			await frames(1)
		check(most <= GameSession.difficulty.most_enemies, "never more than %d at once, %d" % [GameSession.difficulty.most_enemies, most])
		check(nearest >= EncounterDirector.CLEAR_SPACE, "nobody appears next to him, %.0f" % nearest)
		check(felled == 11 and not director.is_running(), "all of them come, and then it is over, %d" % felled)
	# In a corner everybody comes from the other end.
	await place("street_fighter", Vector2(300, 0), 1)
	director.clear()
	director.spawn_limits = Vector2(player.position.x - 200.0, player.position.x + 900.0)
	for i: int in 6:
		check(absf(director._get_spawn_point(i, false).x - player.position.x) >= EncounterDirector.CLEAR_SPACE, "no entry beside him at the end of a street")
	director.spawn_limits = Vector2.ZERO
	# Two at once come from both sides.
	await place("street_fighter", Vector2(200, 0), 2)
	director._gap_left = 0.0
	var right: Enemy = director.spawn(get_enemy("street_fighter"), player.position + Vector2(260, 0))
	var left: Enemy = director.spawn(get_enemy("street_fighter"), player.position + Vector2(-220, 0))
	for enemy: Enemy in director.enemies:
		enemy.change_state(Enemy.State.ENGAGE)
	director.attackers.clear()
	check(director.request_slot(right), "one strikes from the right")
	director._gap_left = 0.0
	check(not director.request_slot(director.enemies[0]) and director.request_slot(left), "the second turn goes to the left on Hard")


func _find_encounters(folder: String) -> PackedStringArray:
	var result: PackedStringArray = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".tres"):
			result.append(folder + file)
	for sub: String in DirAccess.get_directories_at(folder):
		result.append_array(_find_encounters(folder + sub + "/"))
	return result


# --- 4. Things

func _get_thing(kind: StringName) -> Node2D:
	for group: StringName in [Throwable.GROUP, HangingObject.GROUP, MachineTrap.GROUP]:
		for thing: Node2D in get_tree().get_nodes_in_group(group):
			if StringName(thing.kind) == kind:
				return thing
	return null


func _test_objects() -> void:
	arena.get_node("Actors/BarrelA").position.x = 60.0
	arena.get_node("Actors/BarrelB").position.x = 100.0
	for kind: StringName in Throwable.KINDS.keys().filter(func(id: StringName) -> bool: return not Throwable.KINDS[id].get("fixed", false)):
		var thing: Throwable = _get_thing(kind)
		check(thing != null, "%s: is there to be tried" % kind)
		for other: Node2D in get_tree().get_nodes_in_group(Throwable.GROUP):
			if other != thing:
				other.position.x = 3700.0
		await _dummy("street_fighter", 460.0, 1, 0.0)
		var second: Enemy = director.spawn(get_enemy("street_fighter"), player.position + Vector2(540, 0))
		second.is_aware = true
		second.change_state(Enemy.State.ENGAGE)
		second.brain._cooldown = INF
		for enemy: Enemy in director.enemies:
			enemy.set_physics_process(false)
		thing.position.x = player.position.x + 20.0
		await frames(6)
		check(player.input.can_interact, "%s: can be picked up" % kind)
		await tap_key(KEY_E)
		check(player.state_machine.is_in(&"Carry") and thing.state == Throwable.State.HELD, "%s: is lifted" % kind)
		await frames(16)
		check(thing.altitude > 150.0, "%s: over his head" % kind)
		send_key(KEY_A, true)
		await frames(8)
		send_key(KEY_A, false)
		check(absf(thing.position.x - player.position.x) < 20.0 and player.velocity.x <= 0.0, "%s: and carried" % kind)
		player.facing = 1
		await tap_key(KEY_J)
		check(await _until(func() -> bool: return director.enemies.any(func(enemy: Enemy) -> bool: return enemy.health.current < enemy.health.maximum), 60), "%s: it hits" % kind)
		await frames(20)
		var hurt: int = director.enemies.filter(func(enemy: Enemy) -> bool: return enemy.health.current < enemy.health.maximum).size() + 2 - director.enemies.size()
		check(hurt == (1 if kind == &"bottle" else 2), "%s: and as many as it should, %d" % [kind, hurt])
		check(_combo.count >= hurt and ("THROW" in _tags or "BLAST" in _tags), "%s: which counts for the string, %d" % [kind, _combo.count])
		check(player.state_machine.is_in(&"Ground") and player.combat.carried == null, "%s: his hands are free" % kind)
		check(thing.state != Throwable.State.REST or thing._can_roll(), "%s: and it is broken" % kind)
		thing.free()
	# Hurt while carrying.
	arena.place_objects(arena.get_node("Actors"), [["box", player.position.x + 20.0, 0]])
	var enemy: Enemy = await _dummy("street_fighter", 700.0)
	var box: Throwable = _get_thing(&"box")
	box.position.x = player.position.x + 20.0
	await frames(6)
	await tap_key(KEY_E)
	await frames(16)
	_hurt_player()
	await frames(2)
	check(player.state_machine.is_in(&"Hurt") and player.combat.carried == null and box.state != Throwable.State.HELD, "a blow makes him drop it")
	await _until(func() -> bool: return player.state_machine.is_in(&"Ground"))
	await frames(30)
	check(box.state == Throwable.State.REST, "dropped things stay whole")
	# With someone close, the button strikes.
	enemy.position.x = player.position.x + 110.0
	box.position.x = player.position.x + 10.0
	await frames(6)
	check(not player.input.can_interact, "nobody picks up a box by mistake in a brawl")
	# A heavy blow kicks it.
	enemy.position.x = player.position.x + 420.0
	box.position.x = player.position.x + 80.0
	var health: float = enemy.health.current
	player.facing = 1
	await tap_key(KEY_K)
	check(await _until(func() -> bool: return enemy.health.current < health, 70), "a heavy blow sends it into someone")
	# Overhead.
	var lamp: HangingObject = _get_thing(&"lamp")
	enemy = await _dummy("street_fighter", 60.0)
	lamp.position.x = player.position.x + 60.0
	health = enemy.health.current
	await tap_key(KEY_SPACE)
	await frames(14)
	await tap_key(KEY_J)
	check(await _until(func() -> bool: return not lamp.is_hanging(), 30), "a jumping blow brings the lamp down")
	await _until(func() -> bool: return enemy.health.current < health - 60.0, 60)
	check(enemy.health.current < health - 60.0 and "DROP" in _tags, "on whoever stands below, and it counts")
	check(player.combat.health.current > player.combat.health.maximum * 0.7, "Mabullet is hurt far less")
	# Machines.
	for kind: StringName in [&"steam", &"spark"]:
		var machine: MachineTrap = _get_thing(kind)
		enemy = await _dummy("street_fighter", 330.0)
		enemy.set_physics_process(false)
		machine.position.x = player.position.x + 110.0
		player.facing = 1
		await tap_key(KEY_K)
		check(await _until(func() -> bool: return not machine.is_ready_to_use(), 60), "%s: a heavy blow sets it off" % kind)
		await _until(func() -> bool: return enemy.health.current < 900.0, 60)
		check(enemy.state == (Enemy.State.LAUNCHED if kind == &"steam" else Enemy.State.STAGGER), "%s: does what it should, state %d, health %.0f" % [kind, enemy.state, enemy.health.current])
		check(player.combat.health.current == player.combat.health.maximum and _combo.count >= 1, "%s: away from him, and it counts" % kind)
		machine.position.x = 3600.0
	_test_placement()


## Every level has things to use, and none of them stands in the way of something else.
func _test_placement() -> void:
	var data: Dictionary = (load(Level.OBJECTS) as JSON).data
	var terrain: Dictionary = (load(Level.TERRAIN) as JSON).data
	for number: int in 12:
		var id: String = "level_%02d" % (number + 1)
		var entries: Array = data.get(id, [])
		check(entries.size() >= 8, "%s: %d things to use" % [id, entries.size()])
		for entry: Array in entries:
			for ledge: Array in terrain.get(id, []):
				check(absf(float(entry[1]) - float(ledge[1])) >= float(ledge[2]) * 0.5 + 30.0, "%s: %s at %d stands free" % [id, entry[0], entry[1]])


# --- 8. Warnings

func _test_warnings() -> void:
	for id: String in ["gunman", "rifleman", "heavy_gunner"]:
		var times: Array[float] = []
		for level: int in 3:
			var enemy: Enemy = await _dummy(id, 520.0, level)
			var move: EnemyMove = enemy.data.moves.filter(func(item: EnemyMove) -> bool: return item.kind == EnemyMove.Kind.SHOT)[0]
			enemy.attack.start(move)
			var warned: float = 0.0
			var locked: float = 0.0
			while enemy.state == Enemy.State.WINDUP:
				await get_tree().physics_frame
				warned += 1.0 / 60.0
				locked += float(enemy.attack.is_locked) / 60.0
			check(arena.get_node("Actors").get_children().filter(func(node: Node) -> bool: return node is EnemyProjectile).size() == 0, "%s: nothing flies before the warning is over" % id)
			await frames(2)
			var bullets: Array = arena.get_node("Actors").get_children().filter(func(node: Node) -> bool: return node is EnemyProjectile)
			check(bullets.size() == 1 and enemy.state == Enemy.State.STRIKE and enemy.get_node("Visual")._shot_age < 0.1, "%s: the bullet leaves with the kick of the gun" % id)
			check(warned >= EnemyAttack.SHORTEST_AIM - 0.02 and locked >= 0.18, "%s, level %d: %.2f s of warning, the last %.2f s locked" % [id, level, warned, locked])
			times.append(warned)
		check(times[0] >= times[1] and times[1] >= times[2], "%s: shorter on harder levels, %s" % [id, times])


# --- 9. Bullets

func _bullet(distance: float, speed: float = 850.0) -> EnemyProjectile:
	var shooter: Enemy = director.enemies[0]
	var move: EnemyMove = EnemyMove.new()
	move.shot_speed = speed
	move.damage = 10.0
	EnemyProjectile.spawn(shooter, Vector2(-signf(distance), 0.0), move)
	var bullet: EnemyProjectile = arena.get_node("Actors").get_children().back()
	bullet.position.x = player.position.x + distance
	bullet._age = 0.1
	return bullet


func _test_dodging() -> void:
	var passed: Array[bool] = []
	player.combat.bullet_dodged.connect(func(_at: Vector2, is_perfect: bool) -> void: passed.append(is_perfect))
	var health: Health = player.combat.health
	await _dummy("gunman", 700.0)
	_bullet(200.0)
	await frames(24)
	check(health.current < health.maximum, "a bullet hits someone who stands still")
	# Rolled through from both sides, slow and fast.
	for sample: Array in [[200.0, 850.0], [-200.0, 850.0], [300.0, 1500.0], [-300.0, 1500.0]]:
		await _dummy("gunman", 700.0)
		player.facing = 1 if sample[0] > 0.0 else -1
		passed.clear()
		_bullet(sample[0], sample[1])
		await frames(int((absf(sample[0]) / (sample[1] + 980.0) - 0.06) * 60.0))
		await tap_key(KEY_L)
		await frames(30)
		check(health.current == health.maximum and passed.size() == 1, "%s: a roll goes under it, %s" % [sample, passed])
		await frames(20)
	# Several shooters at once.
	await _dummy("gunman", 700.0)
	passed.clear()
	var fury: float = player.combat.fury.gauge
	for distance: float in [150.0, 190.0, -110.0, 230.0]:
		_bullet(distance)
	await tap_key(KEY_L)
	await frames(14)
	check(health.current == health.maximum and passed.size() >= 3, "one roll beats several guns, %d bullets" % passed.size())
	check(player.combat.fury.gauge - fury <= 5.01, "but is paid once")
	check(passed.count(true) <= 1, "and can be perfect once")
	# Too early is not good enough.
	await frames(40)
	await _dummy("gunman", 700.0)
	player.state_machine.change_to(&"Dodge")
	await frames(24)
	check(not player.is_invulnerable, "the safe window ends before he stands")
	var stood: float = player.position.x
	await _until(func() -> bool: return player.state_machine.is_in(&"Ground"), 20)
	_bullet(90.0)
	await tap_key(KEY_L)
	await frames(10)
	check(health.current < health.maximum and absf(player.position.x - stood) < 200.0, "rolling again at once does not help")
	# Straight into an answer.
	for key: Key in [KEY_J, KEY_I]:
		await frames(40)
		player.combat.loadout.refill()
		await _dummy("gunman", 420.0)
		player.facing = 1
		_bullet(120.0)
		await tap_key(KEY_L)
		await tap_key(key)
		var wanted: StringName = &"Attack" if key == KEY_J else &"Shoot"
		check(await _until(func() -> bool: return player.state_machine.is_in(wanted), 30), "a roll flows into %s" % wanted)
		check(player.combat.has_counter() or key == KEY_J and player.state_machine.is_in(&"Attack"), "with the bonus of the dodge")
		await _until(func() -> bool: return player.state_machine.is_in(&"Ground"))


func _test_wall_finisher() -> void:
	var enemy: Enemy = await _dummy("street_fighter", 90.0)
	var wall: Ledge = Ledge.new()
	wall.width = 180.0
	wall.height = 130.0
	wall.position.x = player.position.x + 280.0
	arena.get_node("Actors").add_child(wall)
	await frames(2)
	enemy.health.current = 20.0
	enemy.stagger(3.0)
	await tap_key(KEY_K)
	check(player.state_machine.is_in(&"Execute") and player.combat.execution_weapon == &"wall", "with a crate behind him, the crate is the weapon")
	check(await _until(func() -> bool: return enemy.health.is_dead(), 120), "which ends it")
	check(enemy.position.x < wall.position.x - 90.0 and enemy.position.x > player.position.x, "against the wood, not inside it")
	await _until(func() -> bool: return player.state_machine.is_in(&"Ground"))
	wall.free()
	enemy = await _dummy("street_fighter", 90.0)
	enemy.health.current = 20.0
	enemy.stagger(3.0)
	await frames(1)
	check(player.combat.choose_finisher() == player.combat.loadout.melee.id, "without one, the blade is")


# --- 6. Eyes

func _test_blinking() -> void:
	seed(5)
	var people: Array[Blinker] = []
	for i: int in 8:
		people.append(Blinker.new())
	var shut: Array[int] = []
	shut.resize(8)
	var together: int = 0
	var longest: int = 0
	var run_length: int = 0
	for tick: int in 60 * 60:
		var now: int = 0
		for i: int in 8:
			people[i].update(1.0 / 60.0)
			if people[i].apply(&"angry") != &"angry":
				shut[i] += 1
				now += 1
		run_length = run_length + 1 if people[0].apply(&"angry") != &"angry" else 0
		longest = maxi(longest, run_length)
		together = maxi(together, now)
	check(shut.all(func(count: int) -> bool: return count > 40 and count < 60 * 60 * 0.09), "everyone blinks, for a small part of the time, %s" % [shut])
	check(together <= 4 and longest <= 12, "not all together (%d at most), and never for long (%d ticks)" % [together, longest])
	people[0]._age = 0.05
	check(people[0].apply(&"shocked") == &"shocked" and people[0].apply(&"laughing") == &"laughing", "wide or closed eyes are left alone")
	for mood: StringName in HeadArt.MOODS:
		var read: Array = Blinker.read(Blinker.get_shut(mood))
		check(read[0] == mood and read[1] == 0.0, "%s: the expression stays" % mood)
	check(Blinker.read(&"angry") == [&"angry", 1.0, -1.0] and Blinker.read(Blinker.talk(&"angry", 1.0)) == [&"angry", 1.0, 1.0], "open eyes are open, and mouths only when somebody speaks")


# --- 7. Notes

func _test_note_captions() -> void:
	var seen: int = 0
	for level: Dictionary in Campaign.get_levels():
		for note: Dictionary in level.get("collectibles", []):
			seen += 1
			var parts: PackedStringArray = NoteReader.split(note.text)
			check(" ".join(parts) == note.text and parts.size() <= 3 and parts.size() >= 1, "%s: every word is there, in %d captions" % [note.id, parts.size()])
			check(not NoteArt.get_spec(note.id).is_empty(), "%s: has a picture" % note.id)
	check(seen == 48, "48 notes")


func _test_note_reader() -> void:
	var reader: NoteReader = NoteReader.new()
	add_child(reader)
	await frames(2)
	var level: Dictionary = Campaign.get_levels()[0]
	reader.read(level.collectibles[0], level.title, 1)
	check(reader.is_playing() and get_tree().paused, "a note stops the game")
	await frames(40)
	check(not reader.is_complete(), "captions arrive one by one")
	await tap_key(KEY_E)
	check(reader.is_complete() and reader.is_playing(), "a press shows them all")
	await tap_key(KEY_E)
	await frames(20)
	check(not reader.is_playing() and not get_tree().paused, "the next one closes the page")
	reader.read(level.collectibles[1], level.title, 2)
	await frames(30)
	await tap_button(JOY_BUTTON_B)
	await frames(20)
	check(not reader.is_playing(), "B closes it at once")
	var window: Window = get_window()
	var before: Vector2i = window.content_scale_size
	for screen: Vector2i in [Vector2i(1920, 1080), Vector2i(2400, 1080), Vector2i(1440, 1080), Vector2i(1280, 960)]:
		window.content_scale_size = screen
		await frames(2)
		var view: Rect2 = get_viewport().get_visible_rect()
		for scale: float in [0.8, 1.0, 1.4]:
			SettingsManager.set_value(&"subtitle_scale", scale)
			for info: Dictionary in Campaign.get_levels():
				for note: Dictionary in info.get("collectibles", []):
					reader._panels = NoteReader.split(note.text)
					var page: Rect2 = reader.get_page()
					var picture: float = minf(page.size.y - 184.0, page.size.x * 0.46)
					var area: Rect2 = Rect2(0, 0, page.size.x - picture - 94.0, picture)
					var font_size: int = reader._fit_text(area)
					var needed: float = 12.0 * (reader._panels.size() - 1)
					for text: String in reader._panels:
						needed += reader._get_height(text, area.size.x - 100.0, font_size)
					if needed > area.size.y or font_size < 24 or not view.encloses(page):
						check(false, "%s on %s at %.1f: fits, %.0f of %.0f, size %d" % [note.id, screen, scale, needed, area.size.y, font_size])
		check(true, "%s: every note fits" % screen)
	SettingsManager.set_value(&"subtitle_scale", 1.0)
	window.content_scale_size = before
	reader.queue_free()

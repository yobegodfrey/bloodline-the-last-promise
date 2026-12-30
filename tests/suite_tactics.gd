extends EncounterSuite
## How enemies think: strings of blows, answers, teamwork, tempers, and the limits that keep all of it fair.

const NEW_FACES: Array[String] = ["knifer", "acrobat", "warden", "breaker", "ringleader"]
## Longest string of each kind on Easy, as it always was.
const EASY_STRIKES: Dictionary = {"street_fighter": 1, "bruiser": 1, "assassin": 2, "elite_fighter": 2, "shield_bearer": 1, "gunman": 1, "rifleman": 1, "mini_boss": 1}


func run() -> void:
	seed(11)
	await load_arena()
	remove_barrels()
	_test_data()
	await _test_strings()
	await _test_string_rules()
	await _test_answers()
	await _test_habits()
	await _test_teamwork()
	await _test_tempers()
	await _test_movement()
	await _test_damage_rules()
	await _test_mercy()
	await _test_look()


func _until(condition: Callable, limit: int = 180) -> bool:
	for i: int in limit:
		if condition.call():
			return true
		await get_tree().physics_frame
	return condition.call()


func _longest(move: EnemyMove, level: int) -> int:
	var best: int = 0
	if move.follow_up != null and level >= move.follow_up_level:
		best = _longest(move.follow_up, level)
	if move.alternate != null and level >= move.alternate_level:
		best = maxi(best, _longest(move.alternate, level))
	return mini(best + 1, EnemyAttack.MOST_STRIKES)


func _get_longest(data: EnemyData, level: int) -> int:
	return data.moves.map(func(move: EnemyMove) -> int: return _longest(move, level)).max()


func _test_data() -> void:
	for id: String in EASY_STRIKES:
		check(_get_longest(get_enemy(id), 0) == EASY_STRIKES[id], "%s: Easy keeps strings of %d" % [id, EASY_STRIKES[id]])
	for id: String in ["street_fighter", "bruiser", "assassin", "elite_fighter", "shield_bearer", "duelist", "mini_boss", "knifer", "acrobat", "warden", "breaker", "ringleader"]:
		var data: EnemyData = get_enemy(id)
		var medium: int = _get_longest(data, 1)
		var hard: int = _get_longest(data, 2)
		check(medium >= 2 and hard >= medium and hard <= EnemyAttack.MOST_STRIKES, "%s: %d blows on Medium, %d on Hard" % [id, medium, hard])
	var hards: Array = ["street_fighter", "assassin", "elite_fighter", "knifer", "warden", "acrobat"].map(func(id: String) -> int: return _get_longest(get_enemy(id), 2))
	check(hards.all(func(count: int) -> bool: return count >= 3), "Hard brings strings of three and more, %s" % [hards])
	for id: String in NEW_FACES:
		var data: EnemyData = get_enemy(id)
		check(String(data.id) == id and Cast.get_ids().has(StringName(id)), "%s has a face of their own" % id)
		check(_get_encounters_with(id) > 0, "%s is met in the story" % id)
	check(get_enemy("breaker").poise > get_enemy("street_fighter").poise * 4.0 and get_enemy("knifer").run_speed > get_enemy("breaker").run_speed * 1.8, "the new faces differ in weight and speed")
	check(get_enemy("warden").block_chance > 0.3 and get_enemy("acrobat").rolls and get_enemy("ringleader").rally_time > 0.0, "and in what they can do")
	var easy: DifficultyData = GameSession.DIFFICULTIES[0]
	check(easy.crowd_loss == 0.0 and easy.stale_damage == 1.0 and easy.fall_growth == 0.0 and easy.finish_share == 1.0 and easy.mercy == 1.0, "Easy leaves damage and health as they were")
	check(easy.read_chance == 0.0 and easy.relay_chance == 0.0 and easy.mixup_chance == 0.0 and easy.breath_after == 0 and not easy.has_tempers and easy.reaction_scale == 1.0, "and learns no tricks")
	for i: int in 2:
		var lower: DifficultyData = GameSession.DIFFICULTIES[i]
		var higher: DifficultyData = GameSession.DIFFICULTIES[i + 1]
		check(higher.read_chance > lower.read_chance and higher.relay_chance > lower.relay_chance and higher.mercy < lower.mercy and higher.enemy_health > lower.enemy_health, "%s asks more than %s" % [higher.display_name, lower.display_name])


## Encounters on which someone of this kind appears, never on Easy.
func _get_encounters_with(id: String) -> int:
	var count: int = 0
	for level: int in range(1, 13):
		var folder: String = "res://resources/encounters/level_%02d" % level
		for file: String in ResourceLoader.list_directory(folder):
			for wave: EncounterWave in (load(folder.path_join(file)) as EncounterData).waves:
				for entry: SpawnEntry in wave.entries:
					if String(entry.enemy.id) == id:
						count += 1
						check(entry.lowest_level >= 1, "%s: nobody new on Easy, %s" % [file, id])
	return count


## Counts the blows of one string while Mabullet stands still, and how long each was announced.
func _watch_string(id: String, level: int) -> Dictionary:
	var enemy: Enemy = await place(id, Vector2(100, 0), level)
	player.combat.health.maximum = 999.0
	player.combat.health.current = 999.0
	var result: Dictionary = {"strikes": 0, "shortest": 9.0, "recovery": 0.0, "styles": []}
	var move: EnemyMove = enemy.data.moves[0]
	for candidate: EnemyMove in enemy.data.moves:
		if _longest(candidate, level) > _longest(move, level):
			move = candidate
	enemy.attack.start(move)
	var seen: int = 0
	for i: int in 900:
		await get_tree().physics_frame
		if enemy.attack.starts != seen:
			seen = enemy.attack.starts
			result.strikes = enemy.attack.strikes
			result.shortest = minf(result.shortest, enemy.attack.warning_time)
			result.styles.append(EnemySwingArt.get_style(enemy.attack.move, enemy.data.weapon))
		if enemy.state == Enemy.State.RECOVER:
			result.recovery = enemy.attack.get_recovery() / enemy.attack.move.attack.recovery
		if enemy.state == Enemy.State.ENGAGE:
			break
	return result


func _test_strings() -> void:
	for id: String in ["street_fighter", "elite_fighter", "knifer", "warden", "acrobat", "duelist"]:
		var counts: Array[int] = []
		for level: int in 3:
			var most: int = 0
			for attempt: int in 3:
				var seen: Dictionary = await _watch_string(id, level)
				most = maxi(most, seen.strikes)
				check(seen.shortest >= EnemyAttack.SHORTEST_WARNING - 0.001, "%s, level %d: every blow is announced, %.2f s" % [id, level, seen.shortest])
				check(seen.strikes < 2 or seen.recovery > 1.15, "%s, level %d: a string leaves him open longer, x%.2f" % [id, level, seen.recovery])
				check(seen.styles.size() < 2 or seen.styles[0] != seen.styles[1], "%s, level %d: two blows never look alike, %s" % [id, level, seen.styles])
			counts.append(most)
		check(counts[0] <= counts[1] and counts[1] <= counts[2] and counts[2] >= 3 and counts[2] <= EnemyAttack.MOST_STRIKES, "%s: strings grow with the difficulty, %s" % [id, counts])


func _test_string_rules() -> void:
	# He is gone: nobody goes on swinging at nothing.
	var enemy: Enemy = await place("street_fighter", Vector2(100, 0), 2)
	enemy.attack.start(enemy.data.moves[0])
	await _until(func() -> bool: return enemy.state == Enemy.State.STRIKE)
	player.position.x -= 900.0
	await _until(func() -> bool: return enemy.state == Enemy.State.RECOVER)
	check(enemy.attack.strikes == 1, "a string stops when he is out of reach")
	# A parry ends the whole string.
	enemy = await place("elite_fighter", Vector2(100, 0), 2)
	enemy.attack.start(enemy.data.moves[0])
	enemy.attack.cancel()
	enemy.on_parried()
	await frames(10)
	check(enemy.state == Enemy.State.STAGGER and enemy.attack.strikes == 0, "a parry ends a string")
	check(enemy.attack.move == null, "and nothing of it is left")
	# Marks over his head count what may follow.
	enemy = await place("street_fighter", Vector2(100, 0), 2)
	enemy.attack.start(enemy.data.moves[0])
	check(enemy.attack.count_ahead() == 2, "the marks count two more blows, %d" % enemy.attack.count_ahead())
	enemy = await place("street_fighter", Vector2(100, 0), 0)
	enemy.attack.start(enemy.data.moves[0])
	check(enemy.attack.count_ahead() == 0, "and none on Easy")


func _test_answers() -> void:
	# Jumping in on somebody who is ready for it.
	for level: int in 3:
		var answers: int = 0
		for attempt: int in 30:
			var enemy: Enemy = await place("acrobat", Vector2(150, 0), level)
			enemy.brain._cooldown = INF
			enemy.brain._vault_wait = INF
			director._gap_left = 0.0
			player.height = 150.0
			player.vertical_speed = 200.0
			player.state_machine.change_to(&"Jump")
			await frames(3)
			answers += int(enemy.attack.move != null and enemy.attack.move.answers == EnemyMove.Answer.JUMP)
		check(answers == 0 if level == 0 else (answers >= 2 and answers <= 28), "level %d: %d of 30 jumps are answered" % [level, answers])
	# Hammering on a raised guard.
	for level: int in 3:
		var counters: int = 0
		for attempt: int in 20:
			var enemy: Enemy = await place("warden", Vector2(100, 0), level)
			enemy.change_state(Enemy.State.BLOCK)
			for i: int in 3:
				strike(enemy, 5.0, 0.0, {"swing_id": HitData.next_swing_id()})
			counters += int(enemy.attack.move != null and enemy.attack.move.answers == EnemyMove.Answer.BLOCKED)
		check(counters == 0 if level == 0 else counters >= 5, "level %d: a guard answers %d of 20 times" % [level, counters])
	# An opening.
	var punished: int = 0
	for attempt: int in 30:
		var enemy: Enemy = await place("knifer", Vector2(260, 0), 2)
		director._gap_left = 0.0
		enemy.brain._cooldown = 5.0
		player.combat.left_open.emit()
		punished += int(enemy.attack.move != null)
	check(punished >= 6 and punished <= 27, "Hard uses an opening often but not always, %d of 30" % punished)


func _test_habits() -> void:
	var memory: MoveMemory = MoveMemory.new()
	for i: int in 10:
		memory.note_action(&"light")
	check(memory.get_habit(&"light") == 1.0 and memory.get_habit(&"roll") == 0.0, "always the same is a habit")
	for kind: StringName in [&"heavy", &"air", &"roll", &"shoot", &"heavy", &"roll"]:
		memory.note_action(kind)
	check(memory.get_habit(&"light") == 0.0, "and variety breaks it")
	var blocks: Array[int] = []
	for is_habit: bool in [false, true]:
		var count: int = 0
		var enemy: Enemy = await place("warden", Vector2(110, 0), 2)
		player.combat.memory.clear()
		if is_habit:
			for i: int in 10:
				player.combat.memory.note_action(&"light")
		for i: int in 300:
			enemy.change_state(Enemy.State.ENGAGE)
			enemy.brain._react_cooldown = 0.0
			enemy.brain.on_player_swing(player.combat.loadout.melee.light_combo[0])
			count += int(enemy.state == Enemy.State.BLOCK)
		blocks.append(count)
	check(blocks[1] > blocks[0] and blocks[1] < 300, "somebody who always does the same is blocked more, %s of 300" % [blocks])


func _test_teamwork() -> void:
	# The next one follows at once.
	var relays: Array[int] = []
	for level: int in 3:
		var count: int = 0
		for attempt: int in 40:
			var first: Enemy = await place("street_fighter", Vector2(100, 0), level)
			var second: Enemy = director.spawn(get_enemy("street_fighter"), player.position + Vector2(-240, 0))
			second.change_state(Enemy.State.ENGAGE)
			second.brain._cooldown = 9.0
			director.pass_turn(first)
			count += int(second.brain._cooldown == 0.0)
		relays.append(count)
	check(relays[0] == 0 and relays[1] > 2 and relays[2] > relays[1], "turns are passed on more on harder levels, %s of 40" % [relays])
	# Everybody draws breath.
	var enemy: Enemy = await place("street_fighter", Vector2(100, 0), 2)
	director._gap_left = 0.0
	for i: int in GameSession.difficulty.breath_after:
		director.note_strike(enemy)
	check(not director.request_slot(enemy), "after a long run of blows nobody may begin")
	await frames(int(EncounterDirector.BREATH * 60.0) + 3)
	director._gap_left = 0.0
	check(director.request_slot(enemy), "but only for a moment")
	# Shut out of the arena by something solid.
	enemy = await place("street_fighter", Vector2(300, 0), 1)
	director._encounter = get_encounter("street_brawl")
	var whole: Rect2 = director.bounds
	director.bounds = Rect2(600, 660, 1000, 340)
	enemy.position.x = 1900.0
	enemy.set_physics_process(false)
	await frames(int(EncounterDirector.LOST_TIME * 60.0) + 10)
	check(enemy.position.x <= 1601.0, "nobody stays outside for ever, %.0f" % enemy.position.x)
	director.bounds = whole
	director._encounter = null
	# Somebody calls the others on.
	enemy = await place("ringleader", Vector2(420, 0), 1)
	for i: int in 3:
		var other: Enemy = director.spawn(get_enemy("street_fighter"), player.position + Vector2(-300 - i * 60, 0))
		other.change_state(Enemy.State.ENGAGE)
		other.brain._cooldown = 9.0
	enemy.brain._rally_wait = 0.0
	enemy.brain._cooldown = 9.0
	check(await _until(func() -> bool: return enemy.state == Enemy.State.RALLY, 20), "a ringleader calls out")
	check(await _until(func() -> bool: return director._rally_left > 0.0, 80), "and it works")
	director._gap_left = 0.0
	director.attackers.clear()
	var granted: int = 0
	for other: Enemy in director.enemies:
		director._gap_left = 0.0
		granted += int(director.request_slot(other))
	check(granted == GameSession.difficulty.melee_slots + 1, "one more may attack, %d" % granted)
	enemy = await place("ringleader", Vector2(420, 0), 1)
	enemy.change_state(Enemy.State.RALLY)
	enemy.stagger()
	await frames(80)
	check(director._rally_left <= 0.0, "a blow silences him")


func _test_tempers() -> void:
	for id: String in ["street_fighter", "bruiser", "assassin"]:
		for level: int in 2:
			var enemy: Enemy = await place(id, Vector2(110, 0), level)
			var pause: float = enemy.get_cooldown()
			var poise: float = enemy._poise
			strike(enemy, enemy.health.maximum * 0.7)
			check((enemy.get_temper() != &"") == (level > 0), "%s, level %d: badly hurt he %s" % [id, level, "changes" if level > 0 else "stays as he is"])
			if level > 0:
				match enemy.get_temper():
					&"desperate":
						check(enemy.get_cooldown() < pause, "%s attacks faster" % id)
					&"rage":
						check(enemy._poise > poise * 1.4, "%s stands more" % id)
					&"cautious":
						check(enemy.data.wits > 0.0, "%s keeps away" % id)


func _test_movement() -> void:
	var enemy: Enemy = await place("acrobat", Vector2(240, 0), 1)
	enemy.brain._cooldown = INF
	enemy.brain._vault_wait = 0.0
	check(await _until(func() -> bool: return enemy.roll.is_active, 30), "an acrobat rolls past him")
	check(await _until(func() -> bool: return enemy.state == Enemy.State.ENGAGE, 120), "and gets up")
	check(enemy.position.x < player.position.x and absf(enemy.position.y - Ledge.PLANE_Y) < 0.1, "behind him, on the same line")
	enemy = await place("acrobat", Vector2(240, 0), 0)
	enemy.brain._cooldown = INF
	enemy.brain._vault_wait = 0.0
	await frames(60)
	check(not enemy.roll.is_active and enemy.position.x > player.position.x, "not on Easy")
	# Those who jump over him still do.
	enemy = await place("acrobat", Vector2(240, 0), 1)
	enemy.data = enemy.data.duplicate()
	enemy.data.rolls = false
	enemy.data.vaults = true
	enemy.brain._cooldown = INF
	enemy.brain._vault_wait = 0.0
	check(await _until(func() -> bool: return enemy.is_vaulting, 30), "others jump over him")
	check(await _until(func() -> bool: return enemy.is_grounded() and not enemy.is_vaulting, 120) and enemy.position.x < player.position.x, "and land behind him")


func _test_damage_rules() -> void:
	# One swing through five people.
	for level: int in 3:
		await place("street_fighter", Vector2(60, 0), level)
		for i: int in 4:
			director.spawn(get_enemy("street_fighter"), player.position + Vector2(70 + i * 12, 0)).change_state(Enemy.State.ENGAGE)
		var losses: Array[float] = []
		var swing: int = HitData.next_swing_id()
		for i: int in 5:
			var enemy: Enemy = director.enemies[i]
			strike(enemy, 20.0, 0.0, {"order": i, "swing_id": swing, "move": &"slash_a"})
			losses.append(enemy.health.maximum - enemy.health.current)
		check(is_equal_approx(losses[0], 20.0) and is_equal_approx(losses[1], 20.0), "level %d: the first two take it in full" % level)
		check(losses[4] == 20.0 if level == 0 else losses[4] < 14.0 and losses[4] >= 20.0 * Enemy.LEAST_SHARE - 0.01, "level %d: the fifth takes %.1f of 20" % [level, losses[4]])
	# The same move again and again.
	for level: int in 3:
		var enemy: Enemy = await place("bruiser", Vector2(100, 0), level)
		enemy.health.maximum = 9000.0
		enemy.health.current = 9000.0
		player.combat.memory.clear()
		var dealt: Array[float] = []
		for i: int in 4:
			var before: float = enemy.health.current
			strike(enemy, 20.0, 0.0, {"swing_id": HitData.next_swing_id(), "move": &"slash_a"})
			dealt.append(before - enemy.health.current)
		var before: float = enemy.health.current
		strike(enemy, 20.0, 0.0, {"swing_id": HitData.next_swing_id(), "move": &"another"})
		check(is_equal_approx(dealt[1], 20.0) and is_equal_approx(before - enemy.health.current, 20.0), "level %d: fresh moves hurt in full" % level)
		check(is_equal_approx(dealt[3], 20.0 * GameSession.difficulty.stale_damage), "level %d: the fourth in a row does %.1f" % [level, dealt[3]])
	# Falls become rarer.
	var enemy: Enemy = await place("street_fighter", Vector2(100, 0), 2)
	enemy.health.maximum = 9000.0
	enemy.health.current = 9000.0
	var guards: Array[float] = []
	for i: int in 3:
		enemy._fall_guard = 0.0
		enemy.change_state(Enemy.State.ENGAGE)
		strike(enemy, 5.0, 200.0, {"knocks_down": true, "knockback": Vector2(300, 0), "kind": HitData.Kind.HEAVY, "swing_id": HitData.next_swing_id()})
		guards.append(enemy._fall_guard_time)
	check(guards[0] < guards[1] and guards[1] < guards[2], "every fall makes the next one harder, %s" % [guards])


func _hurt(damage: float = 2.0) -> void:
	var hit: HitData = HitData.new()
	hit.damage = damage
	hit.source = director.enemies[0]
	hit.knockback = Vector2(-60, 0)
	player.combat.hurtbox.receive(hit)


## Three blows in a row, and he always gets away.
func _test_mercy() -> void:
	var pauses: Array[float] = []
	for level: int in 3:
		await place("street_fighter", Vector2(500, 0), level)
		director.enemies[0].brain._cooldown = INF
		_hurt()
		await _until(func() -> bool: return player.state_machine.is_in(&"Ground"), 60)
		pauses.append(player.combat._safe_time)
	check(pauses[0] > pauses[1] and pauses[1] > pauses[2] and pauses[2] > 0.1, "less time to recover on harder levels, %s" % [pauses])
	await place("street_fighter", Vector2(500, 0), 2)
	director.enemies[0].brain._cooldown = INF
	for i: int in 3:
		player.combat._safe_time = 0.0
		_hurt()
		await _until(func() -> bool: return player.state_machine.is_in(&"Ground"), 60)
	check(player.combat._safe_time > PlayerCombat.REPRIEVE - 0.1, "but after three blows he is left alone, %.2f s" % player.combat._safe_time)


## Every style can be posed, and nobody is ever drawn without one.
func _test_look() -> void:
	for style: StringName in EnemySwingArt.STYLES:
		for pose: Dictionary in EnemySwingArt.STYLES[style]:
			check(pose.keys().all(func(joint: String) -> bool: return Pose.NAMES.has(joint)), "%s uses real joints" % style)
	for act: StringName in IdleArt.ACTS:
		check(IdleArt.TIMES.has(act), "%s has a length" % act)
		for i: int in 11:
			var pose: PackedFloat32Array = IdleArt.apply(Pose.make(), act, i / 10.0)
			check(pose.size() == Pose.COUNT and Array(pose).all(func(value: float) -> bool: return is_finite(value)), "%s can be posed" % act)
		check(IdleArt.apply(Pose.make(), act, 0.0) == Pose.make() and IdleArt.apply(Pose.make(), act, 1.0) == Pose.make(), "%s begins and ends at rest" % act)
	for id: String in NEW_FACES:
		var enemy: Enemy = await place(id, Vector2(200, 0), 2)
		for state: int in [Enemy.State.ENGAGE, Enemy.State.BLOCK, Enemy.State.STAGGER, Enemy.State.RALLY, Enemy.State.DODGE, Enemy.State.GETUP]:
			enemy.change_state(state)
			await frames(2)
		check(is_instance_valid(enemy), "%s can be drawn in every state" % id)

extends EncounterSuite
## The promises of the combat overhaul: blows land where the warning is and nowhere else, two kinds of warning, hands on the
## mounted gun and his own weapon on his body, two sides of every figure, attacks out of a run, the chase, fists, and
## bosses who string blows together but leave openings.

const BOSSES: Array[String] = [
	"street_enforcer", "gang_lieutenant", "warehouse_boss", "butcher", "rico", "commander_hayes", "razor", "dockmaster", "collector", "blackout", "victor_cross", "don_alessandro",
]


func run() -> void:
	seed(int(OS.get_environment("LUCK")) if OS.has_environment("LUCK") else 9)
	await load_arena()
	remove_barrels()
	_test_moves_are_honest()
	await _test_behind()
	await _test_edges()
	await _test_whole_fights()
	await _test_warning_life()
	_test_warning_art()
	await _test_mounted_gun()
	await _test_stowed()
	_test_two_sides()
	await _test_runs()
	await _test_chase()
	await _test_way_out()
	await _test_early_break()
	await _test_chains()
	_test_durability()


func _load(id: String) -> EnemyData:
	var path: String = "res://resources/enemies/%s.tres" % id
	return load(path if ResourceLoader.exists(path) else "res://resources/captains/%s.tres" % id)


func _get_captains() -> Array[String]:
	var ids: Array[String] = []
	for file: String in ResourceLoader.list_directory("res://resources/captains/"):
		ids.append(file.trim_suffix(".tres"))
	return ids


func _get_all_moves(data: EnemyData) -> Array[EnemyMove]:
	var pending: Array[EnemyMove] = data.moves + data.specials
	if data is BossData:
		for phase: BossPhase in data.phases:
			pending += phase.moves + ([phase.counter] as Array[EnemyMove])
	var found: Array[EnemyMove] = []
	while not pending.is_empty():
		var move: EnemyMove = pending.pop_back()
		if move != null and not move in found:
			found.append(move)
			pending.append_array([move.follow_up, move.alternate])
	return found


func _get_everybody() -> Array[EnemyData]:
	var all: Array[EnemyData] = []
	for file: String in ResourceLoader.list_directory("res://resources/enemies/"):
		if file.ends_with(".tres"):
			all.append(load("res://resources/enemies/" + file))
	for id: String in _get_captains():
		all.append(_load(id))
	return all


## Only what is seen to go all round goes all round.
func _test_moves_are_honest() -> void:
	for data: EnemyData in _get_everybody():
		var styles: Dictionary = {}
		for move: EnemyMove in _get_all_moves(data):
			if move.attack.both_sides:
				check(move.kind == EnemyMove.Kind.SLAM or move.style == &"spin", "%s: %s strikes to both sides and is seen to" % [data.id, move.style])
			if move.kind == EnemyMove.Kind.MELEE:
				styles[move.style] = true
				if data is BossData:
					check(move.style != &"", "%s: every blow has a movement of its own" % data.id)
		if data is BossData and data.phases[0].moves.any(func(move: EnemyMove) -> bool: return move.kind == EnemyMove.Kind.MELEE):
			check(styles.size() >= 2, "%s fights in %d ways" % [data.id, styles.size()])


## One blow against somebody who stands at `gap` in front of him, or behind when it is negative. Returns the damage.
func _take(data: EnemyData, move: EnemyMove, facing: int, gap: float) -> float:
	director.clear()
	player.respawn(SPOT)
	player.combat._safe_time = 0.0
	director._gap_left = INF
	var enemy: Enemy = director.spawn(data, SPOT + Vector2(-gap * facing, 0))
	enemy.brain._cooldown = INF
	enemy.change_state(Enemy.State.ENGAGE)
	enemy.facing = facing
	enemy.attack.move = move
	enemy.attack.direction = Vector2(facing, 0)
	enemy.attack.warning_time = 0.1
	player.combat.health.refill()
	# He has made up his mind and does not turn any more.
	enemy.attack._strike()
	enemy.facing = facing
	for i: int in ceili(move.attack.active * 60.0) + 4:
		await frames(1)
		if enemy.state != Enemy.State.STRIKE:
			break
	return player.combat.health.maximum - player.combat.health.current


## The fault that was reported: hurt while standing behind a boss.
func _test_behind() -> void:
	GameSession.set_difficulty(1)
	var tried: int = 0
	await place("street_fighter", Vector2(900, 0))
	check(await _take(get_enemy("butcher"), _get_all_moves(get_enemy("butcher"))[0], 1, 60.0) > 0.0, "the test itself can hurt him")
	for data: EnemyData in _get_everybody():
		var seen: Dictionary = {}
		for move: EnemyMove in _get_all_moves(data):
			if move.kind in [EnemyMove.Kind.SHOT, EnemyMove.Kind.LOB] or move.attack.both_sides or seen.has(move.style):
				continue
			seen[move.style] = true
			for facing: int in [1, -1]:
				for gap: float in [-6.0, -50.0, -110.0]:
					tried += 1
					check(await _take(data, move, facing, gap) == 0.0, "%s, %s, facing %d: %.0f behind him is safe" % [data.id, move.style, facing, -gap])
	print("BEHIND %d blows" % tried)
	check(tried > 300, "every kind of blow was tried, %d" % tried)


## In front of him the warning is the truth: inside its end it hurts, outside it does not.
func _test_edges() -> void:
	for id: String in ["butcher", "street_enforcer", "razor", "captain_iron", "mini_boss", "street_fighter"]:
		var data: EnemyData = _load(id)
		for move: EnemyMove in _get_all_moves(data):
			if move.kind in [EnemyMove.Kind.SHOT, EnemyMove.Kind.LOB]:
				continue
			var ground: Vector2 = AttackRegion.get_ground(move)
			check(await _take(data, move, 1, 60.0) > 0.0, "%s, %s: it hurts in front of him" % [id, move.style])
			check(await _take(data, move, 1, AttackRegion.get_span(move.attack, move.reach).y - 8.0) > 0.0, "%s, %s: up to the end" % [id, move.style])
			check(await _take(data, move, 1, ground.y + 12.0) == 0.0, "%s, %s: and not beyond it" % [id, move.style])
			if move.attack.both_sides:
				check(ground.x < 0.0 and await _take(data, move, 1, ground.x + 12.0) > 0.0 and await _take(data, move, 1, ground.x - 12.0) == 0.0, "%s, %s: on both sides as marked" % [id, move.style])


## Bosses with their own brains against the bot. Every blow that lands is compared with the ground that was marked.
func _test_whole_fights() -> void:
	var landed: Array[int] = [0]
	var wrong: Array[String] = []
	for id: String in ["butcher", "victor_cross", "captain_silas", "razor"]:
		GameSession.set_difficulty(2)
		await place("street_fighter", Vector2(900, 0), 2)
		director.clear()
		player.combat.loadout.select(&"katana")
		var boss: Enemy = director.spawn(_load(id), SPOT + Vector2(420, 0))
		director._gap_left = 0.0
		var marked: Array = [null]
		var on_hurt: Callable = func(hit: HitData, _amount: float) -> void:
			if hit.source != boss or hit.kind == HitData.Kind.RANGED or marked[0] == null:
				return
			landed[0] += 1
			var at: float = (player.global_position.x - marked[0][0]) * marked[0][1]
			if at < marked[0][2].x - 1.0 or at > marked[0][2].y + 24.0:
				wrong.append("%s %s at %.0f of %s" % [id, marked[0][3], at, marked[0][2]])
		player.combat.health.damaged.connect(on_hurt)
		var bot: FightBot = FightBot.new()
		bot.stage = arena
		bot.director = director
		bot.skill = 0.4
		add_child(bot)
		for i: int in 60 * 22:
			await get_tree().physics_frame
			player.combat.health.current = player.combat.health.maximum
			if not is_instance_valid(boss):
				break
			boss.health.current = maxf(boss.health.current, boss.health.maximum * 0.4)
			if boss.state == Enemy.State.WINDUP and boss.attack.move.kind not in [EnemyMove.Kind.SHOT, EnemyMove.Kind.LOB]:
				marked[0] = [boss.global_position.x, boss.facing, AttackRegion.get_ground(boss.attack.move), boss.attack.move.style]
		player.combat.health.damaged.disconnect(on_hurt)
		bot.set_physics_process(false)
		bot.release()
		bot.queue_free()
		await frames(2)
	print("FIGHTS %d blows of bosses landed" % landed[0])
	check(landed[0] >= 8, "bosses do hit, %d times" % landed[0])
	check(wrong.is_empty(), "never outside the marked ground: %s" % [wrong.slice(0, 5)])


## It is there before the blow, points where he looks, and is gone with the attack.
func _test_warning_life() -> void:
	var boss: Enemy = await _place_boss("butcher", 170.0)
	var move: EnemyMove = _get_all_moves(boss.data).filter(func(m: EnemyMove) -> bool: return not m.can_parry and m.kind == EnemyMove.Kind.MELEE)[0]
	boss.attack.start(move)
	check(boss.state == Enemy.State.WINDUP and boss.attack.warning_time >= EnemyAttack.SHORTEST_WARNING, "a blow is announced")
	# He turns with Mabullet at first, and then no more.
	player.position.x = boss.position.x + 150.0
	await frames(2)
	check(boss.facing == 1, "the warning turns with him")
	while not boss.attack.is_locked:
		await frames(1)
	player.position.x = boss.position.x - 60.0
	player.combat.health.refill()
	# His next blow is another matter, and announced again.
	var first: int = boss.attack.starts
	while boss.state in [Enemy.State.WINDUP, Enemy.State.STRIKE] and boss.attack.starts == first:
		await frames(1)
	check(player.combat.health.current == player.combat.health.maximum, "whoever gets behind him in time is not hurt")
	boss = await _place_boss("butcher", 170.0)
	boss.attack.start(move)
	await frames(4)
	boss.stagger()
	check(boss.state != Enemy.State.WINDUP and boss.attack.move == null, "an interrupted attack takes its warning with it")


func _place_boss(id: String, gap: float) -> Enemy:
	await place("street_fighter", Vector2(3000, 0))
	director.clear()
	var boss: Enemy = director.spawn(_load(id), SPOT + Vector2(gap, 0))
	boss.brain._cooldown = INF
	boss.change_state(Enemy.State.ENGAGE)
	await frames(1)
	return boss


## Red and yellow differ in shape, not only in colour, and both cover the ground they are given.
func _test_warning_art() -> void:
	var counts: Dictionary = {}
	for is_red: bool in [true, false]:
		for facing: int in [1, -1]:
			for ground: Vector2 in [Vector2(0, 240), Vector2(-300, 300)]:
				var ink: InkBatch = InkBatch.new()
				WarningArt.paint_ground(ink, Vector2.ZERO, facing, ground, 0.95, is_red, 0.3)
				var box: Rect2 = ink.get_bounds()
				var front: float = box.end.x if facing > 0 else -box.position.x
				var back: float = -box.position.x if facing > 0 else box.end.x
				check(front > ground.y - 14.0 and front < ground.y + 26.0, "red %s, facing %d: it ends where the blow ends, %.0f of %.0f" % [is_red, facing, front, ground.y])
				check(back < 26.0 if ground.x == 0.0 else back > -ground.x - 14.0, "red %s, facing %d: and shows nothing behind him that is not there, %.0f" % [is_red, facing, back])
				counts["%s %d" % [is_red, int(ground.x)]] = ink._points.size()
	check(counts["true 0"] != counts["false 0"], "two kinds of warning with shapes of their own")


func _test_mounted_gun() -> void:
	for facing: int in [1, -1]:
		for blade: StringName in [&"katana", &"axe", &"knives", &"fists"]:
			await place("street_fighter", Vector2(-900 * facing, 0))
			player.combat.loadout.select(blade)
			player.face_towards(facing)
			var gun: MountedGun = MountedGun.new()
			gun.player = player
			arena.get_node("Actors").add_child(gun)
			gun.position.x = player.position.x + 90.0 * facing
			await frames(20)
			gun._on_taken()
			var text: String = "%s, facing %d" % [blade, facing]
			check(player.state_machine.is_in(&"Mount"), "%s: he takes the gun" % text)
			var visual: PlayerVisual = player.visual
			await frames(2)
			check(blade == &"fists" or visual._get_shown() == blade, "%s: his own weapon is put away first" % text)
			await frames(24)
			check(visual.is_on_gun() and gun._is_held(), "%s: then his hands are on it" % text)
			check(blade == &"fists" or blade in visual.get_stowed(), "%s: his weapon hangs on him" % text)
			for shot: int in 12:
				if shot % 3 == 0:
					gun.fire()
					visual.shake_arms()
				await frames(2)
				var pose: PackedFloat32Array = visual._pose
				var near: Vector2 = FigureArt.get_hand(pose, visual._look.bulk)
				var far: Vector2 = FigureArt.get_joint(pose, visual._look.bulk, &"hand", true).origin
				var support: Vector2 = near + WeaponGrip.get_support(&"mounted").rotated(pose[Pose.WEAPON])
				check(far.distance_to(support) < 3.0, "%s: the other hand is on the handle, off by %.1f" % [text, far.distance_to(support)])
				var pivot: Vector2 = near + Vector2(MountedGun.PIVOT.x, 0.0)
				var tripod: float = (gun.global_position.x - player.global_position.x) * player.facing
				check(absf(pivot.x - tripod) < 9.0 and absf(near.y - MountedGun.PIVOT.y) < 9.0, "%s: the gun stays on its tripod, %.1f and %.1f" % [text, pivot.x - tripod, near.y - MountedGun.PIVOT.y])
				check(absf(pose[Pose.WEAPON]) < 0.06, "%s: and level" % text)
			player.state_machine.change_to(&"Ground")
			await frames(30)
			check(visual._get_shown() == blade and not blade in visual.get_stowed(), "%s: and afterwards it is in his hand again" % text)
			gun.queue_free()


## Whatever he carries is either in his hand or on his body, never both and never nowhere.
func _test_stowed() -> void:
	await place("street_fighter", Vector2(900, 0))
	for blade: StringName in [&"katana", &"axe", &"knives"]:
		for gun: StringName in [&"pistol", &"rifle", &"shotgun"]:
			player.combat.loadout.select(blade)
			player.combat.loadout.select(gun)
			await frames(20)
			var visual: PlayerVisual = player.visual
			check(visual._get_shown() == blade and gun in visual.get_stowed(), "%s in hand, %s stowed" % [blade, gun])
			visual.play(&"aim")
			visual._update_weapon(0.0)
			visual._swap = 1.0
			check(visual._get_shown() == gun and blade in visual.get_stowed() and not gun in visual.get_stowed(), "%s in hand, %s stowed" % [gun, blade])
			visual.play(&"carry")
			visual._update_weapon(0.0)
			check(blade in visual.get_stowed() and gun in visual.get_stowed(), "both hands full: both stowed")
			visual.play(&"idle")
	for id: StringName in [&"katana", &"pistol", &"knives"]:
		FigureArt.faces_left = false
		var right: bool = StowedArt.is_front(id)
		FigureArt.faces_left = true
		check(StowedArt.is_front(id) != right, "%s hangs on one side of him, seen from one direction only" % id)
	FigureArt.faces_left = false


func _get_colors(id: StringName, side: float) -> PackedColorArray:
	var ink: InkBatch = InkBatch.new()
	FigureArt.draw(ink, Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO), Cast.get_look(id), Pose.make(), &"")
	return ink._colors


func _test_two_sides() -> void:
	for id: StringName in [&"mabullet", &"street_enforcer", &"captain_harpoon", &"commander_hayes", &"warden", &"gunman", &"butcher"]:
		check(_get_colors(id, 1.0) != _get_colors(id, -1.0), "%s: looking left is not the mirror image of looking right" % id)
	check(not FigureArt.faces_left, "and nothing drawn later is turned by mistake")
	var patched: FigureLook = Cast.get_look(&"captain_harpoon")
	check(HeadArt.get_eyes(patched, false) != HeadArt.get_eyes(patched, true), "a patch stays on the same eye")


func _run_in(blade: StringName, key: Key, gap: float) -> AttackData:
	var enemy: Enemy = await place("street_enforcer", Vector2(gap, 0))
	enemy.brain._cooldown = INF
	player.combat._safe_time = INF
	player.combat.loadout.select(blade)
	var seen: Array[AttackData] = []
	var note: Callable = func(attack: AttackData) -> void: seen.append(attack)
	player.combat.swing_started.connect(note)
	send_key(KEY_D, true)
	await frames(16)
	await tap_key(key)
	for i: int in 60:
		if not seen.is_empty():
			break
		await frames(1)
	send_key(KEY_D, false)
	for i: int in 90:
		if player.state_machine.is_in(&"Ground"):
			break
		await frames(1)
	player.combat.swing_started.disconnect(note)
	return seen[0] if not seen.is_empty() else null


func _test_runs() -> void:
	var looks: Dictionary = {}
	for blade: StringName in [&"katana", &"axe", &"knives", &"fists"]:
		player.combat.loadout.select(blade)
		var weapon: MeleeWeaponData = player.combat.loadout.melee
		check(await _run_in(blade, KEY_J, 700.0) == weapon.run_attack, "%s: light out of a run" % blade)
		check(await _run_in(blade, KEY_K, 700.0) == weapon.run_heavy, "%s: heavy out of a run" % blade)
		for attack: AttackData in [weapon.run_attack, weapon.run_heavy]:
			check(SwingArt.has_move(attack.animation) and not looks.has(attack.animation), "%s: %s is its own" % [blade, attack.animation])
			looks[attack.animation] = true
	player.combat.loadout.select(&"katana")
	var close: AttackData = await _run_in(&"katana", KEY_J, 215.0)
	check(close == player.combat.loadout.melee.light_combo[0], "too close for a run-up: the usual first cut, not %s" % (close.animation if close != null else &"nothing"))


## Somebody too heavy to fly stays where he is. Waiting to go after him must not keep Mabullet from getting away.
func _test_way_out() -> void:
	var enemy: Enemy = await place("butcher", Vector2(100, 0))
	enemy.brain._cooldown = INF
	player.combat._safe_time = INF
	player.combat.loadout.select(&"axe")
	player.combat.combo.count = 20
	player.combat.combo._time_left = 9.0
	player.combat.attack_request = &"light"
	player.state_machine.change_to(&"Attack")
	var state: PlayerAttackState = player.state_machine.current as PlayerAttackState
	for i: int in 200:
		if state._finished_active:
			break
		await frames(1)
	state._chain_done = true
	state._sent_away = enemy.hurtbox
	state._queued = &"light"
	state._elapsed = state.attack.get_duration() * state._scale - 0.2
	await tap_key(KEY_L)
	check(player.state_machine.is_in(&"Dodge"), "a dodge comes at once, also with a chase asked for, not %s" % player.state_machine.current.name)


## A crate can be blown up in the moment in which it is put there.
func _test_early_break() -> void:
	await place("street_fighter", Vector2(900, 0))
	var crate: Breakable = Breakable.new()
	for id: StringName in Breakable.KINDS:
		if Breakable.KINDS[id].drop != "":
			crate.kind = id
	crate.position.x = SPOT.x + 400.0
	arena.get_node("Actors").add_child(crate)
	var before: Array[Node] = arena.get_node("Actors").get_children()
	crate._break()
	var gifts: Array[Node] = arena.get_node("Actors").get_children().filter(func(node: Node) -> bool: return node is Pickup and not node in before)
	check(crate.is_broken and gifts.size() == 1 and gifts[0].player == player, ("a crate that breaks before its first tick still gives what is in it: broken %s, %d things" % [crate.is_broken, gifts.size()]))
	for gift: Node in gifts:
		gift.free()
	crate.free()


## An ender sends him away, and light goes after him.
func _test_chase() -> void:
	for blade: StringName in [&"axe", &"fists"]:
		for is_hot: bool in [true, false]:
			var enemy: Enemy = await place("street_fighter", Vector2(100, 0))
			enemy.brain._cooldown = INF
			enemy.health.maximum = 9000.0
			enemy.health.current = 9000.0
			player.combat._safe_time = INF
			player.combat.loadout.select(blade)
			player.combat.combo.count = 9 if is_hot else 0
			player.combat.combo._time_left = 9.0
			var tags: Array[String] = []
			var note: Callable = func(label: String) -> void: tags.append(label)
			player.combat.combo.tagged.connect(note)
			var seen: Array[AttackData] = []
			var swing: Callable = func(attack: AttackData) -> void: seen.append(attack)
			player.combat.swing_started.connect(swing)
			# The ender that knocks down: after two blows with the axe, after three with the fists.
			var lights: int = 2 if blade == &"axe" else 3
			for i: int in lights:
				var count: int = seen.size()
				await tap_key(KEY_J)
				for k: int in 60:
					if seen.size() > count:
						break
					await frames(1)
			await tap_key(KEY_K)
			for k: int in 60:
				if seen.size() >= lights + 1:
					break
				await frames(1)
			# One press is enough: right with the blow, or when he already stands again.
			await frames(1 if blade == &"axe" else 22)
			await tap_key(KEY_J)
			for k: int in 40:
				if "CHASE" in tags:
					break
				await frames(1)
			var before: float = enemy.health.current
			await frames(24)
			player.combat.combo.tagged.disconnect(note)
			player.combat.swing_started.disconnect(swing)
			if is_hot:
				check("CHASE" in tags, "%s: he goes after the one he sent flying, %s" % [blade, tags])
				check(enemy.health.current < before, "%s: and hits him in his flight" % blade)
			else:
				check(not "CHASE" in tags or player.combat.combo.get_tier() >= 1, "%s: only when the combo is hot" % blade)


## How bosses, captains and ordinary people string their blows.
func _test_chains() -> void:
	var report: Dictionary = {}
	for level: int in 3:
		for group: Array in [["boss", BOSSES], ["captain", _get_captains()]]:
			var longest: int = 0
			var sum: int = 0
			var count: int = 0
			var same: int = 0
			var kinds: Dictionary = {}
			for id: String in group[1]:
				var boss: Boss = await _place_boss(id, 150.0) as Boss
				GameSession.set_difficulty(level)
				boss._set_phase(mini(1, boss.get_phases().size() - 1))
				boss.change_state(Enemy.State.ENGAGE)
				for attempt: int in 12 if group[0] == "boss" else 4:
					player.combat._safe_time = INF
					boss.velocity = Vector2.ZERO
					boss.position = player.position + Vector2(140, 0)
					var moves: Array[EnemyMove] = boss.get_moves().filter(func(m: EnemyMove) -> bool: return m.kind == EnemyMove.Kind.MELEE)
					if moves.is_empty():
						break
					boss.attack.start(moves.pick_random())
					var chain: Array[EnemyMove] = [boss.attack.move]
					var starts: int = boss.attack.starts
					var most: int = 1
					var shortest: float = boss.attack.warning_time
					var recovery: float = 0.0
					for i: int in 900:
						await frames(1)
						if boss.attack.move != null and boss.attack.starts != starts:
							starts = boss.attack.starts
							same += int(boss.attack.move == chain.back())
							chain.append(boss.attack.move)
							most = boss.attack.strikes
							shortest = minf(shortest, boss.attack.warning_time)
							if not boss.attack.move.can_parry:
								check(boss.attack.warning_time >= 0.42, "%s, level %d: red is never rushed, %.2f s" % [id, level, boss.attack.warning_time])
						if boss.state == Enemy.State.RECOVER:
							recovery = boss.attack.get_recovery()
						if boss.state in [Enemy.State.ENGAGE, Enemy.State.STAGGER, Enemy.State.SCRIPTED]:
							break
					boss.attack.cancel()
					boss.change_state(Enemy.State.ENGAGE)
					longest = maxi(longest, most)
					sum += most
					count += 1
					kinds[str(chain.map(func(m: EnemyMove) -> StringName: return m.style))] = true
					check(shortest >= EnemyAttack.SHORTEST_WARNING, "%s, level %d: every blow is announced" % [id, level])
					check(recovery >= 0.45 or recovery == 0.0, "%s, level %d: and he has to breathe afterwards, %.2f s" % [id, level, recovery])
			report["%s %d" % [group[0], level]] = [longest, snappedf(sum / float(maxi(count, 1)), 0.01), kinds.size()]
			check(same <= count / 4, "%s, level %d: hardly ever the same twice in a row, %d of %d" % [group[0], level, same, count])
	print("CHAINS longest, average, kinds: %s" % [report])
	check(report["boss 0"][1] < report["boss 1"][1] and report["boss 1"][1] < report["boss 2"][1], "bosses: longer chains on harder levels")
	check(report["captain 1"][1] < report["boss 1"][1] - 0.2 and report["captain 2"][1] < report["boss 2"][1] - 0.2, "captains are clearly simpler than bosses")
	check(report["boss 2"][0] >= 4 and report["boss 2"][0] <= 6, "at most six blows, got %d" % report["boss 2"][0])
	check(report["boss 0"][0] <= 4, "Easy keeps the planned strings")


## Ordinary people fall sooner, heavy ones and bosses stand as before.
func _test_durability() -> void:
	var before: Dictionary = {"street_fighter": 112.0, "gunman": 80.0, "knifer": 96.0, "acrobat": 88.0, "assassin": 78.0, "grenadier": 108.0, "rifleman": 104.0, "shield_bearer": 140.0, "warden": 145.0, "elite_fighter": 195.0}
	for id: String in before:
		var share: float = get_enemy(id).health / float(before[id])
		check(share < 0.97 and share > 0.8, "%s: %.0f%% of what he had" % [id, share * 100.0])
	for id: String in ["bruiser", "breaker", "heavy_gunner", "mini_boss"]:
		check(get_enemy(id).health >= {"bruiser": 310.0, "breaker": 285.0, "heavy_gunner": 620.0, "mini_boss": 580.0}[id] * 0.95, "%s keeps his weight" % id)
	check(get_enemy("street_fighter").health < get_enemy("elite_fighter").health and get_enemy("elite_fighter").health < get_enemy("bruiser").health, "and the order stays")

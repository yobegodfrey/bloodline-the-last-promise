extends EncounterSuite
## Dismemberment: when it happens and when not, that it comes with the blow, how parts fall, and that nothing is left behind.

const CUTTERS: Array[StringName] = [&"axe", &"katana"]

var _layer: GoreLayer


func run() -> void:
	await load_arena()
	remove_barrels()
	_layer = get_tree().get_first_node_in_group(&"gore")
	check(_layer != null, "the arena has a layer for limbs")
	_test_tables()
	await _test_rules()
	await _test_every_enemy()
	await _test_timing()
	await _test_fall()
	await _test_finishers()
	await _test_limits()
	await _test_settings()
	arena.queue_free()
	await frames(2)
	_test_drawing()


func _blow(weapon: StringName, move: StringName, damage: float, left: float, changes: Dictionary = {}) -> HitData:
	var hit: HitData = HitData.new()
	hit.weapon = weapon
	hit.move = move
	hit.kind = HitData.Kind.HEAVY
	hit.damage = damage
	hit.health_before = left
	hit.source = player
	hit.knockback = Vector2(400, 0)
	for key: String in changes:
		hit.set(key, changes[key])
	return hit


## Every move of both blades either cuts in a known direction or is a push, a stab or a blow with the haft.
func _test_tables() -> void:
	var blunt: Array[StringName] = [&"thrust", &"k_pin", &"x_barge", &"x_butt", &"x_quake"]
	for id: StringName in CUTTERS:
		player.combat.loadout.select(id)
		var weapon: MeleeWeaponData = player.combat.loadout.melee
		var moves: Array = weapon.light_combo + weapon.heavy_combo + weapon.enders + weapon.combo_extensions + weapon.air_combo \
				+ [weapon.combo_finisher, weapon.launcher, weapon.low_attack, weapon.ground_attack, weapon.back_attack, weapon.air_heavy, weapon.dodge_attack, weapon.switch_attack, weapon.fury_attack]
		for attack: AttackData in moves:
			check(Dismemberment.WAYS.has(attack.animation) != (attack.animation in blunt), "%s: it is known how %s cuts" % [id, attack.animation])
		for way: StringName in [&"down", &"up", &"across", &"low"]:
			for cut: StringName in Dismemberment.TARGETS[id][way]:
				check(Dismemberment.PARTS.has(cut) and Dismemberment.JOINTS.has(cut) and GoreLayer.WEIGHTS.has(cut), "%s, %s: %s is complete" % [id, way, cut])
		for move: StringName in FinisherLibrary.VARIANTS[id]:
			check(not FinisherLibrary.MOVES[move].cuts.is_empty(), "%s takes something off" % move)
		check(AudioManager.get_sound(StringName("sever_%s" % id)) != null, "%s has a sound for it" % id)
	check(AudioManager.get_sound(&"limb_land") != null, "and so has the ground")
	check(FinisherLibrary.pick(&"axe", &"axe") == &"axe_fell" and FinisherLibrary.pick(&"axe", &"axe_fell") == &"axe" and FinisherLibrary.pick(&"rifle", &"") == &"rifle", "finishers take turns")


func _test_rules() -> void:
	var man: Enemy = await place("street_fighter")
	var chance: Callable = func(hit: HitData) -> float: return Dismemberment.get_chance(man, hit)
	check(chance.call(_blow(&"axe", &"x_hew", 40.0, 30.0)) > 0.5, "a heavy axe usually takes something off")
	check(chance.call(_blow(&"axe", &"x_hew", 40.0, 30.0)) < 1.0, "but not always")
	check(chance.call(_blow(&"axe", &"x_hew", 90.0, 30.0)) > chance.call(_blow(&"axe", &"x_hew", 40.0, 30.0)), "strength to spare helps")
	check(chance.call(_blow(&"axe", &"x_barge", 90.0, 5.0)) == 0.0, "a push never cuts")
	check(chance.call(_blow(&"katana", &"thrust", 90.0, 5.0)) == 0.0, "nor does a stab")
	check(chance.call(_blow(&"knives", &"n_cross", 90.0, 5.0)) == 0.0 and chance.call(_blow(&"shotgun", &"shotgun", 90.0, 5.0)) == 0.0, "nor other weapons")
	var light: Dictionary = {"kind": HitData.Kind.LIGHT}
	check(chance.call(_blow(&"katana", &"slash_a", 15.0, 14.0, light)) == 0.0, "a light blow that just suffices does not")
	var lucky: float = chance.call(_blow(&"katana", &"slash_a", 15.0, 5.0, light))
	check(lucky > 0.0 and lucky < 0.5, "with strength to spare it may")
	check(chance.call(_blow(&"katana", &"k_iai", 60.0, 5.0, {"order": 2})) == 0.0, "one swing cuts two people at most")
	check(chance.call(_blow(&"katana", &"katana", 60.0, 5.0, {"is_execution": true})) == 1.0, "a finisher always does")
	check(chance.call(_blow(&"axe", &"x_hew", 40.0, 30.0, {"source": man})) == 0.0, "only Mabullet does this")
	# Direction and height decide what.
	check(Dismemberment.get_options(man, _blow(&"katana", &"k_low", 40.0, 5.0)) == [&"shin", &"leg"], "low takes the legs")
	check(&"waist" in Dismemberment.get_options(man, _blow(&"katana", &"k_iai", 40.0, 5.0)), "across goes through the waist")
	check(not &"waist" in Dismemberment.get_options(man, _blow(&"katana", &"k_back", 40.0, 5.0, light)), "but not lightly")
	check(not &"waist" in Dismemberment.get_options(man, _blow(&"katana", &"overhead", 40.0, 5.0)), "nor from above")
	player.height = 160.0
	check(&"head" in Dismemberment.get_options(man, _blow(&"axe", &"x_low", 40.0, 5.0)), "from high up the head is what he reaches")
	player.height = 0.0
	man.height = 160.0
	check(Dismemberment.get_options(man, _blow(&"axe", &"x_hew", 40.0, 5.0)) == [&"shin", &"leg"], "and from below the legs")
	man.height = 0.0
	man.change_state(Enemy.State.KNOCKDOWN)
	check(&"leg" in Dismemberment.get_options(man, _blow(&"axe", &"x_split", 40.0, 5.0)), "someone lying down can lose a leg")


func _test_every_enemy() -> void:
	var heavy: HitData = _blow(&"axe", &"x_sweep", 90.0, 30.0)
	var seen: Dictionary = {}
	for file: String in DirAccess.get_files_at("res://resources/enemies"):
		if not ".tres" in file:
			continue
		var id: String = file.trim_suffix(".remap").get_basename()
		var data: EnemyData = get_enemy(id)
		if data.is_boss:
			seen.boss = true
			continue
		var enemy: Enemy = await place(id)
		check(not Dismemberment.get_options(enemy, heavy).is_empty(), "%s can be cut" % id)
		for cut: StringName in Dismemberment.get_options(enemy, heavy):
			check(cut != &"waist" or data.size <= Dismemberment.LARGE and data.armour <= 0.0 and data.shield <= 0.0, "%s: %s suits him" % [id, cut])
		if data.size > Dismemberment.LARGE:
			check(Dismemberment.get_chance(enemy, heavy) < Dismemberment.CHANCES[&"axe"][0], "%s has thick bones" % id)
			seen.large = true
		if data.shield > 0.0:
			check(not &"arm" in Dismemberment.get_options(enemy, _blow(&"axe", &"x_hew", 90.0, 30.0)), "%s: the shield covers his arm" % id)
			seen.shield = true
	check(seen.size() == 3, "there were large ones, shields and bosses")
	var boss: Enemy = await place("razor")
	check(Dismemberment.get_chance(boss, heavy) == 0.0, "bosses fall in their own way")


## Plays the real move with the real key. The part leaves in the tick in which the blow lands, from the place where it was.
func _test_timing() -> void:
	for id: StringName in CUTTERS:
		player.combat.loadout.select(id)
		Dismemberment.rng.seed = 5
		var cuts: int = 0
		for attempt: int in 12:
			var enemy: Enemy = await place("street_fighter")
			enemy.brain._cooldown = INF
			player.combat._safe_time = INF
			player.combat.combo.reset()
			enemy.health.current = 20.0
			var log: Array = []
			var visual: EnemyVisual = enemy.get_node("Visual")
			var note_hit: Callable = func(_t: Hurtbox, hit: HitData, _r: Hurtbox.Result) -> void: log.append(["hit", Engine.get_physics_frames(), hit])
			player.combat.hit_landed.connect(note_hit)
			enemy.severed.connect(func(cut: StringName, _h: HitData) -> void:
				var joint: Vector2 = visual.global_transform * visual._get_base() * FigureArt.get_joint(visual._cut_pose, visual._look.bulk, Dismemberment.JOINTS[cut]).origin
				log.append(["cut", Engine.get_physics_frames(), cut, joint, _layer._pieces.back().at, player.combat.hitbox.is_open]))
			await tap_key(KEY_K)
			for i: int in 60:
				await frames(1)
				if enemy.health.is_dead():
					break
			player.combat.hit_landed.disconnect(note_hit)
			check(enemy.health.is_dead(), "%s: the blow kills" % id)
			if enemy.cut == &"":
				continue
			cuts += 1
			check(log[0][0] == "cut" and log[1][0] == "hit" and log[0][1] == log[1][1], "%s: %s comes off in the tick of the hit" % [id, enemy.cut])
			check(log[0][5], "%s: while the blade is passing" % id)
			check(log[0][3].distance_to(log[0][4]) < 60.0, "%s: from where it was on the body" % id)
			check(visual._parts == FigureArt.WHOLE & ~int(Dismemberment.PARTS[enemy.cut]), "%s: and the body goes without it" % id)
			check(enemy.state == Enemy.State.DEAD and visual.visible, "%s: which falls instead of vanishing" % id)
		check(cuts >= 3 and cuts < 12, "%s: some die whole and some do not, %d of 12" % [id, cuts])


func _throw(cut: StringName, weapon: StringName, at: Vector2, way: float = 1.0) -> void:
	_layer.throw_piece(cut, Transform2D(0.0, Vector2(-1, 1), 0.0, at), Cast.get_look(&"street_fighter"), Pose.make(), &"", _blow(weapon, &"x_hew", 40.0, 5.0), way)


func _test_fall() -> void:
	_layer._pieces.clear()
	for cut: StringName in Dismemberment.PARTS:
		_throw(cut, &"axe", Vector2(1500, 860))
		var piece: GoreLayer.Piece = _layer._pieces.back()
		var start: float = piece.at.x
		await frames(110)
		check(piece.is_resting, "%s comes to rest" % cut)
		check(piece.at.x > start + 20.0 and piece.at.x < start + 900.0, "%s flies with the blow, %d" % [cut, piece.at.x - start])
		check(absf(piece.at.y + piece.thickness - 860.0) < 26.0, "%s lies on the ground, at %d" % [cut, piece.at.y])
	# The katana lets go a moment later, and more gently.
	_layer._pieces.clear()
	_throw(&"head", &"axe", Vector2(1500, 860))
	_throw(&"head", &"katana", Vector2(1500, 860))
	await frames(4)
	var hacked: GoreLayer.Piece = _layer._pieces[0]
	var sliced: GoreLayer.Piece = _layer._pieces[1]
	check(sliced.slide > 0.0 and absf(sliced.at.x - 1500.0) < absf(hacked.at.x - 1500.0), "a clean cut slides before it falls")
	# Boxes stop them and carry them.
	var box: Ledge = Ledge.new()
	box.width = 160.0
	box.height = 130.0
	box.position.x = 1900.0
	arena.get_node("Actors").add_child(box)
	_layer._pieces.clear()
	_throw(&"arm", &"axe", Vector2(1780, 860))
	var arm: GoreLayer.Piece = _layer._pieces.back()
	arm.at.y = 840.0
	arm.speed = Vector2(700, 0)
	await frames(90)
	check(arm.at.x < 1820.0, "a box stops an arm, at %d" % arm.at.x)
	# However fast they come down, and wherever they are in a tick.
	for i: int in 10:
		_throw(&"arm", &"axe", Vector2(1900, 500.0 + i * 13.0))
		_layer._pieces.back().speed = Vector2(0.0, i * 260.0)
	await frames(150)
	for i: int in 10:
		arm = _layer._pieces[-1 - i]
		check(arm.is_resting and arm.at.y < 860.0 - 90.0, "or it lies on top, at %d" % arm.at.y)
	box.queue_free()
	await frames(2)


func _test_finishers() -> void:
	for id: StringName in CUTTERS:
		player.combat.loadout.select(id)
		var seen: Dictionary = {}
		for i: int in 2:
			var enemy: Enemy = await place("street_fighter", Vector2(130, 0))
			enemy.brain._cooldown = INF
			player.combat._safe_time = INF
			enemy.health.current = 5.0
			enemy.stagger(1.4)
			await frames(2)
			await tap_key(KEY_K)
			var state: PlayerExecuteState = player.state_machine.current as PlayerExecuteState
			check(state != null, "%s: the finisher begins" % id)
			if state == null:
				continue
			seen[state.move_id] = true
			while not enemy.health.is_dead():
				check(enemy.cut == &"", "%s: he is whole until the last blow" % id) if enemy.time < 0.05 else null
				await frames(1)
			var last: float = FinisherLibrary.MOVES[state.move_id].beats.back()[0]
			check(absf(state.get_share() - last) < 0.05, "%s: it comes with the last beat, %.2f" % [state.move_id, state.get_share()])
			check(enemy.cut in FinisherLibrary.MOVES[state.move_id].cuts, "%s: takes off %s" % [state.move_id, enemy.cut])
			var piece: GoreLayer.Piece = _layer._pieces.back()
			var way: float = signf(piece.speed.x)
			var from: float = enemy.position.x
			for k: int in 120:
				if player.state_machine.is_in(&"Ground"):
					break
				await frames(1)
			check(way == signf(from - player.position.x), "%s: and it does not fly at Mabullet" % state.move_id)
		check(seen.size() == 2, "%s has two finishers in turn" % id)


func _test_limits() -> void:
	_layer._pieces.clear()
	for i: int in 40:
		_throw([&"head", &"arm", &"leg"][i % 3], &"axe", Vector2(1500, 860))
	check(_layer.count() == GoreLayer.MOST, "there are never more than %d" % GoreLayer.MOST)
	SettingsManager.set_value(&"performance_mode", true)
	_layer._pieces.clear()
	for i: int in 40:
		_throw(&"arm", &"axe", Vector2(1500, 860))
	check(_layer.count() == GoreLayer.MOST_THRIFTY, "and fewer on weak phones")
	SettingsManager.set_value(&"performance_mode", false)
	var blood: BloodLayer = get_tree().get_first_node_in_group(&"blood")
	check(blood._drops.size() <= BloodLayer.MOST_DROPS, "blood keeps its limit")
	await frames(int(GoreLayer.LIFETIME * 60.0) + 10)
	check(_layer.count() == 0, "all of it is cleared away")
	check(_layer._spare.size() <= GoreLayer.MOST * 3, "and kept for the next time")
	var enemy: Enemy = await place("street_fighter")
	enemy.health.current = 1.0
	enemy.cut = &""
	Dismemberment.rng.seed = 1
	enemy.hurtbox.receive(_blow(&"katana", &"katana", 50.0, 1.0, {"is_execution": true}))
	check(enemy.cut == &"head", "he loses his head")
	await frames(int(enemy.get_dead_time() * 60.0) + 5)
	check(not is_instance_valid(enemy), "and the body is cleared away, too")


func _test_settings() -> void:
	for key: StringName in [&"blood", &"dismemberment"]:
		SettingsManager.set_value(key, false)
		var enemy: Enemy = await place("street_fighter")
		enemy.health.current = 1.0
		enemy.hurtbox.receive(_blow(&"katana", &"katana", 50.0, 1.0, {"is_execution": true}))
		check(enemy.health.is_dead() and enemy.cut == &"", "without %s nobody is cut" % key)
		SettingsManager.set_value(key, true)


## Body and part together are the whole figure: nothing is drawn twice, and nothing is lost.
func _test_drawing() -> void:
	var canvas: Node2D = Node2D.new()
	add_child(canvas)
	var ink: InkBatch = InkBatch.new()
	var look: FigureLook = Cast.get_look(&"street_fighter")
	var counts: Dictionary = {}
	for cut: StringName in Dismemberment.PARTS:
		for parts: int in [FigureArt.WHOLE & ~int(Dismemberment.PARTS[cut]), Dismemberment.PARTS[cut]]:
			for facing: float in [1.0, -1.0]:
				ink.begin(canvas)
				FigureArt.draw(ink, Transform2D(0.0, Vector2(facing, 1.0), 0.0, Vector2.ZERO), look, Pose.make(), &"machete", 0.0, &"shocked", &"", NAN, {"parts": parts})
				counts[[cut, parts]] = ink.get_mark()
				check(ink.get_mark() > 50, "%s: part %d is drawn" % [cut, parts])
	ink.begin(canvas)
	FigureArt.draw(ink, Transform2D.IDENTITY, look, Pose.make(), &"machete", 0.0, &"shocked")
	for key: Array in counts:
		check(counts[key] < ink.get_mark(), "%s: less than the whole" % key[0])
	var pose: PackedFloat32Array = Pose.make({"lean": 0.4, "arm_f": 1.2, "elbow_f": 0.6})
	check(FigureArt.get_joint(pose, 1.2, &"hand").origin.distance_to(FigureArt.get_hand(pose, 1.2)) < 0.01, "joints are where the drawing has them")
	canvas.queue_free()

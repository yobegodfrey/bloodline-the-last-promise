extends EncounterSuite
## Hands, weapons and barrels: every hand reaches what it holds, every barrel lies on the line of its shot, no two guns look
## alike, and all of it stays together while people move.

const GUNS: Array[StringName] = [&"pistol", &"rifle", &"shotgun", &"revolver", &"hand_cannon", &"smg", &"battle_rifle", &"machine_gun"]
const OWN: Array[StringName] = [&"pistol", &"rifle", &"shotgun"]
const BLADES: Array[StringName] = [&"katana", &"axe", &"knives"]
## Who carries what, so each can be told from afar.
const OWNERS: Dictionary = {"gunman": &"revolver", "gang_lieutenant": &"hand_cannon", "rico": &"smg", "rifleman": &"battle_rifle", "heavy_gunner": &"machine_gun"}
const CELL: float = 4.0

var _effects: Array = []


func run() -> void:
	seed(4)
	await load_arena()
	remove_barrels()
	_test_data()
	_test_silhouettes()
	_test_reach()
	_test_sides()
	_test_loading()
	for side: int in [1, -1]:
		for id: StringName in OWN:
			await _test_shots(id, side)
		for id: StringName in BLADES:
			await _test_blade(id, side)
	await _test_changing()
	await _test_reload_in_play()
	for id: String in OWNERS:
		for side: int in [1, -1]:
			await _test_enemy(id, side)


func _test_data() -> void:
	for path: String in DirAccess.get_files_at("res://resources/enemies"):
		if not path.contains(".tres"):
			continue
		var data: EnemyData = load("res://resources/enemies/" + path.trim_suffix(".remap"))
		if data.weapon != &"":
			check(WeaponGrip.GRIPS.has(data.weapon), "%s: a hand can hold a %s" % [data.id, data.weapon])
	for weapon: StringName in EnemyVisual.WEAPONS.values():
		check(weapon == &"" or WeaponGrip.GRIPS.has(weapon), "a hand can hold a %s" % weapon)
	for id: StringName in GUNS:
		check(WeaponGrip.is_gun(id) and ShotEffect.FLASHES.has(id), "%s has a barrel and a flash" % id)
		var box: Rect2 = WeaponArt.get_bounds(id)
		var muzzle: Vector2 = WeaponGrip.get_grip(id).muzzle
		check(absf(box.end.x - muzzle.x) < 6.0, "%s: the flash starts where the drawn barrel ends, %.0f and %.0f" % [id, box.end.x, muzzle.x])
		check(muzzle.y > box.position.y and muzzle.y < 0.0, "%s: and above the hand" % id)


## The share of ground two outlines have in common has to stay small.
func _test_silhouettes() -> void:
	var shapes: Dictionary = {}
	for id: StringName in GUNS:
		shapes[id] = _get_cells(id)
	for i: int in GUNS.size():
		for k: int in range(i + 1, GUNS.size()):
			var a: Dictionary = shapes[GUNS[i]]
			var b: Dictionary = shapes[GUNS[k]]
			var common: int = a.keys().filter(func(cell: Vector2i) -> bool: return b.has(cell)).size()
			var share: float = float(common) / (a.size() + b.size() - common)
			check(share < 0.78, "%s and %s have different outlines, %.2f in common" % [GUNS[i], GUNS[k], share])


func _get_cells(id: StringName) -> Dictionary:
	var ink: InkBatch = InkBatch.new()
	WeaponArt.draw(ink, Transform2D.IDENTITY, id)
	var cells: Dictionary = {}
	for i: int in range(0, ink._points.size(), 3):
		var corners: PackedVector2Array = ink._points.slice(i, i + 3)
		var box: Rect2 = Rect2(corners[0], Vector2.ZERO).expand(corners[1]).expand(corners[2])
		for x: int in range(floori(box.position.x / CELL), ceili(box.end.x / CELL) + 1):
			for y: int in range(floori(box.position.y / CELL), ceili(box.end.y / CELL) + 1):
				if Geometry2D.point_is_inside_triangle(Vector2(x, y) * CELL, corners[0], corners[1], corners[2]):
					cells[Vector2i(x, y)] = true
	return cells


## Facing left no thumb is ever seen. Facing right there is a thumb, and of the fingers only the tips.
func _test_sides() -> void:
	for hold: StringName in HandArt.LEFT:
		check(not HandArt.LEFT[hold].has("thumb") and HandArt.LEFT[hold].fingers.size() >= 3, "%s, left: fingers and no thumb" % hold)
		var right: Dictionary = HandArt.RIGHT[hold]
		check(right.has("thumb") or hold == &"aid", "%s, right: a thumb" % hold)
		for finger: Array in right.fingers:
			check(finger.size() == 2 and (finger[0] as Vector2).distance_to(finger[1]) <= 4.5, "%s, right: only the tip of a finger" % hold)
	for id: StringName in WeaponGrip.GRIPS:
		var grip: Dictionary = WeaponGrip.get_grip(id)
		check(HandArt.get_config(grip.hold, true) != HandArt.get_config(grip.hold, false) and HandArt.RIGHT[grip.hold].has("thumb"), "%s: held differently on either side, with a thumb on the right" % id)
		check(not grip.has("over") or HandArt.LEFT.has(grip.over) and HandArt.RIGHT.has(grip.over), "%s: the other hand as well" % id)
		# A figure that is mirrored by its node looks like one that is mirrored while it is drawn.
		var pose: PackedFloat32Array = Pose.make()
		var look: FigureLook = Cast.get_look(&"mabullet")
		var flip: Transform2D = Transform2D(0.0, Vector2(-1, 1), 0.0, Vector2.ZERO)
		var inks: Array[InkBatch] = [InkBatch.new(), InkBatch.new(), InkBatch.new()]
		FigureArt.draw(inks[0], flip, look, pose, id)
		FigureArt.draw(inks[1], Transform2D.IDENTITY, look, pose, id, 0.0, &"determined", &"", NAN, {"is_mirrored": true})
		FigureArt.draw(inks[2], Transform2D.IDENTITY, look, pose, id)
		check(inks[0]._colors == inks[1]._colors and inks[0]._colors != inks[2]._colors, "%s: left is not right turned round" % id)


## Aimed at any angle a shot can take, both hands are on the gun and the barrel is on the line.
func _test_reach() -> void:
	for id: StringName in GUNS:
		var grip: Dictionary = WeaponGrip.get_grip(id)
		var off_line: float = 0.0
		var slipped: float = 0.0
		var look: FigureLook = Cast.get_look(&"mabullet")
		for step: int in 9:
			var angle: float = lerpf(-Targeting.MAX_ANGLE, Targeting.MAX_ANGLE, step / 8.0)
			var pose: PackedFloat32Array = Pose.make({"lean": 0.12 if WeaponGrip.is_long(id) else 0.04})
			GunPose.aim(pose, look.bulk, id, angle, grip.line)
			slipped = maxf(slipped, FigureArt.support(pose, look.bulk, grip.support))
			var end: Vector2 = FigureArt.get_hand(pose, look.bulk) + (grip.muzzle as Vector2).rotated(pose[Pose.WEAPON])
			off_line = maxf(off_line, end.distance_to(GunPose.get_muzzle(id, angle, grip.line)))
		check(off_line < 1.0, "%s: the barrel is on the line at every angle, %.1f off" % [id, off_line])
		check(slipped < WeaponGrip.SLIP, "%s: both hands reach it at every angle, %.1f short" % [id, slipped])
		for is_running: bool in [false, true]:
			var carried: PackedFloat32Array = Pose.stride(1.0, 0.85, 0.25) if is_running else Pose.make()
			if WeaponGrip.is_long(id):
				GunPose.carry(carried, look.bulk, id, is_running)
				check(WeaponGrip.attach(carried, look.bulk, id), "%s: carried with both hands, running %s" % [id, is_running])


## Magazines and shells: the hand really goes to the gun, and the gun is loaded at the end.
func _test_loading() -> void:
	for id: StringName in OWN:
		var seen: Array[StringName] = []
		var was_empty: bool = false
		var jump: float = 0.0
		var before: Vector2 = Vector2.INF
		for step: int in 121:
			var pose: PackedFloat32Array = Pose.make({"lean": 0.1})
			var detail: Dictionary = GunPose.load_up(pose, 1.12, id, step / 120.0)
			var near: float = pose[Pose.ARM_F]
			var hand: Vector2 = Vector2.from_angle(PI * 0.5 - pose[Pose.ARM_B]) * FigureArt.UPPER_ARM + Vector2.from_angle(PI * 0.5 - pose[Pose.ARM_B] - pose[Pose.ELBOW_B]) * FigureArt.FOREARM
			if before != Vector2.INF:
				jump = maxf(jump, hand.distance_to(before))
			before = hand
			was_empty = was_empty or not detail.is_loaded
			if detail.held != &"" and not detail.held in seen:
				seen.append(detail.held)
			if step == 120:
				check(detail.is_loaded and detail.held == &"" and detail.action < 0.01 and is_finite(near), "%s: loaded and closed at the end" % id)
		check(seen == ([&"shell"] if id == &"shotgun" else [StringName("mag_" + String(id))]), "%s: the right thing is in his hand, %s" % [id, seen])
		check(was_empty == (id != &"shotgun"), "%s: the old magazine comes out" % id)
		check(jump < 24.0, "%s: the hand never jumps, %.1f" % [id, jump])


func _test_shots(id: StringName, side: int) -> void:
	var enemy: Enemy = await place("street_fighter", Vector2(420 * side, 0))
	enemy.set_physics_process(false)
	enemy.health.maximum = 9000.0
	enemy.health.current = 9000.0
	player.combat.loadout.select(id)
	player.facing = side
	_effects.clear()
	var record: Callable = func(_w: RangedWeaponData, muzzle: Vector2, ends: PackedVector2Array) -> void:
		_effects.append([muzzle, player.visual.get_drawn_muzzle(), ends])
	player.combat.gun.fired.connect(record)
	var slipped: int = 0
	send_key(KEY_I, true)
	for i: int in 90:
		await frames(1)
		var age: float = player.visual._shot_age
		if player.visual.animation == &"shoot" and age > 0.09:
			slipped += int(player.visual._support < 0.95 or not _is_held(player.visual._pose, player.visual._look, id, player.visual._detail.action))
		if not _effects.is_empty() and _effects[-1].size() == 3 and age > 0.0 and age < 0.05:
			_effects[-1].append(player.visual.get_drawn_muzzle())
	send_key(KEY_I, false)
	player.combat.gun.fired.disconnect(record)
	var how: String = "%s, side %d" % [id, side]
	check(not _effects.is_empty(), "%s: it fires" % how)
	var seen: int = 0
	for shot: Array in _effects:
		if shot.size() < 4:
			continue
		seen += 1
		var drawn: Transform2D = shot[3]
		check((shot[0] as Vector2).distance_to(drawn.origin) < 28.0, "%s: the flash is at the barrel, %.0f away" % [how, (shot[0] as Vector2).distance_to(drawn.origin)])
		check(signf(shot[2][0].x - shot[0].x) == side and signf(drawn.x.x) == side, "%s: gun and trail point the same way" % how)
	check(seen > 0, "%s: and it was looked at" % how)
	check(slipped == 0, "%s: both hands stay on it, %d slips" % [how, slipped])


func _is_held(pose: PackedFloat32Array, look: FigureLook, id: StringName, action: float = 0.0) -> bool:
	return FigureArt.support(pose.duplicate(), look.bulk, WeaponGrip.get_support(id, action)) < WeaponGrip.SLIP + 2.0


## On foot, in the air, rolling and striking: the hand never lets go, and the blade never leaves it.
func _test_blade(id: StringName, side: int) -> void:
	var enemy: Enemy = await place("street_fighter", Vector2(900 * side, 0))
	enemy.set_physics_process(false)
	player.combat.loadout.select(id)
	player.facing = side
	await frames(30)
	var held: Dictionary = {}
	var broken: int = 0
	var turned: int = 0
	for action: Array in [[KEY_D if side > 0 else KEY_A, 20], [KEY_SPACE, 40], [KEY_J, 24], [KEY_J, 24], [KEY_K, 40], [KEY_L, 40]]:
		send_key(action[0], true)
		for i: int in action[1]:
			await frames(1)
			held[player.visual._get_shown()] = true
			turned += int(player.visual._detail.get("is_mirrored", false) != (player.visual.scale.x < 0.0))
			for joint: float in player.visual._pose:
				broken += int(not is_finite(joint))
			if i == 5 and action[0] != KEY_D and action[0] != KEY_A:
				send_key(action[0], false)
		send_key(action[0], false)
	check(held.keys() == [id], "%s, side %d: it stays in his hand through everything, %s" % [id, side, held.keys()])
	check(turned <= 2, "%s, side %d: the hand of this side is shown, %d wrong" % [id, side, turned])
	check(broken == 0, "%s, side %d: and no joint breaks" % [id, side])


## Drawing a gun and changing blades can be seen, and never delays a shot.
func _test_changing() -> void:
	var enemy: Enemy = await place("street_fighter", Vector2(500, 0))
	enemy.set_physics_process(false)
	player.combat.loadout.select(&"katana")
	await frames(40)
	player.combat.loadout.select(&"axe")
	await frames(3)
	check(player.visual._swap < 1.0 and player.visual._get_shown() == &"katana", "the old blade is put away first")
	await frames(20)
	check(player.visual._swap >= 1.0 and player.visual._get_shown() == &"axe", "then the new one is there")
	player.combat.loadout.select(&"pistol")
	var rounds: int = player.combat.loadout.get_magazine()
	send_key(KEY_I, true)
	var waited: int = 0
	while player.combat.loadout.get_magazine() == rounds and waited < 30:
		await frames(1)
		waited += 1
	send_key(KEY_I, false)
	await frames(1)
	check(waited <= 5, "a shot never waits for the draw, %d frames" % waited)
	check(player.visual._get_shown() == &"pistol" and player.visual._swap >= 1.0, "and the gun is up when it comes")


func _test_reload_in_play() -> void:
	for id: StringName in OWN:
		var enemy: Enemy = await place("street_fighter", Vector2(900, 0))
		enemy.set_physics_process(false)
		player.combat.loadout.select(id)
		player.combat.loadout._magazines[id] = 1
		await frames(2)
		await tap_key(KEY_R)
		var held: Dictionary = {}
		var littered: bool = false
		for i: int in 150:
			await frames(1)
			held[player.visual._detail.get("held", &"")] = true
			littered = littered or not player.visual._litter.is_empty()
		check(held.size() == 2, "%s: something goes from the belt into the gun, %s" % [id, held.keys()])
		check(littered == (id != &"shotgun"), "%s: the empty magazine falls to the ground" % id)
		check(player.combat.loadout.get_magazine() == player.combat.loadout.ranged.magazine, "%s: and it is loaded" % id)


func _test_enemy(id: String, side: int) -> void:
	var enemy: Enemy = await place(id, Vector2(520 * side, 0))
	var visual: EnemyVisual = enemy.get_node("Visual")
	var how: String = "%s, side %d" % [id, side]
	check(visual._weapon == OWNERS[id], "%s has a gun of his own, %s" % [how, visual._weapon])
	enemy.brain._cooldown = INF
	player.combat._safe_time = INF
	await frames(30)
	if WeaponGrip.is_long(visual._weapon):
		check(_is_held(visual._pose, visual._look, visual._weapon), "%s: carried with both hands" % how)
	var moves: Array = enemy.data.moves.filter(func(item: EnemyMove) -> bool: return item.kind == EnemyMove.Kind.SHOT)
	if moves.is_empty():
		moves = [load("res://resources/enemies/gunman.tres").moves.filter(func(item: EnemyMove) -> bool: return item.kind == EnemyMove.Kind.SHOT)[0]]
	enemy.attack.start(moves[0])
	var shots: int = 0
	var worst: float = 0.0
	var tilt: float = 0.0
	for i: int in 200:
		var before: float = visual._shot_age
		await frames(1)
		if enemy.state == Enemy.State.WINDUP and enemy.attack.is_locked:
			# Ready to fire: this is where the bullet will come from.
			var grip: Dictionary = WeaponGrip.get_grip(visual._weapon)
			var end: Vector2 = FigureArt.get_hand(visual._pose, visual._look.bulk) + (grip.muzzle as Vector2).rotated(visual._pose[Pose.WEAPON])
			worst = (Vector2(end.x * enemy.facing, end.y) * enemy.data.size - Vector2(0, enemy.height)).distance_to(visual.get_muzzle())
			tilt = absf(wrapf(visual._pose[Pose.WEAPON] - visual._get_tilt(), -PI, PI))
		shots += int(visual._shot_age < before)
		if enemy.state == Enemy.State.RECOVER:
			break
	check(shots >= 1, "%s: he fires, and the gun kicks, %d" % [how, shots])
	check(worst < 5.0 and tilt < 0.06, "%s: the bullet leaves the drawn barrel, %.1f away and %.2f turned" % [how, worst, tilt])

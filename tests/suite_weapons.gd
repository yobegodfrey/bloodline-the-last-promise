extends ArenaSuite
## Weapon data, guns, ammunition, aiming, and combat by touch.


func run() -> void:
	await load_arena()
	_test_data()
	for id: StringName in [&"pistol", &"rifle", &"shotgun"]:
		await _test_gun(id)
	await _test_falloff_and_cover()
	await _test_reload()
	await _test_aiming()
	await _test_touch()


func _test_data() -> void:
	var melee: Dictionary = {&"katana": [75, 95, 85, 65], &"axe": [100, 40, 65, 100], &"knives": [50, 100, 35, 45], &"fists": [45, 96, 28, 58]}
	var by_id: Dictionary = {}
	for weapon: MeleeWeaponData in combat.loadout.melee_weapons:
		by_id[weapon.id] = weapon
		var scores: Array = [weapon.damage, weapon.attack_speed, weapon.attack_range, weapon.stagger]
		check(scores == melee[weapon.id].map(func(v: int) -> float: return float(v)), "%s matches the GDD table" % weapon.id)
		var moves: Array = weapon.light_combo + weapon.heavy_combo
		moves.append_array([weapon.combo_finisher, weapon.air_light, weapon.air_heavy, weapon.dodge_attack, weapon.fury_attack])
		check(moves.all(func(m: AttackData) -> bool: return m != null and m.active > 0.0), "%s has every move" % weapon.id)
	check(by_id[&"axe"].get_damage() > by_id[&"katana"].get_damage(), "the axe hits hardest")
	check(by_id[&"katana"].get_reach() > by_id[&"axe"].get_reach(), "the katana reaches furthest")
	check(by_id[&"knives"].get_time_scale() < by_id[&"katana"].get_time_scale(), "knives are fastest")
	var ranged: Dictionary = {&"pistol": [55, 65, 80], &"rifle": [45, 95, 90], &"shotgun": [100, 35, 40]}
	for weapon: RangedWeaponData in combat.loadout.ranged_weapons:
		var scores: Array = [weapon.damage, weapon.fire_rate, weapon.fire_range]
		check(scores == ranged[weapon.id].map(func(v: int) -> float: return float(v)), "%s matches the GDD table" % weapon.id)


func _test_gun(id: StringName) -> void:
	equip_ranged(id)
	var weapon: RangedWeaponData = combat.loadout.ranged
	var shots: Array[bool] = []
	var record: Callable = func(_w: RangedWeaponData, _m: Vector2, _e: PackedVector2Array) -> void: shots.append(true)
	combat.gun.fired.connect(record)
	await setup(boss, 150)
	send_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await frames(3)
	send_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await frames(3)
	check(shots.size() == 1, "%s: a quick pull fires once" % id)
	check(combat.loadout.get_magazine() == weapon.magazine - 1, "%s: one round is used" % id)
	check(is_equal_approx(lost(boss), weapon.get_damage()), "%s: damage is %.1f, got %.1f" % [id, weapon.get_damage(), lost(boss)])
	check(is_equal_approx(combat.fury.gauge, 3.0), "%s: one shot pays the gauge once, whatever its pellets" % id)

	shots.clear()
	await setup(boss, 200)
	send_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await frames(60)
	send_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await frames(2)
	var expected: Vector2i = Vector2i(8, 10) if weapon.automatic else Vector2i(1, 1)
	check(shots.size() >= expected.x and shots.size() <= expected.y, "%s: holding for a second fires %d" % [id, shots.size()])
	check(await wait_for(&"Ground"), "%s: the gun is lowered afterwards" % id)
	combat.gun.fired.disconnect(record)


func _shot_damage(distance: float) -> float:
	await setup(boss, distance)
	combat.gun.fire(Vector2.RIGHT)
	return lost(boss)


func _test_falloff_and_cover() -> void:
	equip_ranged(&"shotgun")
	var near: float = await _shot_damage(120)
	var far: float = await _shot_damage(520)
	check(far < near * 0.5 and far > 0.0, "the shotgun fades with distance, %.1f to %.1f" % [near, far])
	check(await _shot_damage(640) == 0.0, "and stops at its range")
	var barrel: ExplosiveBarrel = arena.get_node("Actors/BarrelA")
	await setup(boss, 900)
	barrel.position = SPOT + Vector2(300, 0)
	combat.gun.fire(Vector2.RIGHT)
	check(barrel.get_node("Health").is_dead(), "a shot sets off a barrel")
	barrel.position = Vector2(3400, 700)
	await frames(40)
	equip_ranged(&"rifle")
	check(await _shot_damage(900) > 0.0, "the rifle reaches further")
	await setup(boss, 300)
	plain.position = SPOT + Vector2(150, 0)
	combat.gun.fire(Vector2.RIGHT)
	check(lost(plain) > 0.0 and lost(boss) == 0.0, "the nearest target stops the shot")
	await setup(boss, 600)
	var crate: Node2D = arena.get_node("Actors/CrateA")
	crate.position = SPOT + Vector2(300, 0)
	await frames(2)
	combat.gun.fire(Vector2.RIGHT)
	check(lost(boss) == 0.0, "a crate is cover")
	crate.position = Vector2(3300, 700)
	await frames(2)


func _test_reload() -> void:
	equip_ranged(&"pistol")
	var loadout: WeaponLoadout = combat.loadout
	await setup(boss, 200)
	loadout._magazines[&"pistol"] = 4
	send_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await frames(2)
	await tap_button(JOY_BUTTON_X)
	send_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	check(state() == &"Reload", "LT + X reloads")
	await tap_button(JOY_BUTTON_B)
	check(state() == &"Dodge" and loadout.get_magazine() == 4, "a cancelled reload adds nothing")
	await wait_for(&"Ground")
	await tap_key(KEY_R)
	await wait_for(&"Ground")
	check(loadout.get_magazine() == 12 and loadout.get_reserve() == 52, "a finished reload moves 8 rounds")
	await tap_key(KEY_R)
	check(state() == &"Ground", "a full magazine does not reload")

	loadout._magazines[&"pistol"] = 0
	loadout._reserves[&"pistol"] = 5
	await tap_key(KEY_I)
	check(state() == &"Reload", "firing an empty gun reloads")
	await wait_for(&"Ground")
	check(loadout.get_magazine() == 5 and loadout.get_reserve() == 0, "a short reserve is used up exactly")
	loadout._magazines[&"pistol"] = 0
	var clicks: Array[bool] = []
	combat.gun_empty.connect(func() -> void: clicks.append(true))
	await tap_key(KEY_I)
	check(clicks.size() == 1 and lost(boss) == 0.0, "no ammunition at all just clicks")
	await wait_for(&"Ground")
	send_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await frames(2)
	await tap_button(JOY_BUTTON_LEFT_SHOULDER)
	send_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await wait_for(&"Ground")
	check(loadout.ranged.id == &"rifle" and loadout.get_magazine() == 30 and loadout.melee.id == &"katana", "LT and LB switch the gun, each with its own ammunition")
	await tap_button(JOY_BUTTON_RIGHT_SHOULDER)
	check(loadout.melee.id == &"axe" and loadout.ranged.id == &"rifle", "RB takes the next blade")
	await tap_button(JOY_BUTTON_LEFT_SHOULDER)
	check(loadout.melee.id == &"katana" and loadout.ranged.id == &"rifle", "LB the one before")


func _test_aiming() -> void:
	var targeting: Targeting = combat.targeting
	await setup(boss, 500)
	boss.height = 180.0
	boss.hurtbox.elevation = 180.0
	check(targeting.get_shot_direction(1200.0).y < -0.1, "shots bend gently toward someone higher up")
	boss.height = 0.0
	await setup(boss, -400)
	check(targeting.get_shot_direction(1200.0) == Vector2.RIGHT, "but never turn him around")
	await tap_button(JOY_BUTTON_RIGHT_STICK)
	check(targeting.locked == boss.hurtbox, "R3 locks on")
	check(targeting.get_shot_direction(1200.0).x < 0.0 and player.facing == -1, "a lock turns him to the target")
	send_axis(JOY_AXIS_RIGHT_X, 1.0)
	send_axis(JOY_AXIS_RIGHT_Y, -0.9)
	await frames(2)
	var manual: Vector2 = targeting.get_shot_direction(1200.0)
	check(manual.x > 0.0 and manual.y < -0.3, "the right stick overrides the lock")
	check(absf(manual.angle()) <= Targeting.MAX_ANGLE + 0.01, "aim stays near horizontal")
	send_axis(JOY_AXIS_RIGHT_X, 0.0)
	send_axis(JOY_AXIS_RIGHT_Y, 0.0)
	await frames(2)
	boss.health.current = 0.0
	await frames(2)
	check(targeting.locked == null, "a dead target releases the lock")


func _button(action: StringName) -> Vector2:
	for button: TouchButton in arena.touch.buttons:
		if button.action == action:
			return button.position
	return Vector2.ZERO


func _tap(action: StringName) -> void:
	send_touch(1, _button(action), true)
	await frames(2)
	send_touch(1, _button(action), false)
	await frames(2)


func _test_touch() -> void:
	equip_melee(&"katana")
	equip_ranged(&"pistol")
	await setup(boss)
	send_touch(0, Vector2(900, 300), true)
	send_touch(0, Vector2(900, 300), false)
	await frames(3)
	await _tap(&"attack_light")
	await wait_for(&"Ground")
	check(is_equal_approx(lost(boss), 15.0 * combat.loadout.melee.light_combo[0].damage), "touch: light attack hits")
	for expected: StringName in [&"axe", &"knives", &"fists", &"katana"]:
		await _tap(&"switch_melee")
		check(combat.loadout.melee.id == expected, "touch: switches to %s" % expected)
	for expected: StringName in [&"rifle", &"shotgun", &"pistol"]:
		await _tap(&"switch_ranged")
		check(combat.loadout.ranged.id == expected, "touch: switches to %s" % expected)

	await setup(boss, 400)
	var ends: Array[PackedVector2Array] = []
	combat.gun.fired.connect(func(_w: RangedWeaponData, _m: Vector2, e: PackedVector2Array) -> void: ends.append(e))
	await _tap(&"shoot")
	check(ends.size() == 1 and lost(boss) > 0.0, "touch: tapping Shoot fires with assistance")
	await wait_for(&"Ground")
	send_touch(1, _button(&"shoot"), true)
	send_drag(1, _button(&"shoot") + Vector2(-90, 0))
	await frames(4)
	check(player.facing == -1, "touch: dragging from Shoot aims the other way")
	send_touch(1, _button(&"shoot"), false)
	await frames(2)
	check(player.input.get_aim() == Vector2.ZERO, "touch: letting go stops aiming")
	await wait_for(&"Ground")

	combat.loadout._magazines[&"pistol"] = 1
	await _tap(&"reload")
	check(state() == &"Reload", "touch: reload button")
	await wait_for(&"Ground")
	await setup(boss, 200)
	combat.fury.add(100.0)
	await _tap(&"ghost_fury")
	check(state() == &"Fury", "touch: Ghost Fury")
	await wait_for(&"Ground")
	check(lost(boss) > 50.0, "touch: and it lands")

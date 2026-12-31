extends ArenaSuite
## Melee, defence, reactions, Ghost Fury and impact feedback.


func run() -> void:
	await load_arena()
	for id: StringName in [&"katana", &"axe", &"knives", &"fists"]:
		await _test_melee_weapon(id)
	await _test_hit_volumes()
	await _test_interruption()
	await _test_air_and_dodge_attacks()
	await _test_dodge_and_parry()
	await _test_reactions()
	await _test_armour()
	await _test_fury_gauge()
	await _test_fury_attack()
	await _test_feedback()
	await _test_barrel_and_pickups()


func _test_melee_weapon(id: StringName) -> void:
	equip_melee(id)
	var weapon: MeleeWeaponData = combat.loadout.melee
	await setup(boss)
	await tap_button(JOY_BUTTON_X)
	await wait_for(&"Ground")
	var expected: float = weapon.get_damage() * weapon.light_combo[0].damage
	check(is_equal_approx(lost(boss), expected), "%s: one light press hits once for %.1f, got %.1f" % [id, expected, lost(boss)])

	var seen: Array[AttackData] = []
	var record: Callable = func(attack: AttackData) -> void: seen.append(attack)
	combat.swing_started.connect(record)
	await setup(boss)
	await tap_button(JOY_BUTTON_X)
	for i: int in 200:
		if state() != &"Attack" or seen.size() >= weapon.light_combo.size():
			break
		await tap_button(JOY_BUTTON_X)
	check(seen == weapon.light_combo, "%s: mashing light plays its own %d-hit chain" % [id, weapon.light_combo.size()])
	await wait_for(&"Ground")

	seen.clear()
	await setup(boss)
	for button: JoyButton in [JOY_BUTTON_X, JOY_BUTTON_X, JOY_BUTTON_Y]:
		var before: int = seen.size()
		await tap_button(button)
		for i: int in 60:
			if seen.size() > before:
				break
			await frames(1)
	check(seen.back() == weapon.combo_finisher, "%s: light, light, heavy ends in the finisher" % id)
	var finisher: AttackData = weapon.combo_finisher
	await tap_button(JOY_BUTTON_Y)
	await wait_for(&"Ground")
	check(seen.count(finisher) == 1, "%s: the finisher cannot be chained into itself" % id)
	var chain: float = weapon.light_combo[0].damage + weapon.light_combo[1].damage
	expected = weapon.get_damage() * (chain + finisher.damage * finisher.max_hits_per_target)
	check(is_equal_approx(lost(boss), expected), "%s: multi-hit finisher lands exactly %d times, %.1f vs %.1f" % [id, finisher.max_hits_per_target, lost(boss), expected])

	check(player.position.x < boss.position.x, "%s: a full chain never slides past the enemy" % id)

	seen.clear()
	await setup(boss)
	await tap_button(JOY_BUTTON_Y)
	await wait_for(&"Ground")
	check(seen == [weapon.heavy_combo[0]], "%s: heavy starts the heavy chain" % id)
	combat.swing_started.disconnect(record)


func _light_connects(target: TrainingDummy, distance: float, depth: float) -> bool:
	await setup(target, distance, depth)
	await tap_button(JOY_BUTTON_X)
	await wait_for(&"Ground")
	return lost(target) > 0.0


func _test_hit_volumes() -> void:
	equip_melee(&"katana")
	check(await _light_connects(plain, 200, 0), "katana reaches 200 px")
	check(not await _light_connects(plain, 420, 0), "nothing hits at 420 px")
	check(not await _light_connects(plain, -150, 0), "a slash does not hit behind")
	check(await _light_connects(plain, 120, 40), "a small depth difference still hits")
	check(not await _light_connects(plain, 120, 150), "close on screen but deep in the scene misses")
	equip_melee(&"knives")
	check(not await _light_connects(plain, 260, 0), "knives are shorter than the katana")

	await setup(plain, 100)
	combat.hurtbox.elevation = 0.0
	var attack: AttackData = combat.loadout.melee.light_combo[0]
	combat.loadout.melee.open(combat.hitbox, attack)
	combat.hitbox.elevation = 400.0
	check(not combat.hitbox.overlaps(plain.hurtbox), "an attack far above misses")
	combat.hitbox.elevation = 0.0
	check(combat.hitbox.overlaps(plain.hurtbox), "the same attack at ground height hits")
	combat.hitbox.close()
	equip_melee(&"katana")


func _test_interruption() -> void:
	await setup(plain, 420)
	await tap_button(JOY_BUTTON_X)
	for i: int in 30:
		if combat.hitbox.is_open:
			break
		await frames(1)
	check(combat.hitbox.is_open, "the hitbox opens during a swing")
	strike(5.0)
	check(not combat.hitbox.is_open, "being hit closes it at once")
	check(state() == &"Hurt", "and interrupts the swing")
	plain.position = player.position + Vector2(80, 0)
	await frames(12)
	check(lost(plain) == 0.0, "an interrupted swing hits nobody")

	await setup(plain)
	await tap_button(JOY_BUTTON_X)
	await tap_button(JOY_BUTTON_B)
	check(state() in [&"Attack", &"Dodge"], "a dodge can only cut in at the very start")
	await wait_for(&"Ground")

	await setup(plain)
	combat.loadout.cycle_melee()
	equip_melee(&"axe")
	await tap_button(JOY_BUTTON_Y)
	check(not combat.can_switch(), "weapons are locked during a swing")
	await tap_button(JOY_BUTTON_RIGHT_SHOULDER)
	check(combat.loadout.melee.id == &"axe", "so the weapon does not change mid-swing")
	await wait_for(&"Ground")
	equip_melee(&"katana")


func _test_air_and_dodge_attacks() -> void:
	var seen: Array[AttackData] = []
	combat.swing_started.connect(func(attack: AttackData) -> void: seen.append(attack))
	var weapon: MeleeWeaponData = combat.loadout.melee
	await setup(plain)
	await tap_button(JOY_BUTTON_A)
	await frames(6)
	await tap_button(JOY_BUTTON_X)
	await frames(6)
	check(seen == [weapon.air_light], "light in the air is the first air attack")
	for i: int in 40:
		await tap_button(JOY_BUTTON_X)
		if not player.is_airborne():
			break
	await wait_for(&"Ground")
	var in_air: Array = seen.filter(func(attack: AttackData) -> bool: return attack in weapon.air_combo)
	check(in_air.size() <= weapon.air_combo.size() and in_air.size() >= 2, "an air chain has an end, %d" % in_air.size())
	await wait_for(&"Ground")
	check(player.height == 0.0, "and he lands")

	seen.clear()
	await setup(plain, 90)
	await tap_button(JOY_BUTTON_A)
	await frames(14)
	var peak: float = player.height
	await tap_button(JOY_BUTTON_Y)
	await frames(12)
	check(peak > 100.0 and player.height < 30.0, "heavy in the air plunges")
	await wait_for(&"Ground")
	check(seen == [weapon.air_heavy] and lost(plain) > 0.0, "and hits")

	seen.clear()
	await setup(plain, 420)
	await tap_button(JOY_BUTTON_B)
	await frames(10)
	await tap_button(JOY_BUTTON_X)
	await wait_for(&"Ground")
	check(seen == [weapon.dodge_attack], "light late in a dodge is the dodge attack")
	check(not player.is_invulnerable, "invulnerability does not leak into the attack")


func _test_dodge_and_parry() -> void:
	await setup(plain)
	await tap_button(JOY_BUTTON_B)
	await frames(2)
	check(strike(20.0) == Hurtbox.Result.DODGED, "a hit during the safe window is dodged")
	strike(20.0)
	check(combat.health.current == 100.0, "without damage")
	check(is_equal_approx(combat.fury.gauge, 5.0), "a perfect dodge pays 5%% once, got %.1f" % combat.fury.gauge)
	check(combat.has_counter(), "and opens a counter")
	await wait_for(&"Ground")

	# A real telegraphed blow from the sparring dummy, guarded with LT + B.
	await setup(sparring, 130)
	sparring._enter(TrainingDummy.State.WINDUP)
	await frames(41)
	send_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await frames(2)
	await tap_button(JOY_BUTTON_B)
	check(state() == &"Parry" or combat.has_counter(), "LT + B parries")
	await frames(10)
	check(combat.health.current == 100.0 and combat.has_counter(), "the blow is parried")
	check(sparring.state == TrainingDummy.State.STAGGER, "and the attacker is staggered")
	send_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await frames(2)
	await tap_button(JOY_BUTTON_X)
	await wait_for(&"Ground")
	var expected: float = combat.loadout.melee.get_damage() * PlayerCombat.COUNTER_BONUS * combat.loadout.melee.light_combo[0].damage
	check(is_equal_approx(lost(sparring), expected), "the counterattack deals 1.5x")
	check(not combat.has_counter(), "the bonus is used up")

	await setup(plain, -100)
	await tap_key(KEY_F)
	check(strike(10.0) == Hurtbox.Result.HIT, "a parry does not cover his back")
	await setup(plain)
	await tap_key(KEY_F)
	await frames(14)
	check(strike(10.0) == Hurtbox.Result.HIT, "a late parry fails")

	await setup(sparring, 130)
	arena.set_attacks(true)
	sparring._attack_wait = 0.0
	await frames(70)
	check(is_equal_approx(combat.health.current, 88.0), "an undefended blow hurts once, health %.0f" % combat.health.current)
	arena.set_attacks(false)


func _test_reactions() -> void:
	await setup(plain)
	strike(10.0)
	check(state() == &"Hurt", "light hits flinch")
	await wait_for(&"Ground")
	check(strike(10.0) == Hurtbox.Result.IGNORED, "brief safety prevents stun-locking")
	await frames(30)
	check(strike(10.0, true) == Hurtbox.Result.HIT and state() == &"Knockdown", "heavy blows knock down")
	await frames(10)
	check(player.height > 0.0, "he is thrown into the air")
	check(strike(10.0) == Hurtbox.Result.IGNORED, "no hits while down")
	check(await wait_for(&"Ground"), "he gets back up")
	check(combat.health.current == 80.0, "health is 80")

	await setup(plain)
	await tap_button(JOY_BUTTON_A)
	await frames(5)
	strike(5.0)
	check(state() == &"Knockdown", "being hit in the air knocks down")
	await wait_for(&"Ground")
	await setup(plain)
	strike(500.0)
	check(state() == &"Dead" and combat.health.current == 0.0, "lethal damage kills, never below zero")
	await tap_button(JOY_BUTTON_X)
	await tap_button(JOY_BUTTON_A)
	check(state() == &"Dead", "no actions while dead")
	combat.health.heal(50.0)
	check(combat.health.is_dead(), "healing does not revive")
	check(await wait_for(&"Ground") and combat.health.current == 100.0, "the arena respawns him")
	player.state_machine.change_to(&"Victory")
	check(strike(10.0) == Hurtbox.Result.IGNORED, "victory cannot be spoiled")


func _test_armour() -> void:
	var katana: float = await _armour_after(&"katana")
	var axe: float = await _armour_after(&"axe")
	check(axe < katana, "the axe breaks armour faster (%.0f left, katana %.0f)" % [axe, katana])
	check(armoured.state != TrainingDummy.State.DOWN, "armour resists knockdown")
	equip_melee(&"katana")
	await setup(armoured)
	await tap_button(JOY_BUTTON_X)
	await wait_for(&"Ground")
	check(is_equal_approx(lost(armoured), 15.0 * combat.loadout.melee.light_combo[0].damage * Health.ARMOUR_LEAK), "armour absorbs most damage")


func _armour_after(id: StringName) -> float:
	equip_melee(id)
	await setup(armoured)
	await tap_button(JOY_BUTTON_X)
	await wait_for(&"Ground")
	return armoured.health.armour


func _test_fury_gauge() -> void:
	var fury: GhostFury = combat.fury
	var denied: Array[bool] = []
	fury.denied.connect(func() -> void: denied.append(true))
	await setup(plain)
	fury.add(99.9)
	await tap_key(KEY_Q)
	check(state() != &"Fury" and is_equal_approx(fury.gauge, 99.9), "99.9% is not enough and costs nothing")
	check(denied.size() == 1, "the refusal is signalled")
	fury.add(50.0)
	check(fury.gauge == 100.0, "the gauge stops at 100%")
	check(arena.touch.buttons.filter(func(b: TouchButton) -> bool: return b.is_highlighted).size() == 1, "the touch button lights up")

	await setup(plain)
	await tap_button(JOY_BUTTON_X)
	await wait_for(&"Ground")
	check(is_equal_approx(fury.gauge, 2.0), "a melee hit gives 2%")
	await setup(boss)
	await tap_button(JOY_BUTTON_X)
	await wait_for(&"Ground")
	check(is_equal_approx(fury.gauge, 3.0), "a boss hit gives 3%")
	await setup(plain)
	plain.health.current = 1.0
	await tap_button(JOY_BUTTON_X)
	await wait_for(&"Ground")
	check(is_equal_approx(fury.gauge, 10.0), "a takedown gives 2% + 8%")

	await setup(plain)
	var hit: HitData = HitData.new()
	hit.swing_id = HitData.next_swing_id()
	for i: int in 10:
		fury.add_for_hit(plain.hurtbox, hit)
	check(is_equal_approx(fury.gauge, 2.0), "a multi-hit swing pays once per target")
	hit.swing_id = HitData.next_swing_id()
	fury.add_for_hit(plain.hurtbox, hit)
	check(is_equal_approx(fury.gauge, 2.0), "the same target cannot pay twice in the same instant")
	fury._last_gain.clear()
	fury.gauge = 0.0
	hit.swing_id = HitData.next_swing_id()
	for dummy: TrainingDummy in [plain, armoured, sparring]:
		fury.add_for_hit(dummy.hurtbox, hit)
	fury.add_for_hit(boss.hurtbox, hit)
	check(is_equal_approx(fury.gauge, 6.0), "one swing pays for at most three targets")


func _test_fury_attack() -> void:
	var fury: GhostFury = combat.fury
	for id: StringName in [&"katana", &"axe", &"knives", &"fists"]:
		equip_melee(id)
		await setup(boss, 300, 100)
		fury.add(100.0)
		send_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
		await frames(2)
		await tap_button(JOY_BUTTON_Y)
		send_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
		check(state() == &"Fury" and fury.gauge == 0.0, "%s: LT + Y spends the whole gauge" % id)
		check(not fury.activate(), "%s: it cannot start twice" % id)
		check(strike(50.0) == Hurtbox.Result.IGNORED, "%s: he cannot be hurt" % id)
		fury.add(30.0)
		await wait_for(&"Ground")
		check(fury.gauge == 0.0, "%s: Ghost Fury does not refill itself" % id)
		check(not fury.is_active and not combat.hitbox.is_open, "%s: everything is switched off after" % id)
		var expected: float = 180.0 * 0.45
		check(absf(lost(boss) - expected) < 1.0, "%s: a boss takes reduced damage, %.1f" % [id, lost(boss)])
	equip_melee(&"katana")
	await setup(plain, -300, -100)
	fury.add(100.0)
	await tap_key(KEY_Q)
	await wait_for(&"Ground")
	check(plain.health.is_dead(), "it reaches behind him and across the street")
	await setup(plain)
	fury.add(100.0)
	await tap_button(JOY_BUTTON_A)
	await tap_key(KEY_Q)
	check(state() == &"Jump" and fury.gauge == 100.0, "an air press does not waste the gauge")
	await wait_for(&"Ground")


func _test_feedback() -> void:
	SettingsManager.set_value(&"hit_stop", true)
	await setup(plain)
	await tap_button(JOY_BUTTON_Y)
	var slowest: float = 1.0
	for i: int in 60:
		slowest = minf(slowest, Engine.time_scale)
		await frames(1)
	check(slowest < 0.1, "a heavy hit freezes the action")
	check(Engine.time_scale == 1.0, "and time returns to normal")
	arena.feedback.freeze(5.0)
	await frames(2)
	arena.pause()
	check(Engine.time_scale == 1.0, "pausing during a freeze restores menu speed")
	arena.pause_menu.close()
	arena.feedback._freeze_left = 0.0
	SettingsManager.set_value(&"hit_stop", false)
	arena.feedback.freeze(5.0)
	await frames(2)
	check(Engine.time_scale == 1.0, "freezing can be turned off")

	SettingsManager.set_value(&"camera_shake", 0.0)
	arena.camera.shake(1.0)
	await frames(2)
	check(arena.camera.offset == Vector2.ZERO, "camera shake can be turned off")
	SettingsManager.set_value(&"camera_shake", 0.6)
	arena.camera.shake(1.0)
	await frames(2)
	check(arena.camera.offset != Vector2.ZERO, "camera shake works")
	await frames(60)
	check(arena.camera.offset.length() < 0.01, "and settles")
	SettingsManager.set_value(&"screen_flash", false)
	arena.feedback.flash(Color.WHITE, 1.0)
	check(arena.feedback._flash.color.a == 0.0, "flashes can be turned off")
	SettingsManager.set_value(&"screen_flash", true)

	await setup(plain)
	await tap_button(JOY_BUTTON_X)
	await wait_for(&"Ground")
	check(combat.combo.count == 1, "hits are counted")
	await frames(160)
	check(combat.combo.count == 0, "the combo expires")
	for sound: StringName in [&"swing_katana", &"swing_axe_heavy", &"swing_knives", &"hit_katana", &"hit_axe", &"hit_knives", &"pistol", &"rifle", &"shotgun", &"fury"]:
		check(AudioManager.get_sound(sound) != null, "sound %s exists" % sound)


func _test_barrel_and_pickups() -> void:
	var barrel: ExplosiveBarrel = arena.get_node("Actors/BarrelA")
	await setup(plain, 250)
	barrel.position = SPOT + Vector2(120, 10)
	await tap_button(JOY_BUTTON_Y)
	check(lost(plain) == 0.0, "the fuse gives time to react")
	await frames(60)
	check(lost(plain) > 20.0 and plain.state == TrainingDummy.State.DOWN, "the blast knocks the dummy down")
	check(combat.health.current < 100.0 and combat.health.current > 30.0, "and hurts Mabullet too")
	check(not barrel.visible, "the barrel is gone")

	await setup(plain)
	var ammo: Pickup = arena.get_node("Actors/Ammo")
	var medkit: Pickup = arena.get_node("Actors/Medkit")
	player.position = ammo.position
	await frames(3)
	check(ammo.visible, "full ammunition leaves the pickup alone")
	combat.loadout._reserves[combat.loadout.ranged.id] = 0
	await frames(3)
	check(not ammo.visible and combat.loadout.get_reserve() > 0, "ammunition is collected when needed")
	combat.health.current = 40.0
	player.position = medkit.position
	await frames(3)
	check(combat.health.current == 75.0, "a medkit heals 35%")

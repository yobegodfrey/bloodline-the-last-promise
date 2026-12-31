extends SceneTree
## Writes Mabullet's bare hands, and the attacks out of a run for every blade. Run from the project folder:
## Godot --headless --path . --script res://tools/make_moves.gd

const PATH: String = "res://resources/weapons/%s.tres"
const LIGHT: HitData.Kind = HitData.Kind.LIGHT
const HEAVY: HitData.Kind = HitData.Kind.HEAVY


func _initialize() -> void:
	await process_frame
	_make_fists()
	_add_runs("katana",
		# A cut through everybody in the way.
		_move(&"k_dash", LIGHT, [0.05, 0.16, 0.18], {"damage": 1.35, "stagger": 1.6, "knockback": 180.0, "lunge": 1250.0, "reach": 1.1}),
		_move(&"k_leap", HEAVY, [0.17, 0.09, 0.26], {"damage": 2.3, "stagger": 2.2, "knockback": 320.0, "knocks_down": true, "lunge": 900.0, "reach": 1.1}))
	_add_runs("axe",
		_move(&"x_dash", LIGHT, [0.08, 0.12, 0.2], {"damage": 1.3, "stagger": 2.0, "knockback": 420.0, "lunge": 950.0}),
		# He throws himself after the axe. The ground answers.
		_move(&"x_leap", HEAVY, [0.2, 0.1, 0.34], {"damage": 2.7, "stagger": 2.6, "knockback": 480.0, "knocks_down": true, "both_sides": true, "lunge": 820.0, "reach": 1.25, "low": 0.0}))
	_add_runs("knives",
		# Down on one knee and through under the guard.
		_move(&"n_dash", LIGHT, [0.04, 0.2, 0.12], {"damage": 0.9, "stagger": 1.6, "knockback": 90.0, "lunge": 1150.0, "max_hits_per_target": 2, "hit_interval": 0.08, "low": 0.0}),
		_move(&"n_leap", HEAVY, [0.14, 0.08, 0.2], {"damage": 2.3, "stagger": 2.4, "knockback": 160.0, "knocks_down": true, "lunge": 1000.0, "reach": 1.1}))
	quit()


func _move(animation: StringName, kind: HitData.Kind, times: Array, more: Dictionary = {}) -> AttackData:
	var attack: AttackData = AttackData.new()
	attack.animation = animation
	attack.kind = kind
	attack.startup = times[0]
	attack.active = times[1]
	attack.recovery = times[2]
	attack.knockback = 100.0
	for key: String in more:
		attack.set(key, more[key])
	return attack


## After a chase the other one may already lie there.
func _reach_down(attack: AttackData) -> void:
	attack.hits_downed = true
	attack.low = -20.0


func _add_runs(id: String, light: AttackData, heavy: AttackData) -> void:
	var weapon: MeleeWeaponData = load(PATH % id)
	_reach_down(light)
	weapon.run_attack = light
	weapon.run_heavy = heavy
	print(id, " ", error_string(ResourceSaver.save(weapon, PATH % id)))


func _make_fists() -> void:
	var fists: MeleeWeaponData = MeleeWeaponData.new()
	fists.id = &"fists"
	fists.display_name = "Fists"
	fists.color = Color(1.0, 0.86, 0.62)
	fists.damage = 45.0
	fists.attack_speed = 96.0
	fists.attack_range = 28.0
	fists.stagger = 58.0
	fists.armour_damage = 11.0
	fists.light_combo.assign([
		_move(&"f_jab", LIGHT, [0.035, 0.05, 0.07], {"damage": 0.8, "knockback": 60.0, "lunge": 240.0}),
		_move(&"f_cross", LIGHT, [0.04, 0.05, 0.08], {"damage": 0.95, "knockback": 70.0, "lunge": 260.0}),
		_move(&"f_body", LIGHT, [0.045, 0.06, 0.09], {"damage": 0.95, "stagger": 1.3, "knockback": 50.0}),
		_move(&"f_hook", LIGHT, [0.05, 0.06, 0.1], {"damage": 1.1, "stagger": 1.3, "knockback": 100.0}),
		_move(&"f_knee", LIGHT, [0.05, 0.06, 0.1], {"damage": 1.15, "stagger": 1.7, "knockback": 90.0}),
		_move(&"f_round", LIGHT, [0.07, 0.08, 0.15], {"damage": 1.45, "stagger": 2.0, "knockback": 380.0, "reach": 1.3}),
	])
	fists.heavy_combo.assign([
		_move(&"f_over", HEAVY, [0.12, 0.07, 0.2], {"damage": 2.1, "stagger": 2.2, "knockback": 260.0, "lunge": 420.0}),
		_move(&"f_side", HEAVY, [0.1, 0.09, 0.22], {"damage": 2.0, "stagger": 2.6, "knockback": 620.0, "knocks_down": true, "lunge": 520.0, "reach": 1.4}),
	])
	# A turning kick, a push with both palms that sends him flying, and an uppercut that takes both off the ground.
	fists.combo_finisher = _move(&"finish_fists", HEAVY, [0.1, 0.2, 0.24], {"damage": 1.5, "stagger": 1.9, "knockback": 460.0, "knocks_down": true, "max_hits_per_target": 2, "reach": 1.35, "both_sides": true})
	fists.enders.assign([
		_move(&"f_double", HEAVY, [0.11, 0.08, 0.24], {"damage": 2.6, "stagger": 2.8, "knockback": 860.0, "knocks_down": true, "reach": 1.2, "lunge": 420.0}),
		_move(&"f_dragon", HEAVY, [0.1, 0.12, 0.26], {"damage": 2.3, "stagger": 2.6, "knockback": 90.0, "launch": 1190.0, "high": 280.0}),
	])
	fists.combo_extensions.assign([
		_move(&"f_flurry", LIGHT, [0.05, 0.44, 0.1], {"damage": 0.42, "knockback": 20.0, "max_hits_per_target": 7, "hit_interval": 0.06, "lunge": 130.0}),
		_move(&"spin", LIGHT, [0.05, 0.18, 0.14], {"damage": 0.85, "stagger": 1.4, "knockback": 200.0, "max_hits_per_target": 2, "both_sides": true, "reach": 1.25}),
	])
	fists.launcher = _move(&"f_rise", HEAVY, [0.12, 0.08, 0.22], {"damage": 1.35, "stagger": 2.6, "knockback": 80.0, "launch": 1160.0, "high": 260.0})
	fists.low_attack = _move(&"f_low", LIGHT, [0.05, 0.08, 0.14], {"damage": 0.95, "stagger": 1.9, "knockback": 130.0, "hits_downed": true, "low": -20.0, "high": 100.0, "reach": 1.35, "lunge": 420.0})
	fists.ground_attack = _move(&"f_stomp", HEAVY, [0.09, 0.07, 0.18], {"damage": 1.7, "stagger": 1.8, "knockback": 20.0, "hits_downed": true, "low": -20.0, "high": 90.0, "lunge": 300.0})
	fists.back_attack = _move(&"f_back", LIGHT, [0.035, 0.07, 0.12], {"damage": 1.2, "stagger": 1.9, "knockback": 180.0, "reach": 1.15})
	fists.air_combo.assign([
		_move(&"f_air1", LIGHT, [0.03, 0.06, 0.06], {"damage": 0.85, "knockback": 90.0, "air_lift": 190.0, "lunge": 0.0, "low": -90.0, "high": 230.0}),
		_move(&"f_air2", LIGHT, [0.03, 0.06, 0.06], {"damage": 0.9, "knockback": 90.0, "air_lift": 190.0, "lunge": 0.0, "low": -90.0, "high": 230.0}),
		_move(&"f_air3", LIGHT, [0.04, 0.18, 0.07], {"damage": 0.8, "knockback": 60.0, "air_lift": 210.0, "max_hits_per_target": 2, "hit_interval": 0.09, "lunge": 0.0, "low": -90.0, "high": 230.0}),
		_move(&"f_air4", LIGHT, [0.04, 0.16, 0.1], {"damage": 1.1, "knockback": 120.0, "air_lift": 200.0, "both_sides": true, "reach": 1.2, "lunge": 0.0, "low": -90.0, "high": 230.0}),
	])
	fists.air_light = fists.air_combo[0]
	fists.air_heavy = _move(&"f_slam", HEAVY, [0.08, 0.4, 0.1], {"damage": 1.9, "stagger": 1.8, "knockback": 380.0, "knocks_down": true, "slams": true, "hits_downed": true, "plunge_speed": 1500.0, "low": -120.0, "high": 220.0, "reach": 1.15})
	fists.dodge_attack = _move(&"s_fists", LIGHT, [0.04, 0.08, 0.14], {"damage": 1.5, "stagger": 1.5, "knockback": 180.0, "lunge": 820.0})
	fists.switch_attack = _move(&"s_fists", LIGHT, [0.05, 0.09, 0.13], {"damage": 1.3, "stagger": 1.8, "knockback": 200.0, "lunge": 860.0, "reach": 1.2})
	# A flying knee, and both boots.
	fists.run_attack = _move(&"f_dash", LIGHT, [0.05, 0.14, 0.14], {"damage": 1.35, "stagger": 2.0, "knockback": 200.0, "lunge": 1150.0, "reach": 1.1})
	_reach_down(fists.run_attack)
	fists.run_heavy = _move(&"f_leap", HEAVY, [0.12, 0.14, 0.32], {"damage": 2.5, "stagger": 3.0, "knockback": 900.0, "knocks_down": true, "lunge": 1050.0, "reach": 1.4})
	fists.fury_attack = _move(&"fury", HEAVY, [0.22, 0.8, 0.3], {"damage": 2.0, "stagger": 3.0, "knockback": 40.0, "max_hits_per_target": 10, "hit_interval": 0.07, "both_sides": true, "reach": 2.7, "lunge": 0.0, "depth_reach": 240.0, "low": 0.0, "high": 320.0})
	print("fists ", error_string(ResourceSaver.save(fists, PATH % "fists")))

class_name EnemySounds
extends RefCounted
## Which sound belongs to whom: by build, by weapon and by the kind of blow. Mabullet's own are in CombatSounds.

const HEAVY_SIZE: float = 1.2
## People with a lighter voice.
const LIGHT: Array[StringName] = [&"assassin", &"acrobat", &"captain_crow", &"knifer"]
const BLADES: Array[StringName] = [&"knife", &"machete", &"cleaver", &"katana", &"hook"]
const BLUNT: Array[StringName] = [&"pipe", &"baton", &"twin_sticks", &"cane", &"sledge", &"chain"]
const GUNS: Dictionary = {&"battle_rifle": &"enemy_rifle", &"rifle": &"enemy_rifle", &"smg": &"enemy_smg", &"machine_gun": &"enemy_machine_gun", &"hand_cannon": &"enemy_cannon", &"shotgun": &"enemy_cannon"}
const KICKS: Array[StringName] = [&"flip_kick", &"roll", &"sweep", &"knee", &"kick", &"low_kick"]


static func get_weapon(enemy: Enemy) -> StringName:
	return enemy.data.weapon if enemy.data.weapon != &"" else EnemyVisual.WEAPONS.get(enemy.data.id, &"")


static func get_voice(enemy: Enemy, sound: StringName) -> StringName:
	if enemy.data.size > HEAVY_SIZE:
		return StringName("%s_heavy" % sound)
	return StringName("%s_light" % sound) if enemy.data.id in LIGHT else sound


## Breath before a blow. Big people have no war cry, they grunt.
static func get_shout(enemy: Enemy) -> StringName:
	return get_voice(enemy, &"grunt") if enemy.data.size > HEAVY_SIZE or enemy.data.id in LIGHT else &"shout"


static func get_swing(enemy: Enemy) -> StringName:
	var weapon: StringName = get_weapon(enemy)
	if enemy.data.size > HEAVY_SIZE or weapon == &"sledge":
		return &"swing_heavy"
	return &"swing_blade" if weapon in BLADES else (&"swing_blunt" if weapon in BLUNT else &"swing_fist")


static func get_shot(enemy: Enemy) -> StringName:
	return GUNS.get(get_weapon(enemy), &"enemy_pistol")


## Steel on steel, or fists on a forearm.
static func get_block(enemy: Enemy) -> StringName:
	var weapon: StringName = get_weapon(enemy)
	return &"block" if enemy.shield_left > 0.0 or weapon in BLADES or weapon in BLUNT else &"block_soft"


## What a blow of his sounds like where it lands.
static func get_impact(hit: HitData) -> StringName:
	if hit.kind == HitData.Kind.RANGED:
		return &"hit_pistol"
	var enemy: Enemy = hit.source as Enemy
	if enemy == null:
		return &"impact"
	var move: EnemyMove = enemy.attack.move
	if move != null and move.style in KICKS:
		return &"hit_kick"
	var weapon: StringName = get_weapon(enemy)
	return &"hit_blade" if weapon in BLADES else (&"hit_blunt" if weapon in BLUNT else (&"hit_kick" if hit.kind == HitData.Kind.HEAVY else &"hit_fist"))

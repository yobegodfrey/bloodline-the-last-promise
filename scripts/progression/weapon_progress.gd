class_name WeaponProgress
extends RefCounted
## Mastery and upgrades of one weapon. Mastery grows through use; upgrades are bought with parts.
## Both make a weapon a little better. Neither is needed to finish the campaign.

const LAST_STAGE: int = 5
## Experience needed for each stage, starting with stage 1.
const STAGE_XP: Array[int] = [0, 40, 110, 220, 380]
const HIT_XP: int = 1
const TAKEDOWN_XP: int = 5
const MASTERY_DAMAGE: float = 1.08
const MASTERY_RELOAD: float = 0.88
const MELEE_REWARDS: Array[String] = [
	"Standard moves", "New combo: heavy, heavy, light", "8% more damage", "New finisher: full light chain, then heavy", "Golden blade",
]
const RANGED_REWARDS: Array[String] = [
	"Standard handling", "12% faster reload", "8% more damage", "Steadier aim: tighter shots", "Golden barrel",
]
const GOLD: Color = Color(1.0, 0.82, 0.3)
## id -> [name, effect, price in parts]
const MELEE_UPGRADES: Dictionary = {
	"edge": ["Honed edge", "10% more damage", 40],
	"balance": ["Balanced grip", "Faster swings", 60],
	"weight": ["Weighted head", "25% more stagger and armour damage", 80],
}
## The same three for his bare hands.
const FIST_UPGRADES: Dictionary = {
	"edge": ["Knuckle plates", "10% more damage", 40],
	"balance": ["Footwork", "Faster blows", 60],
	"weight": ["Heavy wraps", "25% more stagger and armour damage", 80],
}
const RANGED_UPGRADES: Dictionary = {
	"barrel": ["Better barrel", "10% more damage", 40],
	"magazine": ["Bigger magazine", "30% more rounds per magazine", 60],
	"feed": ["Smooth feed", "20% faster reload", 80],
}


static func get_stage(xp: int) -> int:
	var stage: int = 1
	for i: int in STAGE_XP.size():
		if xp >= STAGE_XP[i]:
			stage = i + 1
	return stage


static func get_upgrades(weapon: Resource) -> Dictionary:
	if weapon.id == &"fists":
		return FIST_UPGRADES
	return MELEE_UPGRADES if weapon is MeleeWeaponData else RANGED_UPGRADES


static func get_rewards(weapon: Resource) -> Array[String]:
	return MELEE_REWARDS if weapon is MeleeWeaponData else RANGED_REWARDS


## Returns a copy of the weapon with everything earned so far. The original is never changed.
static func build(weapon: Resource, xp: int, upgrades: Array) -> Resource:
	var result: Resource = weapon.duplicate()
	var stage: int = get_stage(xp)
	result.mastery_stage = stage
	if stage >= 3:
		result.damage *= MASTERY_DAMAGE
	if stage >= LAST_STAGE:
		result.color = GOLD
	if result is MeleeWeaponData:
		_build_melee(result, upgrades)
	else:
		_build_ranged(result, stage, upgrades)
	return result


static func _build_melee(weapon: MeleeWeaponData, upgrades: Array) -> void:
	if "edge" in upgrades:
		weapon.damage *= 1.1
	if "balance" in upgrades:
		weapon.attack_speed = minf(weapon.attack_speed + 10.0, 110.0)
	if "weight" in upgrades:
		weapon.stagger *= 1.25
		weapon.armour_damage *= 1.25
	weapon.mastery_combo = _derive(weapon.heavy_combo.back(), &"slash_up", 1.15, 1)
	weapon.mastery_finisher = _derive(weapon.combo_finisher, StringName("master_%s" % weapon.id), 1.2, weapon.combo_finisher.max_hits_per_target)


static func _build_ranged(weapon: RangedWeaponData, stage: int, upgrades: Array) -> void:
	if stage >= 2:
		weapon.reload_time *= MASTERY_RELOAD
	if stage >= 4:
		weapon.spread_degrees *= 0.8
		weapon.recoil_degrees *= 0.6
		weapon.recoil_limit *= 0.6
	if "barrel" in upgrades:
		weapon.damage *= 1.1
	if "magazine" in upgrades:
		weapon.magazine = ceili(weapon.magazine * 1.3)
	if "feed" in upgrades:
		weapon.reload_time *= 0.8


## A stronger variation of a move the weapon already has.
static func _derive(move: AttackData, animation: StringName, damage: float, hits: int) -> AttackData:
	var result: AttackData = move.duplicate()
	result.animation = animation
	result.damage *= damage
	result.knocks_down = true
	result.knockback = maxf(result.knockback, 360.0)
	result.kind = HitData.Kind.HEAVY
	result.max_hits_per_target = hits
	return result

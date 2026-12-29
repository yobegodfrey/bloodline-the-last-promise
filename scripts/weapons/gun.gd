class_name Gun
extends Node
## Fires the active ranged weapon. Shots are instant and travel along the fighting plane.

signal fired(weapon: RangedWeaponData, muzzle: Vector2, ends: PackedVector2Array)
signal landed(target: Hurtbox, hit: HitData, result: Hurtbox.Result)

## Height used to decide what a shot can hit. Low enough to strike barrels.
const SHOT_HEIGHT: float = 128.0
## Height the flash and trails are drawn at, level with the gun in his hand.
const MUZZLE_HEIGHT: float = 178.0
const MUZZLE_FORWARD: float = 105.0
const WORLD_LAYER: int = 1

@export var shooter: CharacterBody2D
@export var loadout: WeaponLoadout

## Set to 0 by tests for repeatable shots.
var spread_scale: float = 1.0

var _cooldown: float = 0.0
var _recoil: float = 0.0


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_recoil = maxf(_recoil - delta * 12.0, 0.0)


func is_ready() -> bool:
	return _cooldown <= 0.0


## Direction is on the plane. Returns false if the gun is cooling down or empty.
func fire(direction: Vector2) -> bool:
	if not is_ready() or not loadout.take_round():
		return false
	var weapon: RangedWeaponData = loadout.ranged
	_cooldown = weapon.get_interval()
	var spread: float = deg_to_rad(weapon.spread_degrees + _recoil) * spread_scale
	_recoil = minf(_recoil + weapon.recoil_degrees, weapon.recoil_limit)
	# Pellets that strike the same target are merged into one hit.
	var damage_by_target: Dictionary = {}
	var ends: PackedVector2Array = []
	for i: int in weapon.pellets:
		var aim: Vector2 = direction.rotated(randf_range(-spread, spread))
		ends.append(_trace(aim, weapon, damage_by_target))
	var lift: Vector2 = Vector2(0.0, -MUZZLE_HEIGHT)
	for i: int in ends.size():
		ends[i] += lift
	fired.emit(weapon, shooter.global_position + direction * MUZZLE_FORWARD + lift, ends)
	var swing_id: int = HitData.next_swing_id()
	for target: Hurtbox in damage_by_target:
		_deliver(target, damage_by_target[target], direction, weapon, swing_id)
	return true


## Finds the first thing on the line and returns where the shot stops on the plane.
func _trace(aim: Vector2, weapon: RangedWeaponData, damage_by_target: Dictionary) -> Vector2:
	var from: Vector2 = shooter.global_position
	var distance: float = weapon.get_range()
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		from, from + aim * distance, WORLD_LAYER
	)
	var wall: Dictionary = shooter.get_world_2d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		distance = from.distance_to(wall.position)
	var nearest: Hurtbox = null
	for target: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		if not target.is_hostile_to(Hurtbox.Team.PLAYER) or target.health.is_dead():
			continue
		var offset: Vector2 = target.global_position - from
		var along: float = offset.dot(aim)
		if along > 0.0 and along < distance and absf(offset.cross(aim)) <= target.half_width \
				and target.elevation <= SHOT_HEIGHT and target.elevation + target.body_height >= SHOT_HEIGHT:
			nearest = target
			distance = along
	if nearest != null:
		var damage: float = weapon.get_damage() / weapon.pellets * weapon.get_falloff(distance)
		damage_by_target[nearest] = damage_by_target.get(nearest, 0.0) + damage
	return from + aim * distance


func _deliver(
	target: Hurtbox, damage: float, direction: Vector2, weapon: RangedWeaponData, swing_id: int
) -> void:
	# A glancing shotgun blast also pushes and staggers less.
	var strength: float = damage / weapon.get_damage()
	var hit: HitData = HitData.new()
	hit.damage = damage
	hit.kind = HitData.Kind.RANGED
	hit.stagger = weapon.stagger * strength
	hit.armour_damage = weapon.armour_damage * strength
	hit.knockback = direction * weapon.knockback * strength
	hit.knocks_down = weapon.knocks_down and strength > 0.6
	hit.swing_id = swing_id
	hit.source = shooter
	landed.emit(target, hit, target.receive(hit))

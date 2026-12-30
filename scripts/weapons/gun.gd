class_name Gun
extends Node
## Fires the active ranged weapon. Shots are instant. Aiming up or down reaches people on ledges and in the air.

signal fired(weapon: RangedWeaponData, muzzle: Vector2, ends: PackedVector2Array)
signal landed(target: Hurtbox, hit: HitData, result: Hurtbox.Result)

## Height used to decide what a shot can hit. Low enough to strike barrels.
const SHOT_HEIGHT: float = 128.0

const WORLD_LAYER: int = 1

@export var shooter: CharacterBody2D
@export var loadout: WeaponLoadout
## Knows where the end of the barrel is.
@export var visual: PlayerVisual

## Set to 0 by tests for repeatable shots.
var spread_scale: float = 1.0
## Damage and push of the next shot, raised for one that follows a string of blows.
var bonus: float = 1.0

var _cooldown: float = 0.0
var _recoil: float = 0.0


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_recoil = maxf(_recoil - delta * 12.0, 0.0)


func is_ready() -> bool:
	return _cooldown <= 0.0


## Up in `direction` is up in the world. Returns false if the gun is cooling down or empty.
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
	# Trails leave the barrel as it is drawn, a little above the line that decides what is hit.
	var muzzle: Vector2 = visual.get_muzzle(direction)
	var forward: float = maxf((muzzle.x - shooter.global_position.x) / direction.x, 0.0) if absf(direction.x) > 0.05 else 0.0
	var lift: Vector2 = muzzle - direction * forward - shooter.global_position
	for i: int in ends.size():
		ends[i] += lift
		# Someone closer than the end of the barrel.
		if (ends[i] - muzzle).dot(direction) < 16.0:
			ends[i] = muzzle + direction * 16.0
	fired.emit(weapon, muzzle, ends)
	var swing_id: int = HitData.next_swing_id()
	for target: Hurtbox in damage_by_target:
		_deliver(target, damage_by_target[target], direction, weapon, swing_id)
	return true


## Finds the first thing on the line and returns where the shot stops.
func _trace(aim: Vector2, weapon: RangedWeaponData, damage_by_target: Dictionary) -> Vector2:
	var from: Vector2 = shooter.global_position
	var altitude: float = shooter.height + SHOT_HEIGHT
	var distance: float = weapon.get_range()
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		from, from + Vector2(aim.x * distance, 0.0), WORLD_LAYER
	)
	var wall: Dictionary = shooter.get_world_2d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		distance = from.distance_to(wall.position) / maxf(absf(aim.x), 0.1)
	distance = Ledge.trace(from.x, altitude, aim, distance)
	var nearest: Hurtbox = null
	for target: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		if not target.is_hostile_to(Hurtbox.Team.PLAYER) or target.health.is_dead():
			continue
		var along: float = (target.global_position.x - from.x) / aim.x if absf(aim.x) > 0.05 else INF
		var level: float = altitude - aim.y * along
		if along > 0.0 and along < distance and level >= target.elevation - 12.0 and level <= target.elevation + target.body_height + 12.0:
			nearest = target
			distance = along
	if nearest != null:
		var damage: float = weapon.get_damage() * bonus / weapon.pellets * weapon.get_falloff(distance)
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
	hit.stagger = weapon.stagger * strength * bonus
	hit.armour_damage = weapon.armour_damage * strength
	hit.knockback = direction * weapon.knockback * strength
	hit.knocks_down = weapon.knocks_down and strength > 0.6
	hit.weapon = weapon.id
	hit.move = weapon.id
	hit.swing_id = swing_id
	hit.source = shooter
	landed.emit(target, hit, target.receive(hit))

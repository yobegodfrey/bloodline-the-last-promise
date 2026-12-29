class_name Targeting
extends Node
## Chooses where shots go: manual aim first, then the locked target, then gentle assistance.

signal lock_changed(target: Hurtbox)

const LOCK_RANGE: float = 1400.0
const MANUAL_THRESHOLD: float = 0.3
## Shots stay close to horizontal, which suits the side view.
const MAX_ANGLE: float = deg_to_rad(40.0)
const ASSIST_ANGLE: float = deg_to_rad(28.0)

@export var player: Player

var locked: Hurtbox


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(locked):
		locked = null
	elif not _is_valid(locked, LOCK_RANGE * 1.2):
		_set_locked(null)


func toggle_lock() -> void:
	_set_locked(find_nearest(LOCK_RANGE, PI) if locked == null else null)


## Turns the player when needed and returns a direction. Up means higher.
func get_shot_direction(weapon_range: float) -> Vector2:
	var aim: Vector2 = player.input.get_aim()
	if aim.length() >= MANUAL_THRESHOLD:
		player.face_towards(aim.x)
		return _limit(aim)
	if locked != null:
		var offset: Vector2 = _get_offset(locked)
		player.face_towards(offset.x)
		return _limit(offset)
	var target: Hurtbox = find_nearest(weapon_range, ASSIST_ANGLE)
	if target != null:
		return _limit(_get_offset(target))
	return Vector2(player.facing, 0.0)


## Nearest living enemy within `angle` of the way the player faces. PI searches all around.
func find_nearest(distance: float, angle: float) -> Hurtbox:
	var nearest: Hurtbox = null
	for target: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		if target.team != Hurtbox.Team.ENEMY or not _is_valid(target, distance):
			continue
		var offset: Vector2 = _get_offset(target)
		if angle < PI and absf(offset.angle_to(Vector2(player.facing, 0.0))) > angle:
			continue
		nearest = target
		distance = offset.length()
	return nearest


func _is_valid(target: Hurtbox, distance: float) -> bool:
	return is_instance_valid(target) and target.is_inside_tree() and not target.health.is_dead() \
			and _get_offset(target).length() <= distance


## Sideways distance, and height as the second value. Up is negative, as on screen.
func _get_offset(target: Hurtbox) -> Vector2:
	return Vector2(target.global_position.x - player.global_position.x, player.height - target.elevation)


func _set_locked(target: Hurtbox) -> void:
	locked = target
	lock_changed.emit(target)


func _limit(aim: Vector2) -> Vector2:
	var forward: Vector2 = Vector2(player.facing, 0.0)
	return forward.rotated(clampf(forward.angle_to(aim), -MAX_ANGLE, MAX_ANGLE))

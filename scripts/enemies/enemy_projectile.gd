class_name EnemyProjectile
extends Node2D
## A visible bullet that can be dodged, jumped over, or parried back at whoever fired it.

const FLIGHT_HEIGHT: float = 128.0
## Drawn small: a gold slug with a short tail.
## The end of the barrel, in front of whoever fires.
const MUZZLE: float = 100.0
const LENGTH: float = 17.0
const THICKNESS: float = 4.5
const TAIL: float = 74.0
const GOLD: Color = Color(1.0, 0.76, 0.22)
const LIFETIME: float = 2.5
const WORLD_LAYER: int = 1
const REFLECT_BONUS: float = 3.0
## A bullet is thin: it has to reach the body itself, not the space around it.
const BODY: float = 0.72
## Passing this close over him is heard and seen.
const NEAR_MISS: float = 90.0

var ink: InkBatch = InkBatch.new()

var team: Hurtbox.Team = Hurtbox.Team.ENEMY

## Height above the ground. It changes when he aims up or down.
var altitude: float = FLIGHT_HEIGHT

var _velocity: Vector2
var _damage: float
var _stagger: float
var _age: float = 0.0
var _shooter: Enemy
var _swing_id: int = HitData.next_swing_id()
## Targets that already dodged or took this bullet.
var _passed: Array[Hurtbox] = []
var _was_heard: bool = false
## Distance it still has to fly inside the barrel, where nobody sees it.
var _hidden: float = 0.0


static func spawn(shooter: Enemy, direction: Vector2, move: EnemyMove) -> void:
	var bullet: EnemyProjectile = EnemyProjectile.new()
	bullet._shooter = shooter
	bullet._velocity = direction * move.shot_speed
	bullet._damage = move.damage * GameSession.difficulty.enemy_damage
	bullet._stagger = move.stagger
	bullet.position = Vector2(shooter.position.x + direction.x * MUZZLE, Ledge.PLANE_Y)
	bullet.altitude = shooter.height + FLIGHT_HEIGHT - direction.y * MUZZLE
	bullet._hidden = maxf(shooter.get_node(^"Visual").get_muzzle().distance_to(Vector2(0.0, -shooter.height - FLIGHT_HEIGHT)) - MUZZLE, 0.0)
	shooter.get_parent().add_child(bullet)


func _physics_process(delta: float) -> void:
	_age += delta
	_hidden -= _velocity.length() * delta
	var step: Vector2 = Vector2(_velocity.x * delta, 0.0)
	var reach: float = absf(step.x)
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		global_position, global_position + step, WORLD_LAYER
	)
	var is_stopped: bool = Ledge.trace(position.x, altitude, Vector2(signf(_velocity.x), 0.0), reach) < reach
	if _age >= LIFETIME or altitude < 0.0 or is_stopped or not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		queue_free()
		return
	position += step
	altitude -= _velocity.y * delta
	for target: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		if target.is_hostile_to(team) and not target in _passed and _touches(target, position.x - step.x - (signf(step.x) * MUZZLE if _age <= delta * 1.5 else 0.0), position.x):
			_passed.append(target)
			if _deliver(target):
				return
	queue_redraw()


## Called by the player's guard: the bullet flies back harder than it came.
func on_parried() -> void:
	team = Hurtbox.Team.PLAYER
	_passed.clear()
	_age = 0.0
	_damage *= REFLECT_BONUS
	_stagger = 60.0
	_velocity = Vector2(-_velocity.x, 0.0) * 1.4
	if is_instance_valid(_shooter):
		var way: Vector2 = Vector2(_shooter.global_position.x - global_position.x, altitude - _shooter.height - FLIGHT_HEIGHT)
		_velocity = way.normalized() * _velocity.length()


## The whole way flown in this tick counts, so nothing is skipped and nothing is hit early.
func _touches(target: Hurtbox, from: float, to: float) -> bool:
	var half: float = target.half_width * BODY
	var x: float = target.global_position.x
	if x + half < minf(from, to) or x - half > maxf(from, to):
		return false
	var is_level: bool = target.elevation <= altitude and target.elevation + target.body_height >= altitude
	if not is_level and not _was_heard and target.team == Hurtbox.Team.PLAYER and team == Hurtbox.Team.ENEMY \
			and altitude > target.elevation - NEAR_MISS and altitude < target.elevation + target.body_height + NEAR_MISS:
		_was_heard = true
		AudioManager.play_at(&"bullet_by", global_position)
	return is_level


## Returns true when the bullet is used up.
func _deliver(target: Hurtbox) -> bool:
	var hit: HitData = HitData.new()
	hit.damage = _damage
	hit.stagger = _stagger
	hit.kind = HitData.Kind.RANGED
	hit.knockback = _velocity.normalized() * 120.0
	hit.can_parry = team == Hurtbox.Team.ENEMY
	hit.swing_id = _swing_id
	hit.source = self
	var result: Hurtbox.Result = target.receive(hit)
	if result == Hurtbox.Result.HIT or result == Hurtbox.Result.BLOCKED:
		queue_free()
		return true
	return result == Hurtbox.Result.PARRIED


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	if _hidden > 0.0:
		return
	var color: Color = GOLD if team == Hurtbox.Team.ENEMY else Color(0.55, 0.92, 1.0)
	var at: Vector2 = Vector2(0.0, -altitude)
	var way: Vector2 = _velocity.normalized()
	var side: Vector2 = way.orthogonal()
	# The tail thins out to nothing.
	for part: Array in [[TAIL, THICKNESS, 0.3], [TAIL * 0.5, THICKNESS * 0.7, 0.55]]:
		ink.draw_colored_polygon(PackedVector2Array([at + side * part[1] * 0.5, at - side * part[1] * 0.5, at - way * part[0]]), Color(color, part[2]))
	if not SettingsManager.get_value(&"performance_mode"):
		ink.draw_circle(at, 13.0, Color(color, 0.16))
	# A dark edge keeps it readable against fire and bright walls.
	ink.draw_line(at - way * (LENGTH * 0.5 + 2.0), at + way * (LENGTH * 0.5 + 2.0), InkArt.INK, THICKNESS + 3.5)
	ink.draw_line(at - way * LENGTH * 0.5, at + way * LENGTH * 0.5, color, THICKNESS)
	ink.draw_line(at, at + way * LENGTH * 0.42, Color(1.0, 0.97, 0.82), THICKNESS * 0.5)

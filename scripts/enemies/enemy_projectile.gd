class_name EnemyProjectile
extends Node2D
## A visible bullet that can be dodged, jumped over, or parried back at whoever fired it.

const FLIGHT_HEIGHT: float = 128.0
const HALF_DEPTH: float = 14.0
const LIFETIME: float = 2.5
const WORLD_LAYER: int = 1
const REFLECT_BONUS: float = 3.0

var ink: InkBatch = InkBatch.new()

var team: Hurtbox.Team = Hurtbox.Team.ENEMY

var _velocity: Vector2
var _damage: float
var _stagger: float
var _age: float = 0.0
var _shooter: Enemy
var _swing_id: int = HitData.next_swing_id()
## Targets that already dodged or took this bullet.
var _passed: Array[Hurtbox] = []


static func spawn(shooter: Enemy, direction: Vector2, move: EnemyMove) -> void:
	var bullet: EnemyProjectile = EnemyProjectile.new()
	bullet._shooter = shooter
	bullet._velocity = direction * move.shot_speed
	bullet._damage = move.damage * GameSession.difficulty.enemy_damage
	bullet._stagger = move.stagger
	bullet.position = shooter.position + direction * 60.0
	shooter.get_parent().add_child(bullet)


func _physics_process(delta: float) -> void:
	_age += delta
	var step: Vector2 = _velocity * delta
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		global_position, global_position + step, WORLD_LAYER
	)
	if _age >= LIFETIME or not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		queue_free()
		return
	position += step
	for target: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		if target.is_hostile_to(team) and not target in _passed and _touches(target, absf(step.x)):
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
		_velocity = global_position.direction_to(_shooter.global_position) * _velocity.length()


func _touches(target: Hurtbox, travelled: float) -> bool:
	var offset: Vector2 = (target.global_position - global_position).abs()
	return offset.x <= target.half_width + travelled and offset.y <= target.half_depth + HALF_DEPTH \
			and target.elevation <= FLIGHT_HEIGHT and target.elevation + target.body_height >= FLIGHT_HEIGHT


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
	ink.draw_circle(Vector2.ZERO, 9.0, Color(0, 0, 0, 0.35))
	var at: Vector2 = Vector2(0.0, -FLIGHT_HEIGHT)
	var color: Color = Color(1.0, 0.45, 0.2) if team == Hurtbox.Team.ENEMY else Color(0.5, 0.9, 1.0)
	ink.draw_line(at - _velocity.normalized() * 46.0, at, Color(color, 0.6), 10.0)
	ink.draw_circle(at, 11.0, color)
	ink.draw_circle(at, 5.0, Color.WHITE)

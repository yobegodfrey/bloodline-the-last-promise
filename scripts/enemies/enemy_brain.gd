class_name EnemyBrain
extends Node
## Decides where to stand and when to attack. It only ever attacks while holding a slot from the
## EncounterDirector, so a crowd takes turns.

const PATROL_WIDTH: float = 200.0
const PATROL_PAUSE: float = 1.2
const CLOSE_RANGE: float = 220.0
const ARRIVE_DISTANCE: float = 14.0
const ALIGN_DEPTH: float = 22.0
const RUN_DISTANCE: float = 330.0
## Gives the slot back when the player keeps out of reach this long.
const COMMIT_LIMIT: float = 3.0
const PERSONAL_SPACE: float = 95.0
const REACT_COOLDOWN: float = 1.4
const DETOUR_TIME: float = 0.55
const MIDDLE_DEPTH: float = 830.0

@export var enemy: Enemy

var chosen: EnemyMove

var _cooldown: float = 0.0
var _commit_time: float = 0.0
var _react_cooldown: float = 0.0
var _home: Vector2
var _patrol_side: int = 1
var _patrol_wait: float = 0.0
var _detour_time: float = 0.0
var _detour_side: float = 0.0


func _ready() -> void:
	_home = enemy.position
	_cooldown = randf_range(0.2, 0.9)


func _physics_process(delta: float) -> void:
	_react_cooldown = maxf(_react_cooldown - delta, 0.0)


func update(delta: float) -> void:
	if enemy.state == Enemy.State.PATROL:
		_patrol(delta)
	else:
		_engage(delta)


## Called when an attack ends or is interrupted.
func rest() -> void:
	chosen = null
	_cooldown = enemy.get_cooldown() * randf_range(0.75, 1.25)


func on_player_swing(_attack: AttackData) -> void:
	if enemy.state != Enemy.State.ENGAGE or _react_cooldown > 0.0:
		return
	var offset: Vector2 = enemy.global_position - enemy.player.global_position
	if offset.x * enemy.player.facing < -20.0 or absf(offset.x) > CLOSE_RANGE + 60.0 or absf(offset.y) > 70.0:
		return
	var scale: float = GameSession.difficulty.defence_scale
	var roll: float = randf()
	var dodge: float = enemy.data.dodge_chance * scale
	if roll < dodge:
		_react(Enemy.State.DODGE)
		enemy.velocity = Vector2((1.0 if offset.x >= 0.0 else -1.0) * Enemy.DODGE_SPEED, 0.0)
	elif roll < dodge + enemy.data.block_chance * scale:
		_react(Enemy.State.BLOCK)


func _react(next: Enemy.State) -> void:
	_react_cooldown = REACT_COOLDOWN
	chosen = null
	enemy.director.release_slot(enemy)
	enemy.face_player()
	enemy.change_state(next)


func _patrol(delta: float) -> void:
	if _sees_player():
		enemy.wake_up()
		enemy.director.alert_all()
		return
	if _patrol_wait > 0.0:
		_patrol_wait -= delta
		return
	var goal: Vector2 = _home + Vector2(PATROL_WIDTH * _patrol_side, 0.0)
	if absf(goal.x - enemy.position.x) < ARRIVE_DISTANCE or enemy.has_hit_wall():
		_patrol_side = -_patrol_side
		_patrol_wait = PATROL_PAUSE
		return
	enemy.facing = 1 if goal.x > enemy.position.x else -1
	enemy.steer(enemy.position.direction_to(goal), enemy.data.walk_speed * 0.6)


## Sees ahead at full range, and notices anyone very close behind.
func _sees_player() -> bool:
	if enemy.player.combat.health.is_dead():
		return false
	var offset: Vector2 = enemy.player.global_position - enemy.global_position
	var ahead: bool = offset.x * enemy.facing >= 0.0
	return offset.length() <= (enemy.data.detection_range if ahead else CLOSE_RANGE)


func _engage(delta: float) -> void:
	enemy.face_player()
	_cooldown -= delta
	if enemy.player.combat.health.is_dead():
		return
	if chosen == null and _cooldown <= 0.0 and enemy.director.request_slot(enemy):
		chosen = _pick_move()
		_commit_time = 0.0
	if chosen == null:
		_walk_to(enemy.director.get_station(enemy), delta)
		return
	_commit_time += delta
	if _is_in_position():
		enemy.attack.start(chosen)
		chosen = null
	elif _commit_time > COMMIT_LIMIT:
		enemy.director.release_slot(enemy)
		chosen = null
		_cooldown = 0.5
	else:
		_walk_to(_get_attack_position(), delta)


## Weighted choice that favours moves usable from where he already stands.
func _pick_move() -> EnemyMove:
	var distance: float = _distance_x()
	var weights: Array[float] = []
	var total: float = 0.0
	for move: EnemyMove in enemy.get_moves():
		var fits: bool = distance >= move.distance.x and distance <= move.distance.y
		weights.append(move.weight * (3.0 if fits else 1.0))
		total += weights.back()
	var roll: float = randf() * total
	for i: int in weights.size():
		roll -= weights[i]
		if roll <= 0.0:
			return enemy.get_moves()[i]
	return enemy.get_moves().back()


func _distance_x() -> float:
	return absf(enemy.player.global_position.x - enemy.global_position.x)


func _is_in_position() -> bool:
	var distance: float = _distance_x()
	var depth: float = absf(enemy.player.global_position.y - enemy.global_position.y)
	return (depth <= ALIGN_DEPTH or not chosen.needs_line) and distance >= chosen.distance.x and distance <= chosen.distance.y


func _get_attack_position() -> Vector2:
	var side: float = 1.0 if enemy.global_position.x >= enemy.player.global_position.x else -1.0
	var distance: float = clampf(_distance_x(), chosen.distance.x + 10.0, chosen.distance.y * 0.85)
	var goal: Vector2 = enemy.player.global_position + Vector2(side * distance, 0.0)
	var bounds: Rect2 = enemy.director.bounds
	# Backed against the end of the street: attack from the other side instead.
	if goal.x < bounds.position.x or goal.x > bounds.end.x:
		goal.x = enemy.player.global_position.x - side * distance
	return goal


func _walk_to(goal: Vector2, delta: float) -> void:
	var offset: Vector2 = goal - enemy.global_position
	if offset.length() < ARRIVE_DISTANCE:
		return
	var speed: float = enemy.data.run_speed if offset.length() > RUN_DISTANCE else enemy.data.walk_speed
	if chosen != null:
		speed = enemy.data.run_speed
	var direction: Vector2 = offset.normalized() + _get_separation()
	enemy.steer(_detour(direction, delta), speed * enemy.get_speed_scale())


func _get_separation() -> Vector2:
	var push: Vector2 = Vector2.ZERO
	for other: Enemy in enemy.director.enemies:
		if other == enemy:
			continue
		var offset: Vector2 = enemy.global_position - other.global_position
		var distance: float = maxf(offset.length(), 1.0)
		if distance < PERSONAL_SPACE:
			push += offset / distance * (1.0 - distance / PERSONAL_SPACE)
	return push


## Walks around a crate by moving toward the wider side of the street for a moment.
func _detour(direction: Vector2, delta: float) -> Vector2:
	_detour_time -= delta
	if _detour_time <= 0.0 and enemy.get_slide_collision_count() > 0 and absf(enemy.get_real_velocity().x) < 20.0 \
			and absf(direction.x) > 0.3:
		var blocker: Node2D = enemy.get_slide_collision(0).get_collider() as Node2D
		if blocker != null:
			_detour_time = DETOUR_TIME
			_detour_side = 1.0 if blocker.global_position.y < MIDDLE_DEPTH else -1.0
	return Vector2(direction.x * 0.25, _detour_side) if _detour_time > 0.0 else direction

class_name EnemyBrain
extends Node
## Decides where to stand and when to attack. It only ever attacks while holding a slot from the
## EncounterDirector, so a crowd takes turns.

const PATROL_WIDTH: float = 200.0
const PATROL_PAUSE: float = 1.2
const CLOSE_RANGE: float = 220.0
const ARRIVE_DISTANCE: float = 14.0
## Difference in height at which a blow still connects.
const SAME_HEIGHT: float = 70.0
const LEAP_DISTANCE: float = 300.0
const LEAP_PAUSE: float = 0.8
const RUN_DISTANCE: float = 330.0
## Gives the slot back when the player keeps out of reach this long.
const COMMIT_LIMIT: float = 3.0
const PERSONAL_SPACE: float = 95.0
const REACT_COOLDOWN: float = 1.4
## Close enough to use a mistake.
const PUNISH_RANGE: float = 460.0
## People with guns step back from someone this close, on difficulties where they know how.
const CROWDED: float = 230.0
const RETREAT_PAUSE: float = 4.0

@export var enemy: Enemy

var chosen: EnemyMove

var _cooldown: float = 0.0
var _commit_time: float = 0.0
var _react_cooldown: float = 0.0
var _home: Vector2
var _patrol_side: int = 1
var _patrol_wait: float = 0.0
var _leap_wait: float = 0.0
var _retreat_wait: float = 0.0


func _ready() -> void:
	_home = enemy.position
	_cooldown = randf_range(0.2, 0.9)


func _physics_process(delta: float) -> void:
	_react_cooldown = maxf(_react_cooldown - delta, 0.0)
	_leap_wait = maxf(_leap_wait - delta, 0.0)
	_retreat_wait = maxf(_retreat_wait - delta, 0.0)


func update(delta: float) -> void:
	if enemy.state == Enemy.State.PATROL:
		_patrol(delta)
	else:
		_engage(delta)


## Called when an attack ends or is interrupted.
func rest() -> void:
	chosen = null
	_cooldown = enemy.get_cooldown() * randf_range(0.75, 1.25)


## Strikes back as soon as a turn is free.
func hurry() -> void:
	_cooldown = 0.0


func on_player_swing(_attack: AttackData) -> void:
	if enemy.state != Enemy.State.ENGAGE or _react_cooldown > 0.0:
		return
	var offset: Vector2 = enemy.global_position - enemy.player.global_position
	if offset.x * enemy.player.facing < -20.0 or absf(offset.x) > CLOSE_RANGE + 60.0 or absf(enemy.height - enemy.player.height) > SAME_HEIGHT * 1.5:
		return
	var scale: float = GameSession.difficulty.defence_scale
	var roll: float = randf()
	var dodge: float = enemy.data.dodge_chance * scale
	if roll < dodge:
		_react(Enemy.State.DODGE)
		enemy.velocity = Vector2((1.0 if offset.x >= 0.0 else -1.0) * Enemy.DODGE_SPEED, 0.0)
	elif roll < dodge + enemy.data.block_chance * scale:
		_react(Enemy.State.BLOCK)


## Mabullet has left himself open. Better fighters take the chance.
func on_opening() -> void:
	# Bosses have answers of their own.
	if enemy is Boss or enemy.state != Enemy.State.ENGAGE or enemy.data.slot != EnemyData.Slot.MELEE or _distance_x() > PUNISH_RANGE:
		return
	if randf() < GameSession.difficulty.punish_chance:
		hurry()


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
		if _step_back():
			return
		_walk_to(enemy.director.get_station(enemy))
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
		_walk_to(_get_attack_position())


func _step_back() -> bool:
	if not GameSession.difficulty.keeps_distance or enemy.data.slot != EnemyData.Slot.RANGED or enemy is Boss or _retreat_wait > 0.0 or _distance_x() > CROWDED:
		return false
	_retreat_wait = RETREAT_PAUSE
	var away: float = 1.0 if enemy.global_position.x >= enemy.player.global_position.x else -1.0
	_react(Enemy.State.DODGE)
	enemy.velocity = Vector2(away * Enemy.DODGE_SPEED, 0.0)
	return true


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
	var rise: float = absf(enemy.player.floor_height - enemy.height)
	var is_shot: bool = chosen.kind in [EnemyMove.Kind.SHOT, EnemyMove.Kind.LOB]
	return (is_shot or rise <= SAME_HEIGHT) and distance >= chosen.distance.x and distance <= chosen.distance.y


func _get_attack_position() -> Vector2:
	var side: float = 1.0 if enemy.global_position.x >= enemy.player.global_position.x else -1.0
	var distance: float = clampf(_distance_x(), chosen.distance.x + 10.0, chosen.distance.y * 0.85)
	var goal: Vector2 = enemy.player.global_position + Vector2(side * distance, 0.0)
	var bounds: Rect2 = enemy.director.bounds
	# Backed against the end of the street: attack from the other side instead.
	if goal.x < bounds.position.x or goal.x > bounds.end.x:
		goal.x = enemy.player.global_position.x - side * distance
	return goal


func _walk_to(goal: Vector2) -> void:
	var offset: float = goal.x - enemy.global_position.x
	if _leap_wait <= 0.0 and _try_leap(offset):
		_leap_wait = LEAP_PAUSE
		return
	var push: float = _get_separation()
	if absf(offset) < ARRIVE_DISTANCE:
		if absf(push) > 0.3 and chosen == null:
			enemy.steer(Vector2(push, 0.0), enemy.data.walk_speed)
		return
	var speed: float = enemy.data.run_speed if chosen != null or absf(offset) > RUN_DISTANCE else enemy.data.walk_speed
	enemy.steer(Vector2(signf(offset) + clampf(push, -0.6, 0.6), 0.0), speed * enemy.get_speed_scale())


## Jumps over whatever blocks the way, and up to a player who stands on something.
func _try_leap(offset: float) -> bool:
	var player: Player = enemy.player
	if enemy.wall != null and signf(enemy.wall.position.x - enemy.position.x) == signf(offset):
		enemy.leap(enemy.wall.position.x, enemy.wall.height)
		return true
	var gap: float = player.global_position.x - enemy.global_position.x
	if enemy.data.slot == EnemyData.Slot.MELEE and player.floor_height > enemy.height + SAME_HEIGHT and absf(gap) < LEAP_DISTANCE:
		enemy.leap(player.global_position.x - signf(gap) * 95.0, player.floor_height)
		return true
	# Somebody under a platform he stands on: step off its nearer edge.
	if enemy.height > player.floor_height + SAME_HEIGHT and absf(gap) < 60.0:
		enemy.steer(Vector2(enemy.facing, 0.0), enemy.data.run_speed)
	return false


## Keeps a crowd from standing in one spot. Whoever attacks pushes through.
func _get_separation() -> float:
	var push: float = 0.0
	for other: Enemy in enemy.director.enemies:
		if other == enemy or absf(other.height - enemy.height) > SAME_HEIGHT:
			continue
		var offset: float = enemy.global_position.x - other.global_position.x
		if absf(offset) < PERSONAL_SPACE:
			push += (signf(offset) if offset != 0.0 else enemy.station.x) * (1.0 - absf(offset) / PERSONAL_SPACE)
	return push * (0.35 if chosen != null else 1.1)

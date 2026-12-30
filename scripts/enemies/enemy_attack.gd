class_name EnemyAttack
extends Node
## Carries out one EnemyMove: a readable warning, the strike, then an opening for the player.

## However fast the difficulty, a warning is never shorter than this.
const SHORTEST_WARNING: float = 0.35
## Share of the warning during which he still turns to follow the player.
const TRACKING: float = 0.6
const FOLLOW_UP_HURRY: float = 0.6
const MAX_AIM_ANGLE: float = deg_to_rad(30.0)
const CRASH_TIME: float = 1.5
## Lunges stop here instead of sliding through the player.
const CONTACT_DISTANCE: float = 80.0
## A gun is always announced at least this long.
const SHORTEST_AIM: float = 0.55
## Longer warning of a blow that a boss holds back.
const DELAY: float = 1.45
## The arm jumps for this long after each shot.
const KICK_TIME: float = 0.09

@export var enemy: Enemy
@export var hitbox: Hitbox

var move: EnemyMove
var warning_time: float = 1.0
var direction: Vector2 = Vector2.LEFT
## Counts attacks, so each one can be told apart.
var starts: int = 0
## True once a gun no longer follows the player: this is the moment to move.
var is_locked: bool = false

var _shots_left: int = 0
var _next_shot: float = 0.0
var _kick_left: float = 0.0


func start(new_move: EnemyMove, hurry: float = 1.0) -> void:
	move = new_move
	starts += 1
	enemy.face_player()
	var difficulty: DifficultyData = GameSession.difficulty
	var wanted: float = move.attack.startup * difficulty.warning_scale * hurry
	is_locked = false
	if move.kind == EnemyMove.Kind.SHOT:
		warning_time = maxf(wanted * difficulty.aim_scale * enemy.data.aim_scale, SHORTEST_AIM)
		enemy.sounded.emit(&"aim_raise")
	else:
		warning_time = maxf(wanted, SHORTEST_WARNING)
		enemy.sounded.emit(&"warning")
		# The marking on the ground fills more slowly too, so watching beats guessing.
		if enemy is Boss and hurry >= 1.0 and randf() < difficulty.boss_delay_chance:
			warning_time *= DELAY
	enemy.change_state(Enemy.State.WINDUP)


func update(delta: float) -> void:
	_kick_left = maxf(_kick_left - delta, 0.0)
	match enemy.state:
		Enemy.State.WINDUP:
			if enemy.time < warning_time * TRACKING:
				enemy.face_player()
				direction = _aim()
			elif not is_locked:
				is_locked = true
				if move.kind == EnemyMove.Kind.SHOT:
					enemy.sounded.emit(&"aim_lock")
			if enemy.time >= warning_time:
				_strike()
		Enemy.State.STRIKE:
			_update_strike(delta)
		Enemy.State.RECOVER:
			if enemy.time >= move.attack.recovery:
				cancel()
				enemy.change_state(Enemy.State.ENGAGE)


## Ends the attack from any point and frees the slot. Safe to call at any time.
func cancel() -> void:
	hitbox.close()
	enemy.brain.chosen = null
	if move != null:
		move = null
		enemy.brain.rest()
	enemy.director.release_slot(enemy)


func is_kicking() -> bool:
	return _kick_left > 0.0


func get_warning_progress() -> float:
	return clampf(enemy.time / warning_time, 0.0, 1.0)


func _aim() -> Vector2:
	var forward: Vector2 = Vector2(enemy.facing, 0.0)
	if move.kind != EnemyMove.Kind.SHOT:
		return forward
	# On this line, up and down mean height.
	var offset: Vector2 = Vector2(enemy.player.global_position.x - enemy.global_position.x, enemy.height - enemy.player.height)
	return forward.rotated(clampf(forward.angle_to(offset), -MAX_AIM_ANGLE, MAX_AIM_ANGLE))


func _strike() -> void:
	enemy.change_state(Enemy.State.STRIKE)
	if move.kind in [EnemyMove.Kind.SHOT, EnemyMove.Kind.LOB]:
		_shots_left = move.shots
		_next_shot = 0.0
		return
	hitbox.facing = enemy.facing
	hitbox.open(move.attack, move.damage * GameSession.difficulty.enemy_damage, move.reach, move.stagger, 0.0)
	hitbox.can_parry = move.can_parry
	enemy.sounded.emit(&"slam" if move.kind == EnemyMove.Kind.SLAM else (&"swing_axe" if enemy.data.size > 1.2 else &"swing_enemy"))
	if randf() < 0.45:
		enemy.sounded.emit(&"grunt_heavy" if enemy.data.size > 1.2 else &"shout")


func _update_strike(delta: float) -> void:
	if move.kind in [EnemyMove.Kind.SHOT, EnemyMove.Kind.LOB]:
		_update_shots(delta)
		return
	if move.kind == EnemyMove.Kind.CHARGE:
		enemy.velocity = direction * move.attack.lunge
	elif move.kind == EnemyMove.Kind.MELEE:
		var gap: float = (enemy.player.global_position.x - enemy.global_position.x) * enemy.facing
		enemy.velocity = Vector2(move.attack.lunge * enemy.facing if gap > CONTACT_DISTANCE else 0.0, 0.0)
	hitbox.elevation = enemy.height
	hitbox.tick(delta)
	# A parry inside tick() has already ended this attack.
	if enemy.state != Enemy.State.STRIKE:
		return
	if move.kind == EnemyMove.Kind.CHARGE and enemy.has_hit_wall():
		enemy.sounded.emit(&"slam")
		enemy.stagger(CRASH_TIME)
	elif enemy.time >= move.attack.active:
		_finish_strike()


func _update_shots(delta: float) -> void:
	_next_shot -= delta
	if _next_shot > 0.0:
		return
	if _shots_left <= 0:
		_finish_strike()
		return
	_shots_left -= 1
	_next_shot = move.shot_interval
	if move.kind == EnemyMove.Kind.LOB:
		EnemyGrenade.throw(enemy, enemy.player.global_position, move)
		enemy.sounded.emit(&"swing_enemy")
		return
	EnemyProjectile.spawn(enemy, direction, move)
	_kick_left = KICK_TIME
	var muzzle: Vector2 = enemy.global_position + Vector2(0.0, -enemy.height - EnemyProjectile.FLIGHT_HEIGHT) + direction * EnemyProjectile.MUZZLE
	ShotEffect.spawn(enemy.get_parent(), muzzle, PackedVector2Array([muzzle + direction * 30.0]), &"pistol")
	enemy.sounded.emit(&"enemy_shot")


func _finish_strike() -> void:
	hitbox.close()
	if move.follow_up != null and GameSession.difficulty.combo_level >= move.follow_up_level:
		start(move.follow_up, FOLLOW_UP_HURRY)
	else:
		enemy.change_state(Enemy.State.RECOVER)

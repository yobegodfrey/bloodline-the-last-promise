class_name EnemyAttack
extends Node
## Carries out one EnemyMove: a readable warning, the strike, then an opening for the player. A move may lead to the
## next one, and every blow of such a string is announced like the first.

## However fast the difficulty, a warning is never shorter than this.
const SHORTEST_WARNING: float = 0.35
## A boss gives at least this much for a blow that cannot be parried.
const SHORTEST_RED: float = 0.48
## Share of the warning during which he still turns to follow the player.
const TRACKING: float = 0.6
const FOLLOW_UP_HURRY: float = 0.6
const IMPROVISED_HURRY: float = 0.8
## Blows added in the heat of the fight have less weight behind them.
const IMPROVISED_STRENGTH: float = 0.75
const MAX_AIM_ANGLE: float = deg_to_rad(30.0)
const CRASH_TIME: float = 1.5
## Lunges stop here instead of sliding through the player.
const CONTACT_DISTANCE: float = 80.0
## A gun is always announced at least this long.
const SHORTEST_AIM: float = 0.55
## Longer warning of a blow that a boss holds back.
const DELAY: float = 1.45
## No string is longer than this, whatever the data says.
const MOST_STRIKES: int = 5
## Every blow after the first leaves him open a little longer at the end.
const TIRED: float = 0.22
## How far away Mabullet may be for a string to go on.
const NEAR_ENOUGH: float = 130.0

@export var enemy: Enemy
@export var hitbox: Hitbox

var move: EnemyMove
var warning_time: float = 1.0
var direction: Vector2 = Vector2.LEFT
## Counts attacks, so each one can be told apart.
var starts: int = 0
## True once a gun no longer follows the player: this is the moment to move.
var is_locked: bool = false
## Blows of the current string so far, this one included.
var strikes: int = 0

var _shots_left: int = 0
var _next_shot: float = 0.0
var _has_hit: bool = false
var _strength: float = 1.0


func _ready() -> void:
	hitbox.landed.connect(func(_target: Hurtbox, _hit: HitData, result: Hurtbox.Result) -> void:
		_has_hit = _has_hit or result == Hurtbox.Result.HIT)


func start(new_move: EnemyMove, hurry: float = 1.0) -> void:
	strikes = strikes + 1 if move != null else 1
	if strikes == 1:
		_strength = 1.0
	move = new_move
	starts += 1
	_has_hit = false
	enemy.face_player()
	enemy.director.note_strike(enemy)
	if enemy is Boss:
		enemy.note_blow(move, strikes)
	var shortest: float = SHORTEST_RED if enemy is Boss and not move.can_parry else SHORTEST_WARNING
	var difficulty: DifficultyData = GameSession.difficulty
	var wanted: float = move.attack.startup * difficulty.warning_scale * hurry
	is_locked = false
	if move.kind == EnemyMove.Kind.SHOT:
		warning_time = maxf(wanted * difficulty.aim_scale * enemy.data.aim_scale, SHORTEST_AIM)
		enemy.sounded.emit(&"aim_raise")
	else:
		warning_time = maxf(wanted, shortest)
		enemy.sounded.emit(&"warning")
		# The marking on the ground fills more slowly too, so watching beats guessing.
		if strikes == 1 and hurry >= 1.0 and randf() < _get_delay_chance():
			warning_time *= DELAY
	enemy.change_state(Enemy.State.WINDUP)


## Bosses hold a blow back now and then. Others only do it to somebody who always rolls too soon.
func _get_delay_chance() -> float:
	if enemy is Boss:
		return GameSession.difficulty.boss_delay_chance
	return enemy.get_reading() * enemy.player.combat.memory.get_habit(&"roll")


func update(delta: float) -> void:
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
			if enemy.time >= get_recovery():
				cancel()
				enemy.change_state(Enemy.State.ENGAGE)


## The longer the string, the longer he needs afterwards. That is the player's turn.
func get_recovery() -> float:
	return move.attack.recovery * (1.0 + TIRED * maxi(strikes - 1, 0))


## Ends the attack from any point and frees the slot. Safe to call at any time.
func cancel() -> void:
	hitbox.close()
	enemy.brain.chosen = null
	strikes = 0
	if move != null:
		move = null
		enemy.brain.rest()
	enemy.director.release_slot(enemy)


func get_warning_progress() -> float:
	return clampf(enemy.time / warning_time, 0.0, 1.0)


## Blows that may still come after this one, for the marks over his head.
func count_ahead() -> int:
	var next: EnemyMove = move
	var count: int = 0
	while next != null and next.follow_up != null and next.follow_up_level <= _get_combo_level() and count + strikes < MOST_STRIKES:
		next = next.follow_up
		count += 1
	return count


func _get_combo_level() -> int:
	return GameSession.difficulty.combo_level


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
	hitbox.open(move.attack, move.damage * GameSession.difficulty.enemy_damage * _strength, move.reach, move.stagger, 0.0)
	hitbox.can_parry = move.can_parry
	enemy.sounded.emit(&"slam" if move.kind == EnemyMove.Kind.SLAM else enemy.get_swing_sound())
	if randf() < 0.45:
		enemy.sounded.emit(EnemySounds.get_shout(enemy))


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
		enemy.sounded.emit(&"throw")
		return
	EnemyProjectile.spawn(enemy, direction, move)
	var gun: EnemyVisual = enemy.get_node(^"Visual")
	var muzzle: Vector2 = enemy.global_position + gun.get_muzzle()
	gun.note_shot()
	ShotEffect.spawn(enemy.get_parent(), muzzle, PackedVector2Array([muzzle + direction * 30.0]), gun.get_gun(), 0.0, enemy.data.size)
	enemy.sounded.emit(EnemySounds.get_shot(enemy))


func _finish_strike() -> void:
	hitbox.close()
	var next: EnemyMove = _get_next()
	if next != null:
		start(next, FOLLOW_UP_HURRY if next.can_parry or not enemy is Boss else IMPROVISED_HURRY)
		return
	if enemy is Boss:
		next = enemy.improvise(strikes, _has_hit)
		if next != null:
			# What cannot be parried is given more time.
			start(next, IMPROVISED_HURRY if next.can_parry else 1.0)
			_strength = IMPROVISED_STRENGTH
			return
	enemy.change_state(Enemy.State.RECOVER)
	enemy.director.pass_turn(enemy)


## The next blow of the string, or null when it ends here.
func _get_next() -> EnemyMove:
	if strikes >= MOST_STRIKES or enemy.player.combat.health.is_dead():
		return null
	var level: int = _get_combo_level()
	var next: EnemyMove = move.follow_up if level >= move.follow_up_level else null
	if move.alternate != null and level >= move.alternate_level and randf() < GameSession.difficulty.mixup_chance:
		next = move.alternate
	if next == null:
		return null
	match move.follow_on:
		EnemyMove.Follow.HIT:
			return next if _has_hit else null
		EnemyMove.Follow.NEAR:
			var gap: float = absf(enemy.player.global_position.x - enemy.global_position.x)
			return next if gap <= next.reach + next.attack.lunge * next.attack.active + NEAR_ENOUGH else null
	return next

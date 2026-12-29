class_name Enemy
extends CharacterBody2D
## An enemy's body: health, reactions and movement. EnemyBrain decides and EnemyAttack strikes.

signal state_changed(state: State)
signal defeated(enemy: Enemy)
signal sounded(sound: StringName)

enum State {
	PATROL, ALERT, ENGAGE, WINDUP, STRIKE, RECOVER, BLOCK, DODGE, STAGGER, KNOCKDOWN, GETUP, DEAD, SCRIPTED,
}

const GRAVITY: float = 3000.0
const LAUNCH: float = 460.0
const FRICTION: float = 1700.0
const AIR_FRICTION: float = 250.0
const ACCELERATION: float = 2600.0
const DEPTH_RATIO: float = 0.6
const ALERT_TIME: float = 0.45
const BLOCK_TIME: float = 0.7
const DODGE_TIME: float = 0.3
const DODGE_SPEED: float = 760.0
const STAGGER_TIME: float = 0.5
const DOWN_TIME: float = 0.7
const GETUP_TIME: float = 0.35
const DEAD_TIME: float = 1.2
## Bonus for the first blow on someone who has not noticed him.
const SURPRISE_DAMAGE: float = 3.0
const ATTACK_STATES: Array[State] = [State.WINDUP, State.STRIKE, State.RECOVER]

@export var data: EnemyData

var player: Player
var director: EncounterDirector
var state: State = State.PATROL
## Seconds spent in the current state.
var time: float = 0.0
var facing: int = -1
## False until he has noticed Mabullet.
var is_aware: bool = false
var height: float = 0.0
var shield_left: float = 0.0
var shield_full: float = 0.0
## Clothing from Cast.OUTFITS, set by the encounter.
var outfit: StringName = &""
## Side of the player (x) and depth offset (y) where it waits. Set by the director.
var station: Vector2 = Vector2(1.0, 0.0)

var _vertical_speed: float = 0.0
var _poise_left: float = 0.0
var _guard_left: float = 0.0
var _stagger_time: float = STAGGER_TIME
var _wanted: Vector2 = Vector2.ZERO

@onready var health: Health = $Health
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var brain: EnemyBrain = $Brain
@onready var attack: EnemyAttack = $Attack


func _ready() -> void:
	health.maximum = data.health
	health.maximum_armour = data.armour
	health.refill()
	shield_full = data.shield
	shield_left = shield_full
	_poise_left = data.poise
	hurtbox.body_height *= data.size
	hurtbox.half_width *= data.size
	hurtbox.is_boss = data.is_boss
	hurtbox.fury_damage_scale = data.fury_damage_scale
	hurtbox.interceptor = _intercept
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	player.combat.swing_started.connect(brain.on_player_swing)


func _physics_process(delta: float) -> void:
	time += delta
	if state != State.STAGGER and state != State.KNOCKDOWN:
		_guard_left = maxf(_guard_left - delta, 0.0)
	_poise_left = minf(_poise_left + data.poise * 0.3 * delta, data.poise)
	_apply_gravity(delta)
	_wanted = Vector2.ZERO
	_update_state(delta)
	var rate: float = FRICTION if _wanted.is_zero_approx() else ACCELERATION
	if height > 0.0:
		rate = AIR_FRICTION
	velocity = velocity.move_toward(_wanted, rate * delta)
	move_and_slide()
	hurtbox.elevation = height


## Asks to move this way on the plane during the current tick.
func steer(direction: Vector2, speed: float) -> void:
	_wanted = direction.limit_length(1.0) * speed * Vector2(1.0, DEPTH_RATIO)


## Runs away, for example when the boss has fallen.
func give_up() -> void:
	attack.cancel()
	hurtbox.remove_from_group(Hurtbox.GROUP)
	change_state(State.DEAD)


func change_state(next: State) -> void:
	is_aware = is_aware or not next in [State.PATROL, State.DEAD]
	state = next
	time = 0.0
	state_changed.emit(next)


func is_attacking() -> bool:
	return state in ATTACK_STATES


func can_fight() -> bool:
	return state != State.DEAD and state != State.SCRIPTED


func face_player() -> void:
	var offset: float = player.global_position.x - global_position.x
	if absf(offset) > 4.0:
		facing = 1 if offset > 0.0 else -1


func wake_up() -> void:
	if state == State.PATROL:
		face_player()
		sounded.emit(&"alert")
		change_state(State.ALERT)


func stagger(seconds: float = STAGGER_TIME) -> void:
	attack.cancel()
	_stagger_time = seconds
	_poise_left = data.poise
	_guard_left = data.stagger_guard
	change_state(State.STAGGER)


## Walls to the left and right count. Brushing along the kerb does not.
func has_hit_wall() -> bool:
	return is_on_wall() and absf(get_wall_normal().x) > 0.7


## Called when the player guards one of this enemy's blows.
func on_parried() -> void:
	velocity = Vector2(-facing * 240.0, 0.0)
	stagger(0.9)


## Bosses override these three to change with their phase.
func get_moves() -> Array[EnemyMove]:
	return data.moves


func get_speed_scale() -> float:
	return director.speed_scale


func get_cooldown() -> float:
	return data.cooldown * GameSession.difficulty.cooldown_scale


func _update_state(delta: float) -> void:
	match state:
		State.PATROL, State.ENGAGE:
			brain.update(delta)
		State.ALERT:
			face_player()
			if time >= ALERT_TIME:
				change_state(State.ENGAGE)
		State.WINDUP, State.STRIKE, State.RECOVER:
			attack.update(delta)
		State.BLOCK:
			face_player()
			_end_after(BLOCK_TIME, State.ENGAGE)
		State.DODGE:
			_end_after(DODGE_TIME, State.ENGAGE)
		State.STAGGER:
			_end_after(_stagger_time, State.ENGAGE)
		State.KNOCKDOWN:
			if height > 0.0:
				time = 0.0
			_end_after(DOWN_TIME, State.GETUP)
		State.GETUP:
			_end_after(GETUP_TIME, State.ENGAGE)
		State.DEAD:
			if time >= DEAD_TIME:
				queue_free()


func _end_after(seconds: float, next: State) -> void:
	if time >= seconds:
		change_state(next)


func _apply_gravity(delta: float) -> void:
	if height <= 0.0 and _vertical_speed <= 0.0:
		return
	_vertical_speed -= GRAVITY * delta
	height = maxf(height + _vertical_speed * delta, 0.0)
	if height == 0.0:
		_vertical_speed = 0.0


func _intercept(hit: HitData) -> Hurtbox.Result:
	if state in [State.SCRIPTED, State.GETUP] or (state == State.KNOCKDOWN and height <= 0.0 and time > 0.1):
		return Hurtbox.Result.IGNORED
	if state == State.DODGE:
		return Hurtbox.Result.DODGED
	if state == State.PATROL and hit.source is Player:
		hit.damage *= SURPRISE_DAMAGE
	if hit.is_fury or hit.kind == HitData.Kind.EXPLOSIVE or not _guards_against(hit):
		return Hurtbox.Result.HIT
	if hit.kind != HitData.Kind.HEAVY:
		sounded.emit(&"block")
		return Hurtbox.Result.BLOCKED
	# Heavy attacks smash through a raised guard at once, and wear a shield down.
	if state != State.BLOCK:
		shield_left -= hit.stagger
		sounded.emit(&"block")
		if shield_left > 0.0:
			velocity = hit.knockback * 0.5
			return Hurtbox.Result.BLOCKED
	sounded.emit(&"guard_break")
	stagger(1.1)
	return Hurtbox.Result.HIT


## A shield covers the front except while attacking or off balance, which is the player's opening.
func _guards_against(hit: HitData) -> bool:
	var shielded: bool = shield_left > 0.0 and state in [State.PATROL, State.ALERT, State.ENGAGE]
	if not shielded and state != State.BLOCK:
		return false
	return (hit.source.global_position.x - global_position.x) * facing >= 0.0


func _on_damaged(hit: HitData, _amount: float) -> void:
	if randf() < 0.45:
		sounded.emit(&"grunt_heavy" if data.size > 1.2 else &"grunt")
	if state == State.PATROL:
		wake_up()
	director.alert_all()
	if state == State.SCRIPTED:
		return
	# Armour keeps him standing until it breaks.
	if health.armour > 0.0:
		return
	if _guard_left > 0.0 and state != State.STAGGER:
		return
	_poise_left -= hit.stagger
	if hit.knocks_down and hit.stagger >= data.poise * 0.5:
		_fall(hit)
	elif _poise_left <= 0.0 and state != State.KNOCKDOWN:
		velocity = hit.knockback
		# Being hit must not cut short, or endlessly renew, a longer opening such as a broken guard.
		if state != State.STAGGER or _stagger_time - time < STAGGER_TIME:
			stagger()
	else:
		velocity += hit.knockback * 0.3


func _fall(hit: HitData) -> void:
	attack.cancel()
	velocity = hit.knockback
	_vertical_speed = LAUNCH
	_guard_left = data.stagger_guard
	change_state(State.KNOCKDOWN)


func _on_died(hit: HitData) -> void:
	sounded.emit(&"boss_fall" if data.is_boss else &"fall")
	attack.cancel()
	velocity = hit.knockback
	_vertical_speed = LAUNCH
	change_state(State.DEAD)
	defeated.emit(self)

class_name TrainingDummy
extends CharacterBody2D
## A sparring target for the test arena. It reacts to every kind of hit and can attack on a timer.
## It is not an enemy: real AI arrives in step 6.

enum State { IDLE, STAGGER, DOWN, WINDUP, STRIKE, DEAD }

const STAGGER_TIME: float = 0.5
const DOWN_TIME: float = 1.0
const FRICTION: float = 1600.0
const ATTACK_DAMAGE: float = 12.0
const ATTACK_REACH: float = 190.0
const GRAVITY: float = 1700.0
const JUGGLE_LIFT: float = 280.0

var ink: InkBatch = InkBatch.new()

@export var title: String = "Dummy"
@export var color: Color = Color(0.6, 0.5, 0.35)
## Stagger needed to interrupt it. Recovers over time.
@export var poise: float = 30.0
@export var attack: AttackData
@export var attacks_enabled: bool = false
@export var attack_interval: float = 2.0
@export var respawn_time: float = 1.5
@export var player: Player

var state: State = State.IDLE
var facing: int = -1
var height: float = 0.0
var vertical_speed: float = 0.0

var _time: float = 0.0
var _poise_left: float
var _flinch: float = 0.0
var _attack_wait: float = 1.0
var _home: Vector2

@onready var health: Health = $Health
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hitbox: Hitbox = $Hitbox


func _ready() -> void:
	_home = position
	_poise_left = poise
	health.damaged.connect(_on_damaged)
	health.died.connect(func(hit: HitData) -> void:
		velocity = hit.knockback
		_enter(State.DEAD)
	)


func _physics_process(delta: float) -> void:
	_time += delta
	_flinch = maxf(_flinch - delta * 5.0, 0.0)
	_poise_left = minf(_poise_left + poise * 0.35 * delta, poise)
	velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)
	match state:
		State.IDLE:
			facing = 1 if player.global_position.x > global_position.x else -1
			_attack_wait -= delta
			if attacks_enabled and _attack_wait <= 0.0 and not player.combat.health.is_dead():
				_enter(State.WINDUP)
		State.STAGGER:
			if _time >= STAGGER_TIME:
				_enter(State.IDLE)
		State.DOWN:
			if _time >= DOWN_TIME:
				_enter(State.IDLE)
		State.WINDUP:
			if _time >= attack.startup:
				_enter(State.STRIKE)
				hitbox.facing = facing
				hitbox.open(attack, ATTACK_DAMAGE, ATTACK_REACH, 20.0, 0.0)
		State.STRIKE:
			hitbox.tick(delta)
			if _time >= attack.active:
				hitbox.close()
			if _time >= attack.active + attack.recovery:
				_enter(State.IDLE)
		State.DEAD:
			if _time >= respawn_time:
				reset()
	if height > 0.0 or vertical_speed > 0.0:
		_time = 0.0
		vertical_speed -= GRAVITY * delta
		height = maxf(height + vertical_speed * delta, 0.0)
		if height == 0.0:
			vertical_speed = 0.0
	hurtbox.elevation = height
	move_and_slide()
	queue_redraw()


## Called by the player's guard. The attacker is thrown off balance.
func on_parried() -> void:
	velocity = Vector2(-facing * 260.0, 0.0)
	_enter(State.STAGGER)


func reset() -> void:
	position = _home
	velocity = Vector2.ZERO
	height = 0.0
	vertical_speed = 0.0
	_poise_left = poise
	health.refill()
	_enter(State.IDLE)


func _enter(next: State) -> void:
	hitbox.close()
	state = next
	_time = 0.0
	if next == State.IDLE:
		_attack_wait = attack_interval


func _on_damaged(hit: HitData, _amount: float) -> void:
	_flinch = 1.0
	# Armour shrugs off everything except the damage that leaks through.
	if health.armour > 0.0:
		return
	if height > 0.0:
		vertical_speed = -1700.0 if hit.slams else JUGGLE_LIFT
		return
	if hit.launch > 0.0:
		vertical_speed = hit.launch
		velocity = hit.knockback * 0.2
		_enter(State.DOWN)
		return
	_poise_left -= hit.stagger
	if hit.knocks_down and state != State.DOWN:
		velocity = hit.knockback
		_enter(State.DOWN)
	elif _poise_left <= 0.0 and state != State.DOWN:
		_poise_left = poise
		velocity = hit.knockback
		_enter(State.STAGGER)
	else:
		velocity += hit.knockback * 0.35


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var tint: Color = color.lerp(Color.WHITE, _flinch * 0.7)
	if state == State.WINDUP:
		# Readable warning: the figure pulses red until the blow.
		tint = color.lerp(Color(1.0, 0.15, 0.1), 0.5 + 0.5 * sin(_time * 24.0))
	elif state == State.STRIKE:
		tint = Color(1.0, 0.3, 0.2)
	ink.draw_circle(Vector2.ZERO, 40.0, Color(0, 0, 0, 0.3))
	var tilt: float = -0.35 * facing if state == State.STAGGER else 0.0
	if state in [State.DOWN, State.DEAD]:
		tilt = -PI * 0.5 * facing * minf(_time / 0.2, 1.0)
	ink.draw_set_transform(Vector2(randf_range(-6, 6) * _flinch, -height), tilt)
	ink.draw_line(Vector2(0, 0), Vector2(0, -90), tint.darkened(0.3), 30.0)
	ink.draw_line(Vector2(0, -80), Vector2(0, -170), tint, 62.0)
	ink.draw_circle(Vector2(0, -192), 26.0, tint)
	ink.draw_circle(Vector2(24 * facing, -190), 6.0, tint)
	if health.armour > 0.0:
		ink.draw_rect(Rect2(-36, -172, 72, 84), Color(0.75, 0.8, 0.9), false, 8.0)
	var arm: Vector2 = Vector2(facing * 60.0, -140.0)
	if state == State.WINDUP:
		arm = Vector2(-facing * 50.0, -190.0)
	elif state == State.STRIKE:
		arm = Vector2(facing * 150.0, -130.0)
	ink.draw_line(Vector2(0, -150), arm, tint, 20.0)
	ink.draw_set_transform(Vector2.ZERO)
	var share: float = health.current / health.maximum
	ink.draw_rect(Rect2(-60, -262, 120, 10), Color(0, 0, 0, 0.6))
	ink.draw_rect(Rect2(-60, -262, 120 * share, 10), Color(0.9, 0.25, 0.2))
	ink.draw_string(ThemeDB.fallback_font, Vector2(-120, -272), title, HORIZONTAL_ALIGNMENT_CENTER, 240, 22)

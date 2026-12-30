class_name PlayerDodgeState
extends PlayerState
## A combat roll to the held side, or forwards when nothing is held: he ducks, turns once over shoulder and back
## while he travels, and comes up ready to run or strike.

## Height of the body while it is rolled up. A standing one is 210.
const CURLED_HEIGHT: float = 120.0
## Slower than this share of the planned speed means that something is in the way.
const BLOCKED: float = 0.3
## Attacks that may be asked for at any moment of the roll. They start as soon as his feet are under him.
const ATTACKS: Dictionary = {&"attack_light": &"dodge", &"attack_heavy": &"heavy", &"shoot": &"shoot"}

## How much of the turn is done, from 0 to 1.
var turn: float = 0.0

var _elapsed: float = 0.0
var _direction: float = 1.0
var _is_blocked: bool = false
var _queued: StringName = &""
var _planned: float = 0.0
var _last_x: float = 0.0
var _full_height: float = 0.0


func enter() -> void:
	player.combat.memory.note_action(&"roll")
	_elapsed = 0.0
	turn = 0.0
	_is_blocked = false
	_queued = &""
	_planned = 0.0
	_last_x = player.position.x
	_full_height = player.combat.hurtbox.body_height
	var side: float = player.input.get_move().x
	_direction = signf(side) if absf(side) > 0.2 else float(player.facing)
	player.face_towards(_direction)
	player.visual.roll_turn = 0.0
	player.visual.play(&"dodge", player.movement.dodge_time, true)


func exit() -> void:
	player.is_invulnerable = false
	player.combat.hurtbox.body_height = _full_height
	player.start_dodge_cooldown()


func physics_update(delta: float) -> StringName:
	var data: PlayerMovementData = player.movement
	_elapsed += delta
	if _planned > 0.0 and absf(player.position.x - _last_x) < _planned * BLOCKED:
		_is_blocked = true
	_last_x = player.position.x
	_turn(delta)
	var speed: float = 0.0 if _is_blocked else _get_speed()
	player.velocity = Vector2(_direction * speed, 0.0)
	_planned = speed * delta
	player.is_invulnerable = _elapsed >= data.dodge_safe_window.x and _elapsed <= data.dodge_safe_window.y
	# While he cannot be hurt, blows still reach his full height, so that a well timed roll under one is rewarded.
	player.combat.hurtbox.body_height = _full_height if player.is_invulnerable else CURLED_HEIGHT
	for action: StringName in ATTACKS:
		if player.input.consume(action):
			_queued = ATTACKS[action]
	if _elapsed < data.dodge_tuck_time + data.dodge_turn_time:
		return &""
	return _recover()


func get_age() -> float:
	return _elapsed


## Feet on the ground again: from here he can strike, jump or simply run on.
func _recover() -> StringName:
	if _queued != &"":
		if _queued == &"shoot":
			# Straight from the roll into a shot.
			player.input.press(&"shoot")
			return &"Shoot"
		player.combat.attack_request = _queued
		return &"Attack"
	if player.input.consume(&"jump"):
		return &"Jump"
	var data: PlayerMovementData = player.movement
	var wants_on: bool = absf(player.input.get_move().x) > 0.2
	return &"Ground" if _elapsed >= data.dodge_time * (0.88 if wants_on else 1.0) else &""


## Stopped early in the turn, he rocks back onto his feet. Stopped late, he finishes it.
func _turn(delta: float) -> void:
	var data: PlayerMovementData = player.movement
	if _elapsed <= data.dodge_tuck_time:
		return
	var goal: float = 0.0 if _is_blocked and turn < 0.5 else 1.0
	turn = move_toward(turn, goal, delta / data.dodge_turn_time)
	# He goes over a little faster in the middle than at both ends.
	player.visual.roll_turn = lerpf(turn, smoothstep(0.0, 1.0, turn), 0.4)


func _get_speed() -> float:
	var data: PlayerMovementData = player.movement
	if _elapsed < data.dodge_tuck_time:
		return lerpf(data.run_speed, data.dodge_speed, _elapsed / data.dodge_tuck_time)
	var left: float = data.dodge_time - data.dodge_tuck_time - data.dodge_turn_time
	# Out of the roll he is already running, if that is what he is asked for.
	var after: float = data.run_speed if player.input.get_run().x == _direction else data.busy_speed
	return lerpf(data.dodge_speed, after, clampf((_elapsed - data.dodge_tuck_time - data.dodge_turn_time) / left, 0.0, 1.0))

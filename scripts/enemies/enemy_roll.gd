class_name EnemyRoll
extends RefCounted
## A combat roll along the ground, for enemies whose data says `rolls`: he ducks, goes over shoulder and back while he
## travels, and gets up. Movement, picture, the part in which he cannot be hit and the size of the target all follow
## the same clock. The picture is RollArt, the same as for Mabullet.

const TUCK_TIME: float = 0.12
const TURN_TIME: float = 0.38
## Getting up. He can be hit, and cannot do anything yet: this is the opening.
const RISE_TIME: float = 0.2
const TIME: float = TUCK_TIME + TURN_TIME + RISE_TIME
## He cannot be hit from the first duck until this much of the turn is done, when his feet come down.
const SAFE_TURN: float = 0.85
## Height of the target while he is rolled up, as a share of his full height.
const CURLED: float = 0.57
## Share of the top speed at the start of the duck and at the end of getting up.
const FIRST_SPEED: float = 0.4
const LAST_SPEED: float = 0.2
const SHORTEST: float = 260.0
const LONGEST: float = 480.0
## How far beyond Mabullet he comes up.
const PAST: float = 150.0
const AWAY: float = 340.0
## Slower than this share of the planned speed means that something is in the way.
const BLOCKED: float = 0.3

var is_active: bool = false
## How much of the turn is done, from 0 to 1.
var turn: float = 0.0

var _enemy: Enemy
var _time: float = 0.0
var _way: int = 1
var _speed: float = 0.0
var _planned: float = 0.0
var _last_x: float = 0.0
var _is_blocked: bool = false


func _init(enemy: Enemy) -> void:
	_enemy = enemy


## Rolls to `to_x`, always forwards: he turns that way first.
func start(to_x: float) -> void:
	var distance: float = clampf(absf(to_x - _enemy.position.x), SHORTEST, LONGEST)
	_way = 1 if to_x >= _enemy.position.x else -1
	_speed = distance / (TUCK_TIME * (FIRST_SPEED + 1.0) * 0.5 + TURN_TIME + RISE_TIME * (1.0 + LAST_SPEED) * 0.5)
	_time = 0.0
	turn = 0.0
	_planned = 0.0
	_last_x = _enemy.position.x
	_is_blocked = false
	is_active = true
	_enemy.facing = _way


## The velocity for this tick.
func update(delta: float) -> float:
	if _planned > 0.0 and absf(_enemy.position.x - _last_x) < _planned * BLOCKED:
		_is_blocked = true
	_last_x = _enemy.position.x
	_time += delta
	if _time > TUCK_TIME:
		# Stopped early he rocks back onto his feet, stopped late he finishes. He never turns on the spot.
		turn = move_toward(turn, 0.0 if _is_blocked and turn < 0.5 else 1.0, delta / TURN_TIME)
	var speed: float = 0.0 if _is_blocked else _speed * _get_pace()
	_planned = speed * delta
	return speed * _way


func is_over() -> bool:
	return _time >= TIME


func is_safe() -> bool:
	return is_active and not _is_blocked and turn < SAFE_TURN


## How far he has got up after the turn, from 0 to 1.
func get_rise() -> float:
	return clampf((_time - TUCK_TIME - TURN_TIME) / RISE_TIME, 0.0, 1.0)


func _get_pace() -> float:
	if _time < TUCK_TIME:
		return lerpf(FIRST_SPEED, 1.0, _time / TUCK_TIME)
	return lerpf(1.0, LAST_SPEED, get_rise())


## Whether the ground is level and free all the way to `to_x`.
static func is_clear(enemy: Enemy, to_x: float) -> bool:
	var bounds: Rect2 = enemy.director.bounds
	if to_x < bounds.position.x or to_x > bounds.end.x:
		return false
	var steps: int = ceili(absf(to_x - enemy.position.x) / 24.0)
	for i: int in range(1, steps + 1):
		var x: float = lerpf(enemy.position.x, to_x, i / float(steps))
		if Ledge.find_wall(x, enemy.height) != null or absf(Ledge.find_floor(x, enemy.height) - enemy.height) > 1.0:
			return false
	if enemy.height > 1.0:
		return true
	for gap: Gap in enemy.get_tree().get_nodes_in_group(&"gaps"):
		var from: float = gap.global_position.x - gap.width * 0.5
		if maxf(enemy.position.x, to_x) > from and minf(enemy.position.x, to_x) < from + gap.width:
			return false
	return true

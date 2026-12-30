class_name Chase
extends Node
## The van flees while its crew throws drums. Falling too far behind loses it.

signal finished(caught_up: bool)

const START_GAP: float = 900.0
const LOST_GAP: float = 2700.0
const THROW_TIME: float = 1.55
## How the van adapts, so whoever keeps running keeps it in sight, and whoever stops loses it: gap -> speed.
const SPEEDS: Array = [[700.0, 790.0], [1000.0, 655.0], [INF, 610.0]]

var player: Player
var actors: Node2D
var is_running: bool = false
## What he runs after, from PropArt.
var vehicle: String = "van"
var drum_hits: int = 0

var _van: Node2D
var _finish_x: float = 0.0
var _throw_wait: float = 1.2


func start(finish_x: float) -> void:
	_finish_x = finish_x
	_van = PropArt.new()
	_van.kind = vehicle
	_van.open = true
	_van.position = Vector2(player.position.x + START_GAP, 800.0)
	actors.add_child(_van)
	is_running = true


## 1 while close behind, 0 when the van is lost.
func get_closeness() -> float:
	return clampf(1.0 - (_get_gap() - START_GAP) / (LOST_GAP - START_GAP), 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if not is_running or player.combat.health.is_dead():
		return
	for step: Array in SPEEDS:
		if _get_gap() < step[0]:
			_van.position.x += step[1] * delta
			break
	_van.position.y = 800.0 + sin(_van.position.x * 0.012) * 3.0
	_throw_wait -= delta
	if _throw_wait <= 0.0:
		_throw_wait = THROW_TIME * lerpf(1.0, GameSession.difficulty.cooldown_scale, 0.5)
		_throw()
	if _get_gap() >= LOST_GAP:
		_stop(false)
	elif player.position.x >= _finish_x:
		_stop(true)


func _get_gap() -> float:
	return _van.position.x - player.position.x


func _throw() -> void:
	var drum: RollingHazard = RollingHazard.new()
	drum.player = player
	drum.position = Vector2(_van.position.x - 240.0, Ledge.PLANE_Y)
	drum.struck.connect(func() -> void: drum_hits += 1)
	actors.add_child(drum)
	AudioManager.play_at(&"drum_hit", drum.position, -3.0)


func _stop(caught_up: bool) -> void:
	is_running = false
	var tween: Tween = _van.create_tween()
	tween.tween_property(_van, ^"position:x", _van.position.x + 2600.0, 2.2)
	tween.tween_callback(_van.queue_free)
	finished.emit(caught_up)

class_name WatchLight
extends Node2D
## A camera or searchlight sweeping the ground. Standing in its pool for a moment raises the alarm.

signal spotted

const PATIENCE: float = 0.55
## After an alarm it stays dark, so one mistake is not punished twice.
const BLIND_TIME: float = 9.0

var ink: InkBatch = InkBatch.new()

@export var radii: Vector2 = Vector2(180, 78)
## Distance it sweeps to each side.
@export var sweep: float = 520.0
@export var sweep_time: float = 6.0
@export var depth_sweep: float = 90.0
@export var offset: float = 0.0
@export var source_height: float = 640.0
@export var is_enabled: bool = true

var player: Player

var _age: float = 0.0
var _seen: float = 0.0
var _blind: float = 0.0
var _pool: Vector2 = Vector2.ZERO


func _ready() -> void:
	add_to_group(&"watch_lights")
	_age = offset


func _physics_process(delta: float) -> void:
	if InkBatch.is_near_view(self, sweep + 300.0):
		queue_redraw()
	_blind = maxf(_blind - delta, 0.0)
	if not is_enabled or _blind > 0.0:
		_seen = 0.0
		return
	_age += delta
	var turn: float = TAU * _age / sweep_time
	_pool = Vector2(sin(turn) * sweep, sin(turn * 0.5) * depth_sweep)
	var gap: Vector2 = (player.global_position - global_position - _pool) / radii
	_seen = _seen + delta if gap.length() < 1.0 else maxf(_seen - delta, 0.0)
	if _seen >= PATIENCE:
		_seen = 0.0
		_blind = BLIND_TIME
		spotted.emit()


## Centre of the lit pool in the world.
func get_pool() -> Vector2:
	return global_position + _pool


func is_watching() -> bool:
	return is_enabled and _blind <= 0.0


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var lamp: Vector2 = Vector2(0, -source_height)
	InkArt.box(ink, Rect2(lamp.x - 30, lamp.y - 18, 60, 36), Color(0.3, 0.33, 0.38), 5.0)
	if not is_watching():
		ink.draw_circle(lamp + Vector2(0, 8), 9.0, Color(0.3, 0.3, 0.32))
		return
	var color: Color = Color(1.0, 0.95, 0.65).lerp(EnemyVisual.DANGER_COLOR, _seen / PATIENCE)
	ink.draw_colored_polygon(PackedVector2Array([lamp + Vector2(-12, 14), lamp + Vector2(12, 14), _pool + Vector2(radii.x, 0), _pool - Vector2(radii.x, 0)]), Color(color, 0.1))
	var pool: PackedVector2Array = FigureArt._oval(_pool, radii)
	ink.draw_colored_polygon(pool, Color(color, 0.3))
	pool.append(pool[0])
	ink.draw_polyline(pool, Color(color, 0.9), 5.0)
	ink.draw_circle(lamp + Vector2(0, 8), 13.0, color)

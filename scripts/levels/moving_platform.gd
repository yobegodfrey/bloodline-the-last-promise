class_name MovingPlatform
extends Node2D
## A barge or load that crosses a gap and carries whoever stands on it. It waits at both ends.

var ink: InkBatch = InkBatch.new()

@export var half_width: float = 190.0
## Distance it travels to each side of where it was placed.
@export var travel: float = 200.0
@export var speed: float = 210.0
@export var wait_time: float = 1.4

var player: Player

var _home: float = 0.0
var _side: float = 1.0
var _wait: float = 0.0


func _ready() -> void:
	add_to_group(&"platforms")
	_home = position.x
	position.x = _home - travel


func _physics_process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		return
	var goal: float = _home + travel * _side
	var step: float = move_toward(position.x, goal, speed * delta) - position.x
	if carries(player.position) and not player.is_airborne():
		player.position.x += step
	position.x += step
	if is_equal_approx(position.x, goal):
		_side = -_side
		_wait = wait_time


func carries(point: Vector2) -> bool:
	return absf(point.x - global_position.x) <= half_width + 20.0


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	InkArt.box(ink, Rect2(-half_width, 616, half_width * 2.0, 440), Color(0.45, 0.33, 0.24), 8.0)
	for i: int in 6:
		ink.draw_line(Vector2(-half_width, 680 + i * 62), Vector2(half_width, 680 + i * 62), Color(InkArt.INK, 0.45), 4.0)
	InkArt.box(ink, Rect2(-half_width - 8, 1050, half_width * 2.0 + 16, 40), Color(0.75, 0.55, 0.2), 6.0)
	for x: float in [-half_width + 20.0, half_width - 40.0]:
		InkArt.box(ink, Rect2(x, 590, 20, 40), Color(0.35, 0.36, 0.42), 4.0)

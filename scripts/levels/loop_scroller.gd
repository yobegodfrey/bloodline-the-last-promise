class_name LoopScroller
extends Node2D
## Moves its children and starts again after one period, so a few blocks pass by for ever.
## Blocks one period apart must look the same, or the view jumps at every restart.

@export var speed: Vector2 = Vector2(-1500, 0)
@export var period: float = 3200.0

var _home: Vector2
var _moved: float = 0.0


func _ready() -> void:
	_home = position


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_moved = fposmod(_moved + speed.length() * delta, period)
	position = _home + speed.normalized() * _moved

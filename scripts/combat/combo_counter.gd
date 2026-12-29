class_name ComboCounter
extends Node
## Counts consecutive hits until the player pauses or gets hurt.

signal changed(count: int)

@export var window: float = 2.0

var count: int = 0
var best: int = 0

var _time_left: float = 0.0


func _physics_process(delta: float) -> void:
	if count > 0:
		_time_left -= delta
		if _time_left <= 0.0:
			reset()


func add() -> void:
	count += 1
	best = maxi(best, count)
	_time_left = window
	changed.emit(count)


func reset() -> void:
	if count > 0:
		count = 0
		changed.emit(count)

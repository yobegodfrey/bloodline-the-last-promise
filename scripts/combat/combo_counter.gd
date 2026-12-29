class_name ComboCounter
extends Node
## Counts consecutive hits until the player pauses or gets hurt. A long string heats up in tiers, and each
## tier opens more moves.

signal changed(count: int)
signal tier_reached(tier: int)

## Hits needed for each tier. 1 lengthens the light chain, 2 strengthens every ender, 3 does both again.
const TIERS: Array[int] = [8, 18, 32]
const NAMES: Array[String] = ["", "BRUTAL", "SAVAGE", "UNSTOPPABLE"]
const ENDER_BONUS: Array[float] = [1.0, 1.0, 1.25, 1.5]

@export var window: float = 2.4

var count: int = 0
var best: int = 0

var _time_left: float = 0.0


func _physics_process(delta: float) -> void:
	if count > 0:
		_time_left -= delta
		if _time_left <= 0.0:
			reset()


func add() -> void:
	var before: int = get_tier()
	count += 1
	best = maxi(best, count)
	_time_left = window
	changed.emit(count)
	if get_tier() > before:
		tier_reached.emit(get_tier())


## Keeps the string alive, for example during a finisher.
func hold(seconds: float) -> void:
	if count > 0:
		_time_left = maxf(_time_left, seconds)


func get_tier() -> int:
	var tier: int = 0
	for needed: int in TIERS:
		if count >= needed:
			tier += 1
	return tier


func reset() -> void:
	if count > 0:
		count = 0
		changed.emit(count)

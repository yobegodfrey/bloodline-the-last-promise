class_name PlayerParryState
extends PlayerState
## A short guard. Success opens a counterattack window and ends the recovery at once.

const WINDOW: float = 0.2
const DURATION: float = 0.42

var _elapsed: float = 0.0


func enter() -> void:
	_elapsed = 0.0
	player.combat.is_parrying = true
	player.visual.play(&"parry", DURATION, true)


func exit() -> void:
	player.combat.is_parrying = false


func physics_update(delta: float) -> StringName:
	_elapsed += delta
	player.move_on_plane(Vector2.ZERO, 0.0, delta)
	player.combat.is_parrying = _elapsed <= WINDOW
	if player.combat.has_counter():
		var next: StringName = check_ground_moves()
		return next if next != &"" else &"Ground"
	return &"Ground" if _elapsed >= DURATION else &""

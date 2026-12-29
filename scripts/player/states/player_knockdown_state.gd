class_name PlayerKnockdownState
extends PlayerState
## Thrown back, lying down, then getting up. Mabullet cannot be hit again until he stands.

const LAUNCH: float = 520.0
const DOWN_TIME: float = 0.45
const RISE_TIME: float = 0.35
const SAFE_AFTER: float = 0.6

var _grounded_time: float = 0.0


func enter() -> void:
	_grounded_time = 0.0
	player.velocity = player.combat.last_hit.knockback
	player.launch(LAUNCH)
	player.visual.play(&"knockdown", 0.4, true)


func exit() -> void:
	player.combat.make_safe(SAFE_AFTER)


func physics_update(delta: float) -> StringName:
	if player.is_airborne():
		return &""
	_grounded_time += delta
	player.move_on_plane(Vector2.ZERO, 0.0, delta, 0.5)
	if _grounded_time >= DOWN_TIME:
		player.visual.play(&"recover", RISE_TIME)
	return &"Ground" if _grounded_time >= DOWN_TIME + RISE_TIME else &""

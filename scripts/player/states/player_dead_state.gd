class_name PlayerDeadState
extends PlayerState
## Stays here until Player.respawn() is called.


func enter() -> void:
	player.velocity = player.combat.last_hit.knockback
	player.visual.play(&"dead", 0.5, true)


func physics_update(delta: float) -> StringName:
	player.move_on_plane(Vector2.ZERO, 0.0, delta, 0.3)
	return &""

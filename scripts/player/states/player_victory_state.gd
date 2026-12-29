class_name PlayerVictoryState
extends PlayerState
## Entered by the level when an encounter is won.


func enter() -> void:
	player.visual.play(&"victory", 1.0, true)


func physics_update(delta: float) -> StringName:
	player.move_on_plane(Vector2.ZERO, 0.0, delta)
	return &""

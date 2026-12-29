class_name PlayerLandState
extends PlayerState
## A short recovery that a buffered jump or dodge can cancel.

var _elapsed: float = 0.0


func enter() -> void:
	_elapsed = 0.0
	player.visual.play(&"land")


func physics_update(delta: float) -> StringName:
	_elapsed += delta
	player.move_on_plane(player.input.get_move(), player.movement.walk_speed, delta)
	var next: StringName = check_ground_moves()
	if next != &"":
		return next
	return &"Ground" if _elapsed >= player.movement.land_time else &""

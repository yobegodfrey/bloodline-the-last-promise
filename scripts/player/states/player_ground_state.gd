class_name PlayerGroundState
extends PlayerState
## Idle, walk and run.

const IDLE_SPEED: float = 20.0


func physics_update(delta: float) -> StringName:
	var next: StringName = check_ground_moves()
	if next != &"":
		return next
	if player.input.consume(&"interact"):
		player.interact()
	var direction: Vector2 = player.input.get_move()
	var running: bool = player.input.is_running() and not direction.is_zero_approx()
	var speed: float = player.movement.run_speed if running else player.movement.walk_speed
	player.move_on_plane(direction, speed, delta)
	player.face_towards(direction.x)
	if player.velocity.length() < IDLE_SPEED:
		player.visual.play(&"idle")
	else:
		player.visual.play(&"run" if running else &"walk")
	return &""

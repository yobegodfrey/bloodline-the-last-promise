class_name PlayerGroundState
extends PlayerState
## Idle, walk and run.

const IDLE_SPEED: float = 20.0


func physics_update(delta: float) -> StringName:
	# Walked off an edge.
	if player.is_airborne():
		return &"Jump"
	if player.input.get_move().y > 0.6 and player.input.has(&"jump") and player.drop_down():
		player.input.consume(&"jump")
		return &"Jump"
	if PlayerClimbState.can_climb(player):
		return &"Climb"
	var next: StringName = check_ground_moves()
	if next != &"":
		return next
	if player.input.consume(&"interact"):
		player.interact()
	var direction: Vector2 = player.input.get_move()
	var running: bool = player.input.is_running() and absf(direction.x) > 0.1
	var speed: float = player.movement.run_speed if running else player.movement.walk_speed
	player.move_on_plane(direction, speed, delta)
	player.face_towards(direction.x)
	if player.velocity.length() < IDLE_SPEED:
		player.visual.play(&"idle")
	else:
		player.visual.play(&"run" if running else &"walk")
	return &""

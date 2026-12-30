class_name PlayerGroundState
extends PlayerState
## Standing and running. There is nothing in between.

## Below this, with nothing held, his feet have already stopped.
const IDLE_SPEED: float = 190.0


func physics_update(delta: float) -> StringName:
	# Ran off an edge.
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
	var direction: Vector2 = player.input.get_run()
	player.move_on_plane(direction, player.movement.run_speed, delta)
	player.face_towards(direction.x)
	# Against a wall he stands, whatever is held.
	var is_running: bool = absf(player.velocity.x) > IDLE_SPEED or not direction.is_zero_approx() and player.wall == null
	player.visual.play(&"run" if is_running else &"idle")
	return &""

class_name PlayerJumpState
extends PlayerState


func enter() -> void:
	player.vertical_speed = player.movement.jump_velocity
	player.visual.play(&"jump")


func exit() -> void:
	player.height = 0.0
	player.vertical_speed = 0.0


func physics_update(delta: float) -> StringName:
	var direction: Vector2 = player.input.get_move()
	# Keep a running jump's speed when the player keeps steering the same way.
	var speed: float = maxf(player.movement.walk_speed, absf(player.velocity.x))
	player.move_on_plane(direction, speed, delta, player.movement.air_control)
	player.vertical_speed -= player.movement.gravity * delta
	player.height += player.vertical_speed * delta
	if player.height <= 0.0:
		return &"Land"
	if player.vertical_speed < 0.0:
		player.visual.play(&"fall")
	return &""

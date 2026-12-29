class_name PlayerJumpState
extends PlayerState
## Jumping and falling. Entered in mid-air after an air attack, it simply continues the fall.


func enter() -> void:
	if not player.is_airborne():
		player.launch(player.movement.jump_velocity)
		player.visual.play(&"jump")


func physics_update(delta: float) -> StringName:
	if not player.is_airborne():
		return &"Land"
	var direction: Vector2 = player.input.get_move()
	# Keep a running jump's speed when the player keeps steering the same way.
	var speed: float = maxf(player.movement.walk_speed, absf(player.velocity.x))
	player.move_on_plane(direction, speed, delta, player.movement.air_control)
	if player.vertical_speed < 0.0:
		player.visual.play(&"fall")
	if not player.combat.air_attack_used:
		for button: Array in [[&"attack_light", &"air_light"], [&"attack_heavy", &"air_heavy"]]:
			if player.input.consume(button[0]):
				player.combat.attack_request = button[1]
				return &"Attack"
	return &""

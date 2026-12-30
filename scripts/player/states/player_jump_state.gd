class_name PlayerJumpState
extends PlayerState
## Jumping and falling. Entered in mid-air after an air attack, it simply continues the fall.


func enter() -> void:
	if player.is_airborne():
		return
	player.launch(player.movement.jump_velocity)
	player.visual.play(&"jump")
	# Jumping right after a launcher carries him toward whoever is up there.
	var launched: Enemy = player.combat.get_launched()
	if launched != null:
		var gap: float = launched.global_position.x - player.global_position.x
		player.face_towards(signf(gap))
		player.velocity.x = clampf(gap * 2.2, -640.0, 640.0)


func physics_update(delta: float) -> StringName:
	if not player.is_airborne():
		return &"Land"
	var direction: Vector2 = player.input.get_move()
	# Keep a running jump's speed when the player keeps steering the same way.
	var speed: float = maxf(player.movement.walk_speed, absf(player.velocity.x))
	player.move_on_plane(direction, speed, delta, player.movement.air_control)
	if player.vertical_speed < 0.0:
		player.visual.play(&"fall")
	if PlayerClimbState.can_climb(player):
		return &"Climb"
	if not player.combat.is_armed:
		return &""
	if player.combat.air_steps < player.combat.loadout.melee.air_combo.size() and player.input.consume(&"attack_light"):
		player.combat.attack_request = &"air_light"
		return &"Attack"
	if player.input.consume(&"attack_heavy"):
		player.combat.attack_request = &"air_heavy"
		return &"Attack"
	if player.input.has(&"shoot") and player.combat.can_shoot_in_air():
		return &"Shoot"
	return &""

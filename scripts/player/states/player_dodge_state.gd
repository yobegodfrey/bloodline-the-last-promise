class_name PlayerDodgeState
extends PlayerState
## A roll in the held direction, or forwards when nothing is held.

var _elapsed: float = 0.0
var _direction: Vector2


func enter() -> void:
	_elapsed = 0.0
	_direction = player.input.get_move().normalized()
	if _direction.is_zero_approx():
		_direction = Vector2(player.facing, 0.0)
	player.face_towards(_direction.x)
	player.visual.play(&"dodge", player.movement.dodge_time)


func exit() -> void:
	player.is_invulnerable = false
	player.start_dodge_cooldown()


func physics_update(delta: float) -> StringName:
	_elapsed += delta
	var data: PlayerMovementData = player.movement
	var progress: float = clampf(_elapsed / data.dodge_time, 0.0, 1.0)
	var speed: float = lerpf(data.dodge_speed, data.walk_speed, progress * progress)
	player.velocity = player.plane_velocity(_direction, speed)
	player.is_invulnerable = _elapsed >= data.dodge_safe_window.x and _elapsed <= data.dodge_safe_window.y
	# The second half of a roll can flow straight into an attack.
	if progress >= 0.5 and player.input.consume(&"attack_light"):
		player.combat.attack_request = &"dodge"
		return &"Attack"
	return &"Ground" if _elapsed >= data.dodge_time else &""

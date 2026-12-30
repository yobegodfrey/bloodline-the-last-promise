class_name PlayerHurtState
extends PlayerState

const DURATION: float = 0.28
## Brief protection afterwards, so a group cannot lock the player in place.
const SAFE_AFTER: float = 0.35

var _elapsed: float = 0.0


func enter() -> void:
	_elapsed = 0.0
	player.velocity = player.combat.last_hit.knockback
	player.visual.play(&"hurt", DURATION, true)


func exit() -> void:
	player.combat.make_safe(player.combat.get_mercy(SAFE_AFTER))


func physics_update(delta: float) -> StringName:
	_elapsed += delta
	player.move_on_plane(Vector2.ZERO, 0.0, delta, 0.25)
	return &"Ground" if _elapsed >= DURATION else &""

class_name PlayerMountState
extends PlayerState
## Behind a mounted gun. Left and right turn it, holding shoot or an attack fires, and any other move steps away from it.
## A heavy blow throws him off.

const FIRES: Array[StringName] = [&"shoot", &"attack_light", &"attack_heavy"]
const DISTANCE: float = 62.0

var _wait: float = 0.0


func enter() -> void:
	_wait = 0.2
	var gun: MountedGun = player.combat.mounted
	player.velocity = Vector2.ZERO
	player.input.clear()
	if gun != null:
		gun.facing = player.facing
		gun.set_manned(true)
	player.visual.play(&"mount")


func exit() -> void:
	if is_instance_valid(player.combat.mounted):
		player.combat.mounted.set_manned(false)
	player.combat.mounted = null


func physics_update(delta: float) -> StringName:
	var gun: MountedGun = player.combat.mounted
	if not is_instance_valid(gun) or gun.rounds <= 0:
		return &"Ground"
	_wait -= delta
	var turn: float = player.input.get_run().x
	if turn != 0.0:
		player.face_towards(turn)
		gun.facing = player.facing
	player.position.x = gun.position.x - DISTANCE * player.facing
	player.velocity = Vector2.ZERO
	if player.input.consume(&"interact"):
		return &"Ground"
	var next: StringName = check_evasion()
	if next != &"":
		return next
	if _wait <= 0.0 and FIRES.any(func(action: StringName) -> bool: return Input.is_action_pressed(action)):
		_wait = MountedGun.INTERVAL
		gun.fire()
		player.visual.shake_arms()
	return &""

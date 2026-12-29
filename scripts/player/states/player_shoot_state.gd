class_name PlayerShootState
extends PlayerState
## Aiming and firing. Mabullet can still walk slowly.

const MOVE_SCALE: float = 0.45
## Seconds the gun stays raised after the last shot.
const LINGER: float = 0.3

var _idle: float = 0.0


func enter() -> void:
	_idle = 0.0
	player.visual.play(&"aim")


func physics_update(delta: float) -> StringName:
	var combat: PlayerCombat = player.combat
	var weapon: RangedWeaponData = combat.loadout.ranged
	var next: StringName = _check_exits()
	if next != &"":
		return next
	var direction: Vector2 = combat.targeting.get_shot_direction(weapon.get_range())
	player.move_on_plane(player.input.get_move(), player.movement.walk_speed * MOVE_SCALE, delta)
	var held: bool = Input.is_action_pressed(&"shoot")
	if combat.gun.is_ready() and (player.input.has(&"shoot") or (weapon.automatic and held)):
		player.input.consume(&"shoot")
		if combat.loadout.get_magazine() == 0:
			if combat.loadout.can_reload():
				return &"Reload"
			combat.gun_empty.emit()
		elif combat.gun.fire(direction):
			player.visual.play(&"shoot", weapon.get_interval(), true)
			player.velocity.x -= weapon.knockback * 0.4 * player.facing
		_idle = 0.0
	if Input.is_action_pressed(&"aim") or (held and weapon.automatic):
		_idle = 0.0
	else:
		_idle += delta
		# Without aim held, steering turns him as usual.
		player.face_towards(player.input.get_move().x)
	return &"Ground" if _idle >= LINGER else &""


func _check_exits() -> StringName:
	var next: StringName = check_evasion()
	if next != &"":
		return next
	next = player.combat.check_attacks()
	return next if next != &"Shoot" else &""

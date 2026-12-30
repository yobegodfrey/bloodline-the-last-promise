class_name PlayerShootState
extends PlayerState
## Aiming and firing. Mabullet can still walk slowly. In the air he hangs for a few shots, and out of a string of
## blows he keeps the blade in his other hand.

const MOVE_SCALE: float = 0.45
## Seconds the gun stays raised after the last shot.
const LINGER: float = 0.3
const AIR_GRAVITY: float = 0.3

var _idle: float = 0.0
var _is_combo_shot: bool = false


func enter() -> void:
	_idle = 0.0
	_is_combo_shot = player.combat.is_combo_shot
	player.combat.is_combo_shot = false
	player.visual.keeps_blade = _is_combo_shot
	player.visual.play(&"aim")


func exit() -> void:
	player.visual.keeps_blade = false
	player.combat.gun.bonus = 1.0


func physics_update(delta: float) -> StringName:
	var combat: PlayerCombat = player.combat
	var weapon: RangedWeaponData = combat.loadout.ranged
	var airborne: bool = player.is_airborne()
	var next: StringName = _check_air_exits() if airborne else _check_exits()
	if next != &"":
		return next
	var direction: Vector2 = combat.targeting.get_shot_direction(weapon.get_range())
	if airborne:
		player.gravity_scale = AIR_GRAVITY if player.vertical_speed < 200.0 else 1.0
		player.move_on_plane(player.input.get_move(), player.movement.walk_speed, delta, player.movement.air_control)
	else:
		player.move_on_plane(player.input.get_move(), player.movement.walk_speed * MOVE_SCALE, delta)
	player.visual.aim_angle = atan2(direction.y, absf(direction.x))
	var held: bool = Input.is_action_pressed(&"shoot")
	if combat.gun.is_ready() and (player.input.has(&"shoot") or (weapon.automatic and held)):
		player.input.consume(&"shoot")
		if combat.loadout.get_magazine() == 0:
			if combat.loadout.can_reload() and not airborne:
				return &"Reload"
			combat.gun_empty.emit()
		else:
			_fire(direction, airborne)
		_idle = 0.0
	if Input.is_action_pressed(&"aim") or (held and weapon.automatic):
		_idle = 0.0
	else:
		_idle += delta
		# Without aim held, steering turns him as usual.
		player.face_towards(player.input.get_move().x)
	if airborne and not combat.can_shoot_in_air():
		return &"Jump" if _idle > 0.08 else &""
	if _idle < LINGER:
		return &""
	return &"Jump" if airborne else &"Ground"


func _fire(direction: Vector2, airborne: bool) -> void:
	var combat: PlayerCombat = player.combat
	var weapon: RangedWeaponData = combat.loadout.ranged
	if airborne and not combat.can_shoot_in_air():
		return
	combat.gun.bonus = PlayerCombat.COMBO_SHOT_BONUS if _is_combo_shot else 1.0
	if not combat.gun.fire(direction):
		return
	if _is_combo_shot:
		combat.combo.tag("GUN")
	_is_combo_shot = false
	combat.air_shots += int(airborne)
	player.visual.play(&"shoot", weapon.get_interval(), true)
	player.velocity.x -= weapon.knockback * (0.2 if airborne else 0.4) * player.facing


func _check_exits() -> StringName:
	var next: StringName = check_evasion()
	if next != &"":
		return next
	next = player.combat.check_attacks()
	return next if next != &"Shoot" else &""


## Up here he can only strike, or fall.
func _check_air_exits() -> StringName:
	var combat: PlayerCombat = player.combat
	if combat.air_steps < combat.loadout.melee.air_combo.size() and player.input.consume(&"attack_light"):
		combat.attack_request = &"air_light"
		return &"Attack"
	if player.input.consume(&"attack_heavy"):
		combat.attack_request = &"air_heavy"
		return &"Attack"
	return &""

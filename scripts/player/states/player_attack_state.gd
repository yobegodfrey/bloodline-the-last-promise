class_name PlayerAttackState
extends PlayerState
## Plays one melee move after another. Each move goes through startup, active and recovery, and only
## recovery can be cancelled.

## Light hits needed before heavy becomes the combo finisher.
const FINISHER_AFTER: int = 2
const DEPTH_ASSIST: float = 90.0
## Lunges stop this far from the enemy, so he never slides past and swings at empty air.
const CONTACT_DISTANCE: float = 85.0

var attack: AttackData

var _elapsed: float = 0.0
var _scale: float = 1.0
var _opened: bool = false
var _finished_active: bool = false
var _queued: StringName = &""
var _light_step: int = 0
var _heavy_step: int = 0
## Set by the finisher, which always ends the chain.
var _chain_done: bool = false
var _drift: float = 0.0
var _target: Hurtbox


func enter() -> void:
	_light_step = 0
	_heavy_step = 0
	_chain_done = false
	_start(_choose(player.combat.attack_request))


func exit() -> void:
	player.combat.hitbox.close()


func physics_update(delta: float) -> StringName:
	_elapsed += delta
	_read_queue()
	var airborne: bool = player.is_airborne()
	if not _opened and _elapsed >= attack.startup * _scale:
		_open()
	if _opened and not _finished_active:
		# Runs at least once, however short the move is.
		player.combat.hitbox.tick(delta)
		if _elapsed >= (attack.startup + attack.active) * _scale:
			player.combat.hitbox.close()
			_finished_active = true
	_move(delta, airborne)
	if _is_air_move() and not airborne:
		return &"Land"
	if not _finished_active:
		return &""
	if not _is_air_move():
		var next_attack: AttackData = _choose(_queued)
		_queued = &""
		if next_attack != null:
			_start(next_attack)
			return &""
		var next: StringName = check_evasion()
		if next != &"":
			return next
		if player.input.has(&"ghost_fury") and player.combat.fury.can_activate():
			player.input.consume(&"ghost_fury")
			return &"Fury"
	if _elapsed >= attack.get_duration() * _scale:
		return &"Jump" if airborne else &"Ground"
	return &""


func _start(next: AttackData) -> void:
	var weapon: MeleeWeaponData = player.combat.loadout.melee
	attack = next
	_elapsed = 0.0
	_opened = false
	_finished_active = false
	_queued = &""
	_scale = weapon.get_time_scale()
	player.face_towards(player.input.get_move().x)
	_drift = 0.0
	# Slide toward a nearby enemy's depth, so touch players do not have to line up exactly.
	_target = player.combat.targeting.find_nearest(weapon.get_reach() + 120.0, PI * 0.45)
	if _target != null and not _is_air_move():
		var depth: float = _target.global_position.y - player.global_position.y
		if absf(depth) <= DEPTH_ASSIST:
			_drift = depth
	player.visual.play(attack.animation, attack.get_duration() * _scale, true)


func _open() -> void:
	_opened = true
	var combat: PlayerCombat = player.combat
	combat.loadout.melee.open(combat.hitbox, attack, combat.take_counter_bonus())
	if attack.plunge_speed > 0.0:
		player.vertical_speed = -attack.plunge_speed
	combat.swing_started.emit(attack)


## Presses during startup and active time are remembered until recovery begins.
func _read_queue() -> void:
	if player.input.consume(&"attack_light"):
		_queued = &"light"
	if player.input.consume(&"attack_heavy"):
		_queued = &"heavy"


func _move(delta: float, airborne: bool) -> void:
	if airborne:
		return
	if _finished_active:
		player.move_on_plane(Vector2.ZERO, 0.0, delta, 0.6)
		return
	var time: float = maxf((attack.startup + attack.active) * _scale, 0.01)
	player.velocity = Vector2(_get_lunge() * player.facing, _drift / time * 0.8)


func _get_lunge() -> float:
	if is_instance_valid(_target):
		var gap: float = (_target.global_position.x - player.global_position.x) * player.facing
		if gap < CONTACT_DISTANCE:
			return 0.0
	return attack.lunge


## Returns the move for a request, or null when that chain has ended.
func _choose(request: StringName) -> AttackData:
	var weapon: MeleeWeaponData = player.combat.loadout.melee
	if _chain_done:
		return null
	match request:
		&"light":
			if weapon.mastery_stage >= 2 and _heavy_step >= weapon.heavy_combo.size():
				_chain_done = true
				return weapon.mastery_combo
			_light_step += 1
			_heavy_step = 0
			return weapon.light_combo[_light_step - 1] if _light_step <= weapon.light_combo.size() else null
		&"heavy":
			if _light_step >= FINISHER_AFTER:
				_chain_done = true
				if weapon.mastery_stage >= 4 and _light_step >= weapon.light_combo.size():
					return weapon.mastery_finisher
				return weapon.combo_finisher
			_heavy_step += 1
			return weapon.heavy_combo[_heavy_step - 1] if _heavy_step <= weapon.heavy_combo.size() else null
		&"dodge":
			return weapon.dodge_attack
		&"air_light", &"air_heavy":
			player.combat.air_attack_used = true
			return weapon.air_light if request == &"air_light" else weapon.air_heavy
	return null


func _is_air_move() -> bool:
	var weapon: MeleeWeaponData = player.combat.loadout.melee
	return attack == weapon.air_light or attack == weapon.air_heavy

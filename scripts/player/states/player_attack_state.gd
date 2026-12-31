class_name PlayerAttackState
extends PlayerState
## Plays one melee move after another, on the ground and in the air. Each move goes through startup, active and
## recovery. Recovery can be cancelled into nearly anything, startup only by a dodge.

## Light hits needed before heavy becomes an ender.
const FINISHER_AFTER: int = 2
## Lunges stop this far from the enemy, so he never slides past and swings at empty air.
const CONTACT_DISTANCE: float = 85.0
const BACK_RANGE: float = 170.0
const DOWNED_RANGE: float = 165.0
## How far down or up the stick must be for a directional attack.
const DIRECTION: float = 0.5
const AIR_GRAVITY: float = 0.32
const FOLLOW_SPEED: float = 1060.0
## Share of the startup in which a dodge still gets him out.
const REGRET: float = 0.6
## He has to be this fast for an attack out of a run, and this far from whoever is in front of him.
const RUN_UP: float = 430.0
const RUN_GAP: float = 135.0
## After an ender he can go after the one he sent away, if he is within this distance. Once for every ender, and only in a
## combo that has reached the first tier.
const CHASE: Vector2 = Vector2(120.0, 720.0)
const CHASE_TIME: float = 0.16
## Seconds in which light still goes after him, also when he already stands again.
const CHASE_WINDOW: float = 0.6
const FASTEST_CHASE: float = 5200.0

var attack: AttackData

var _elapsed: float = 0.0
var _scale: float = 1.0
var _opened: bool = false
var _finished_active: bool = false
var _queued: StringName = &""
var _light_step: int = 0
var _heavy_step: int = 0
var _ground_hits: int = 0
## Set by an ender, which always ends the chain.
var _chain_done: bool = false
var _is_air: bool = false
var _has_landed: bool = false
## Something was there, even if it was blocked. Otherwise the swing counts as a miss.
var _has_connected: bool = false
var _is_transition: bool = false
## The blade he changes to before the next move, or -1.
var _next_blade: int = -1
var _target: Hurtbox
## The one an ender has hit, until when he can go after him, and whether he is on his way.
var _sent_away: Hurtbox
var _sent_until: float = 0.0
var _is_chasing: bool = false
var _had_run_up: bool = false


func enter() -> void:
	_light_step = 0
	_heavy_step = 0
	_ground_hits = 0
	_chain_done = false
	_next_blade = -1
	_is_chasing = false
	_had_run_up = _has_run_up()
	if not player.combat.hitbox.landed.is_connected(_on_landed):
		player.combat.hitbox.landed.connect(_on_landed)
	if player.combat.attack_request == &"light" and _can_chase():
		_chase()
		return
	_start(_choose(player.combat.attack_request))


func exit() -> void:
	_settle()
	player.combat.hitbox.close()


func physics_update(delta: float) -> StringName:
	_elapsed += delta
	_read_queue()
	var airborne: bool = player.is_airborne()
	if not _opened and _elapsed < attack.startup * _scale * REGRET and not airborne:
		var way_out: StringName = check_evasion()
		if way_out != &"":
			return way_out
	if not _opened and _elapsed >= attack.startup * _scale:
		_open()
	if _opened and not _finished_active:
		# Runs at least once, however short the move is.
		player.combat.hitbox.tick(delta)
		if _elapsed >= (attack.startup + attack.active) * _scale:
			player.combat.hitbox.close()
			_finished_active = true
	_move(delta, airborne)
	if _is_air and not airborne:
		return &"Land"
	if not _finished_active:
		return &""
	var next: StringName = _continue(airborne)
	if next != &"" or _elapsed < attack.get_duration() * _scale:
		return next
	return &"Jump" if airborne else &"Ground"


## Everything that may follow a move, in order of priority.
func _continue(airborne: bool) -> StringName:
	var combat: PlayerCombat = player.combat
	if airborne:
		if _next_blade >= 0:
			combat.switch_melee(_next_blade)
			_next_blade = -1
			# A fresh blade is good for one more blow up here.
			combat.air_steps = maxi(combat.air_steps - 1, 0)
			combat.combo.tag("SWITCH")
		if player.input.has(&"shoot") and combat.can_shoot_in_air():
			combat.is_combo_shot = _has_landed
			return &"Shoot"
		if _queued == &"" or not _is_air or combat.air_steps >= combat.loadout.melee.air_combo.size() and _queued == &"light":
			return &""
		var air_request: StringName = &"air_heavy" if _queued == &"heavy" else &"air_light"
		_queued = &""
		_start(_choose(air_request))
		return &""
	if _next_blade >= 0:
		combat.switch_melee(_next_blade)
		_next_blade = -1
	if player.input.consume(&"switch_ranged"):
		combat.switch_ranged()
	if _queued == &"heavy" and combat.find_finishable() != null:
		combat.execution_weapon = combat.choose_finisher()
		return &"Execute"
	# After a launcher, light alone is enough to go up after him.
	if _queued == &"light" and attack.launch > 0.0 and _has_landed and combat.get_launched() != null:
		_queued = &""
		_follow_up()
		return &""
	if _queued == &"light" and _chain_done and _is_still_close():
		# Pressed early: it is kept until the other one is on his way. He can still get out of here.
		return check_evasion()
	if _queued == &"light" and _can_chase():
		_queued = &""
		_chase()
		return &""
	var next_attack: AttackData = _choose(_queued)
	_queued = &""
	if next_attack != null:
		_start(next_attack)
		return &""
	var next: StringName = check_evasion()
	if next != &"":
		return next
	next = combat.check_quick_moves()
	if next == &"Shoot":
		combat.is_combo_shot = _has_landed
	return next


func _start(next: AttackData) -> void:
	_settle()
	var weapon: MeleeWeaponData = player.combat.loadout.melee
	attack = next
	_elapsed = 0.0
	_opened = false
	_finished_active = false
	_queued = &""
	_has_landed = false
	_has_connected = false
	_scale = weapon.get_time_scale()
	_is_air = attack in weapon.air_combo or attack == weapon.air_heavy
	_is_chasing = false
	if attack == weapon.back_attack:
		player.facing = -player.facing
	else:
		player.face_towards(player.input.get_move().x)
	_target = player.combat.targeting.find_nearest(weapon.get_reach() + (220.0 if _is_air else 120.0), PI * 0.45)
	player.visual.play(attack.animation, attack.get_duration() * _scale, true)


## Looks back at the swing that is over.
func _settle() -> void:
	if _opened and not _has_connected:
		player.combat.combo.miss()
		player.combat.left_open.emit()
	_opened = false


## True when he comes out of a run with room in front of him, and still wants to go that way.
func _has_run_up() -> bool:
	var way: float = player.input.get_move().x
	if player.is_airborne() or absf(player.velocity.x) < RUN_UP or way * player.velocity.x <= 0.0:
		return false
	var nearest: float = INF
	for enemy: Enemy in player.combat._get_enemies():
		var gap: float = (enemy.global_position.x - player.global_position.x) * signf(way)
		if gap > -20.0:
			nearest = minf(nearest, gap)
	return nearest > RUN_GAP


func _can_chase() -> bool:
	if not is_instance_valid(_sent_away) or _sent_away.health.is_dead() or player.combat.combo.get_tier() < 1 or player.combat.clock > _sent_until or player.is_airborne():
		return false
	var gap: float = absf(_sent_away.global_position.x - player.global_position.x)
	return gap > CHASE.x and gap < CHASE.y


func _is_still_close() -> bool:
	return is_instance_valid(_sent_away) and not _sent_away.health.is_dead() and player.combat.combo.get_tier() >= 1 and absf(_sent_away.global_position.x - player.global_position.x) <= CHASE.x


## A blur, and he is there before the other one has landed. The chain goes on from here.
func _chase() -> void:
	var target: Hurtbox = _sent_away
	_sent_away = null
	_chain_done = false
	_light_step = 1
	_heavy_step = 0
	var gap: float = target.global_position.x - player.global_position.x
	_start(player.combat.loadout.melee.run_attack)
	player.face_towards(signf(gap))
	_target = target
	_is_chasing = true
	_elapsed = -CHASE_TIME + attack.startup * _scale
	player.make_chase(CHASE_TIME)
	player.combat.combo.hold(1.2)
	player.combat.combo.tag("CHASE")


## Jumps after someone he has just launched and strikes at once.
func _follow_up() -> void:
	player.launch(FOLLOW_SPEED)
	player.combat.air_steps = 0
	_start(_choose(&"air_light"))


func _open() -> void:
	_opened = true
	var combat: PlayerCombat = player.combat
	var bonus: float = combat.take_counter_bonus()
	if _chain_done:
		bonus *= ComboCounter.ENDER_BONUS[combat.combo.get_tier()]
	if _is_transition:
		bonus *= PlayerCombat.TRANSITION_BONUS
	combat.loadout.melee.open(combat.hitbox, attack, bonus)
	if attack.plunge_speed > 0.0:
		player.vertical_speed = -attack.plunge_speed
	combat.swing_started.emit(attack)


func _on_landed(target: Hurtbox, _hit: HitData, result: Hurtbox.Result) -> void:
	if player.state_machine.current == self and result != Hurtbox.Result.IGNORED:
		_has_connected = true
	if player.state_machine.current != self or result != Hurtbox.Result.HIT or target.team != Hurtbox.Team.ENEMY:
		return
	_has_landed = true
	if _chain_done and attack.launch <= 0.0:
		_sent_away = target
		_sent_until = player.combat.clock + CHASE_WINDOW
	var enemy: Enemy = target.get_parent() as Enemy
	if attack.launch > 0.0 and enemy != null and enemy.state == Enemy.State.LAUNCHED:
		player.combat.combo.tag("LAUNCH")
	elif _is_air:
		player.combat.combo.tag("SLAM" if attack.slams else "AERIAL")
	if _is_air and attack.air_lift > 0.0:
		player.vertical_speed = maxf(player.vertical_speed, attack.air_lift)


## Presses during startup and active time are remembered until recovery begins.
func _read_queue() -> void:
	var blade: int = player.combat.read_blade_choice()
	if blade >= 0:
		_next_blade = blade
	if player.input.consume(&"attack_light"):
		_queued = &"light"
	if player.input.consume(&"attack_heavy"):
		_queued = &"heavy"


func _move(delta: float, airborne: bool) -> void:
	if _is_air and attack.plunge_speed <= 0.0:
		player.gravity_scale = AIR_GRAVITY
		_drift_to_target(delta)
		return
	if airborne:
		return
	if _finished_active:
		player.move_on_plane(Vector2.ZERO, 0.0, delta, 0.6)
		return
	player.velocity = Vector2(_get_lunge() * player.facing, 0.0)


## In the air he stays close to whoever he is hitting, but never flies.
func _drift_to_target(delta: float) -> void:
	if not is_instance_valid(_target) or _target.health.is_dead():
		player.velocity.x = move_toward(player.velocity.x, player.input.get_move().x * 260.0, 1800.0 * delta)
		return
	var gap: float = _target.global_position.x - player.global_position.x
	var wanted: float = gap - signf(gap) * CONTACT_DISTANCE
	player.velocity.x = clampf(wanted * 9.0, -640.0, 640.0)
	if _target.elevation > player.height + 40.0 and not _finished_active:
		player.vertical_speed = maxf(player.vertical_speed, minf((_target.elevation - player.height) * 5.0, 620.0))


func _get_lunge() -> float:
	if _is_chasing and not _opened and is_instance_valid(_target):
		# The other one is still flying, so he aims at where he is now, and arrives with the blow.
		var left: float = maxf(attack.startup * _scale - _elapsed, 1.0 / 60.0)
		var way: float = (_target.global_position.x - player.global_position.x) * player.facing - CONTACT_DISTANCE
		return clampf(way / left, 0.0, FASTEST_CHASE)
	if is_instance_valid(_target):
		var gap: float = (_target.global_position.x - player.global_position.x) * player.facing
		if gap < CONTACT_DISTANCE:
			return 0.0
	return attack.lunge


## Returns the move for a request, or null when that chain has ended.
func _choose(request: StringName) -> AttackData:
	var combat: PlayerCombat = player.combat
	var weapon: MeleeWeaponData = combat.loadout.melee
	_is_transition = false
	if request == &"air_light":
		combat.air_steps += 1
		return weapon.air_combo[mini(combat.air_steps, weapon.air_combo.size()) - 1]
	if request == &"air_heavy":
		combat.air_steps = weapon.air_combo.size()
		return weapon.air_heavy
	if request in [&"light", &"heavy"] and absf(player.input.get_move().y) <= DIRECTION and combat.take_transition():
		# The string goes on from here, whatever ended it before.
		_chain_done = false
		_light_step = 1
		_heavy_step = 0
		_is_transition = true
		combat.combo.tag("SWITCH")
		return weapon.switch_attack
	if _chain_done or request == &"":
		return null
	if request == &"dodge":
		return weapon.dodge_attack
	var stick: float = player.input.get_move().y
	if request == &"heavy" and stick < -DIRECTION:
		return weapon.launcher
	var is_low: bool = stick > DIRECTION
	if _ground_hits < 2 and (is_low or request == &"light") and combat.has_downed_enemy(DOWNED_RANGE):
		_ground_hits += 1
		return weapon.ground_attack
	if is_low:
		return weapon.low_attack
	if _had_run_up and _light_step == 0 and _heavy_step == 0:
		# The run is part of the chain: what follows is its second blow.
		_had_run_up = false
		_light_step = int(request == &"light")
		_heavy_step = int(request == &"heavy")
		return weapon.run_attack if request == &"light" else weapon.run_heavy
	if _light_step == 0 and _heavy_step == 0 and combat.is_only_behind(BACK_RANGE):
		return weapon.back_attack
	return _choose_light(weapon) if request == &"light" else _choose_heavy(weapon)


func _choose_light(weapon: MeleeWeaponData) -> AttackData:
	if weapon.mastery_stage >= 2 and _heavy_step >= weapon.heavy_combo.size():
		_chain_done = true
		return weapon.mastery_combo
	_light_step += 1
	_heavy_step = 0
	if _light_step <= weapon.light_combo.size():
		return weapon.light_combo[_light_step - 1]
	var extra: int = _light_step - weapon.light_combo.size()
	if player.combat.combo.get_tier() >= 1 and extra <= weapon.combo_extensions.size():
		return weapon.combo_extensions[extra - 1]
	return null


func _choose_heavy(weapon: MeleeWeaponData) -> AttackData:
	if _light_step >= FINISHER_AFTER:
		_chain_done = true
		if weapon.mastery_stage >= 4 and _light_step >= weapon.light_combo.size():
			return weapon.mastery_finisher
		if _light_step == FINISHER_AFTER or weapon.enders.is_empty():
			return weapon.combo_finisher
		return weapon.enders[mini(_light_step - FINISHER_AFTER, weapon.enders.size()) - 1]
	_heavy_step += 1
	return weapon.heavy_combo[_heavy_step - 1] if _heavy_step <= weapon.heavy_combo.size() else null

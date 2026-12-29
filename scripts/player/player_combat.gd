class_name PlayerCombat
extends Node
## Connects Mabullet's weapons, health, combo and Ghost Fury, and decides how he takes hits.

signal hit_landed(target: Hurtbox, hit: HitData, result: Hurtbox.Result)
signal swing_started(attack: AttackData)
## A blow was avoided by a perfect dodge or a parry.
signal evaded(result: Hurtbox.Result, hit: HitData)
signal reload_started
signal gun_empty
signal finisher_started(weapon: StringName, target: Enemy)
## `beat` comes from FinisherLibrary: time, sound and shake.
signal finisher_struck(weapon: StringName, target: Enemy, beat: Array, is_last: bool)

## States in which the weapon can be changed. The HUD dims the weapon names in all others.
const SWITCH_STATES: Array[StringName] = [&"Ground", &"Jump", &"Land", &"Dodge", &"Shoot"]
## Dropped while he carries no weapons.
const ARMED_ACTIONS: Array[StringName] = [
	&"attack_light", &"attack_heavy", &"shoot", &"ghost_fury", &"parry", &"reload", &"switch_melee", &"switch_ranged",
]
const COUNTER_WINDOW: float = 0.7
const COUNTER_BONUS: float = 1.5
## A finisher can start from this far away. He covers the distance himself.
const FINISHER_RANGE: float = 230.0
const FINISHER_BACK_RANGE: float = 120.0

@export var player: Player

## Set by a state to say which move the Attack state should start with.
var attack_request: StringName = &""
## Weapon the next finisher is made with. Empty means the blade in his hand.
var execution_weapon: StringName = &""
var is_parrying: bool = false
## False in peaceful scenes: he can walk, jump, dodge and use things, but not fight.
var is_armed: bool = true:
	set(value):
		is_armed = value
		player.visual.shows_weapon = value
## Air attacks made since he left the ground.
var air_steps: int = 0
## The most recent blow taken. Hurt states read it.
var last_hit: HitData

var _safe_time: float = 0.0
var _counter_time: float = 0.0
var _dodge_rewarded: bool = false
var _base_health: float

@onready var health: Health = $Health
@onready var loadout: WeaponLoadout = $Loadout
@onready var gun: Gun = $Gun
@onready var hitbox: Hitbox = $Hitbox
@onready var fury: GhostFury = $GhostFury
@onready var combo: ComboCounter = $Combo
@onready var targeting: Targeting = $Targeting
@onready var hurtbox: Hurtbox = $"../Hurtbox"


func _ready() -> void:
	hurtbox.interceptor = _intercept
	_base_health = health.maximum
	_apply_difficulty()
	hitbox.landed.connect(_on_landed)
	gun.landed.connect(_on_landed)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	loadout.melee_changed.connect(func(weapon: MeleeWeaponData) -> void: player.visual.melee = weapon)
	loadout.ranged_changed.connect(func(weapon: RangedWeaponData) -> void: player.visual.ranged = weapon)
	$"../Visual".melee = loadout.melee
	$"../Visual".ranged = loadout.ranged


## Called by the player before its state runs, so every state sees fresh values.
func update(delta: float) -> void:
	_safe_time = maxf(_safe_time - delta, 0.0)
	_counter_time = maxf(_counter_time - delta, 0.0)
	if not is_armed:
		for action: StringName in ARMED_ACTIONS:
			player.input.consume(action)
	hurtbox.elevation = player.height
	hitbox.elevation = player.height
	hitbox.facing = player.facing
	if not player.is_airborne():
		air_steps = 0
	if not player.is_invulnerable:
		_dodge_rewarded = false
	if can_switch():
		if player.input.consume(&"switch_melee"):
			loadout.cycle_melee()
		if player.input.consume(&"switch_ranged"):
			loadout.cycle_ranged()
	if not health.is_dead() and player.input.consume(&"lock_on"):
		targeting.toggle_lock()


func can_switch() -> bool:
	return player.state_machine.current.name in SWITCH_STATES


## Reads the attack buttons and returns the state to enter, if any.
func check_attacks() -> StringName:
	if not is_armed:
		return &""
	var input: PlayerInput = player.input
	if input.consume(&"ghost_fury"):
		if fury.can_activate():
			return &"Fury"
		fury.denied.emit()
	if input.consume(&"parry"):
		return &"Parry"
	if input.get_move().y > -0.5 and find_finishable() != null and _wants_finisher():
		return &"Execute"
	if input.consume(&"attack_light"):
		attack_request = &"light"
		return &"Attack"
	elif input.consume(&"attack_heavy"):
		attack_request = &"heavy"
		return &"Attack"
	elif input.consume(&"reload") and loadout.can_reload():
		return &"Reload"
	elif input.has(&"shoot") or Input.is_action_pressed(&"aim"):
		return &"Shoot"
	return &""


## What may interrupt the recovery of a swing.
func check_quick_moves() -> StringName:
	if player.input.consume(&"ghost_fury"):
		if fury.can_activate():
			return &"Fury"
		fury.denied.emit()
	if player.input.consume(&"parry"):
		return &"Parry"
	if player.input.has(&"shoot"):
		if find_finishable() != null and _wants_finisher():
			return &"Execute"
		return &"Shoot"
	return &""


## The nearest enemy weak enough for a finisher, or null.
func find_finishable() -> Enemy:
	var best: Enemy = null
	var nearest: float = INF
	for enemy: Enemy in _get_enemies():
		var gap: float = (enemy.global_position.x - player.global_position.x) * player.facing
		if not enemy.is_finishable() or absf(enemy.height - player.height) > 40.0 or gap > FINISHER_RANGE or gap < -FINISHER_BACK_RANGE:
			continue
		if absf(gap) < nearest:
			nearest = absf(gap)
			best = enemy
	return best


## Someone he has thrown into the air and can still reach.
func get_launched() -> Enemy:
	for enemy: Enemy in _get_enemies():
		if enemy.state == Enemy.State.LAUNCHED and absf(enemy.global_position.x - player.global_position.x) < 330.0:
			return enemy
	return null


func has_downed_enemy(reach: float) -> bool:
	return _get_enemies().any(func(enemy: Enemy) -> bool:
		var gap: float = (enemy.global_position.x - player.global_position.x) * player.facing
		return enemy.is_down() and gap > -40.0 and gap < reach)


## True when somebody stands close behind him and nobody in front.
func is_only_behind(reach: float) -> bool:
	var behind: bool = false
	for enemy: Enemy in _get_enemies():
		var gap: float = (enemy.global_position.x - player.global_position.x) * player.facing
		if gap > 0.0 and gap < reach * 1.6:
			return false
		behind = behind or gap <= -20.0 and gap > -reach
	return behind and player.input.get_move().x * player.facing <= 0.1


func _get_enemies() -> Array[Enemy]:
	var result: Array[Enemy] = []
	for box: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		if box.get_parent() is Enemy and not box.health.is_dead():
			result.append(box.get_parent())
	return result


## Heavy finishes with the blade, shoot with the gun, as long as it is loaded.
func _wants_finisher() -> bool:
	if player.input.consume(&"attack_heavy"):
		execution_weapon = loadout.melee.id
		return true
	if player.input.has(&"shoot") and loadout.get_magazine() > 0:
		player.input.consume(&"shoot")
		execution_weapon = loadout.ranged.id
		return true
	return false


func make_safe(seconds: float) -> void:
	_safe_time = maxf(_safe_time, seconds)


func has_counter() -> bool:
	return _counter_time > 0.0


## Damage bonus for the next swing. Using it ends the counter window.
func take_counter_bonus() -> float:
	if not has_counter():
		return 1.0
	_counter_time = 0.0
	return COUNTER_BONUS


func reset() -> void:
	_safe_time = 1.0
	_counter_time = 0.0
	_apply_difficulty()
	combo.reset()


func _apply_difficulty() -> void:
	health.maximum = _base_health * GameSession.difficulty.player_health
	health.refill()


func _intercept(hit: HitData) -> Hurtbox.Result:
	var state: StringName = player.state_machine.current.name
	if _safe_time > 0.0 or state in [&"Fury", &"Knockdown", &"Dead", &"Victory", &"Execute"]:
		return Hurtbox.Result.IGNORED
	if player.is_invulnerable:
		if not _dodge_rewarded:
			_dodge_rewarded = true
			_reward_evasion(Hurtbox.Result.DODGED, hit, fury.data.perfect_dodge)
		return Hurtbox.Result.DODGED
	if is_parrying and hit.can_parry and _is_in_front(hit.source):
		_reward_evasion(Hurtbox.Result.PARRIED, hit, fury.data.parry)
		if hit.source.has_method(&"on_parried"):
			hit.source.on_parried()
		return Hurtbox.Result.PARRIED
	return Hurtbox.Result.HIT


func _reward_evasion(result: Hurtbox.Result, hit: HitData, gauge: float) -> void:
	_counter_time = COUNTER_WINDOW
	fury.add(gauge)
	evaded.emit(result, hit)


func _is_in_front(source: Node2D) -> bool:
	return (source.global_position.x - player.global_position.x) * player.facing >= 0.0


func _on_landed(target: Hurtbox, hit: HitData, result: Hurtbox.Result) -> void:
	if result == Hurtbox.Result.HIT:
		if target.team == Hurtbox.Team.ENEMY:
			combo.add()
		fury.add_for_hit(target, hit)
	hit_landed.emit(target, hit, result)


func _on_damaged(hit: HitData, _amount: float) -> void:
	last_hit = hit
	combo.reset()
	var falls: bool = hit.knocks_down or player.is_airborne()
	player.state_machine.change_to(&"Knockdown" if falls else &"Hurt")


func _on_died(hit: HitData) -> void:
	last_hit = hit
	combo.reset()
	player.state_machine.change_to(&"Dead")

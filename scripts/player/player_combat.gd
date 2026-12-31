class_name PlayerCombat
extends Node
## Connects Mabullet's weapons, health, combo and Ghost Fury, and decides how he takes hits.

signal hit_landed(target: Hurtbox, hit: HitData, result: Hurtbox.Result)
signal swing_started(attack: AttackData)
## A blow was avoided by a perfect dodge or a parry.
signal evaded(result: Hurtbox.Result, hit: HitData)
## A bullet rolled under. `is_perfect` when he moved at the last moment.
signal bullet_dodged(at: Vector2, is_perfect: bool)
signal reload_started
signal gun_empty
## He is busy or off balance for a moment: loading, lifting something, or after a swing at nothing.
signal left_open
signal finisher_started(weapon: StringName, target: Enemy)
## `beat` comes from FinisherLibrary: time, sound and shake.
signal finisher_struck(weapon: StringName, target: Enemy, beat: Array, is_last: bool)

## States in which the weapon can be changed. The HUD dims the weapon names in all others.
const SWITCH_STATES: Array[StringName] = [&"Ground", &"Jump", &"Land", &"Dodge", &"Shoot"]
## Dropped while he carries no weapons.
const ARMED_ACTIONS: Array[StringName] = [
	&"attack_light", &"attack_heavy", &"shoot", &"ghost_fury", &"parry", &"reload", &"switch_melee", &"switch_melee_back", &"switch_ranged",
	&"blade_1", &"blade_2", &"blade_3", &"blade_4",
]
const BLADES: Array[StringName] = [&"blade_1", &"blade_2", &"blade_3", &"blade_4"]
const COUNTER_WINDOW: float = 0.7
const COUNTER_BONUS: float = 1.5
## A bullet dodged this soon after the start of a roll was dodged perfectly. That opens a longer counter.
const PERFECT_TIME: float = 0.17
const PERFECT_COUNTER: float = 1.2
## A finisher can start from this far away. He covers the distance himself.
const FINISHER_RANGE: float = 230.0
const FINISHER_BACK_RANGE: float = 120.0
## A wall this high and this close behind him is used instead of the blade.
const WALL_HEIGHT: float = 80.0
const WALL_RANGE: float = 190.0
## After a change of weapon or a shot, the next blow within this time is a transition attack.
const TRANSITION_WINDOW: float = 0.9
const TRANSITION_BONUS: float = 1.25
## The first shot straight out of a string of blows hits harder.
const COMBO_SHOT_BONUS: float = 1.3
## Blows further apart than this do not belong together. After the third in a row he is left alone for a while.
const BLOW_MEMORY: float = 1.9
const MOST_BLOWS: int = 3
const REPRIEVE: float = 1.1
## Shots he can fire before he has to land.
const AIR_SHOTS: Dictionary = {&"pistol": 3, &"rifle": 6, &"shotgun": 1}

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
## Shots fired since he left the ground.
var air_shots: int = 0
## True while the gun is drawn beside a blade that has just struck.
var is_combo_shot: bool = false
## What he holds over his head, or null.
var carried: Throwable
## The gun he stands behind, or null.
var mounted: MountedGun
## What he has done lately. Enemies read it.
var memory: MoveMemory = MoveMemory.new()
## The most recent blow taken. Hurt states read it.
var last_hit: HitData

## Seconds of fighting time.
var clock: float = 0.0

var _safe_time: float = 0.0
var _counter_time: float = 0.0
var _dodge_rewarded: bool = false
var _transition_time: float = 0.0
var _perfect_left: float = 0.0
## Blows taken one after the other, and the time in which the next one still counts.
var _blows_taken: int = 0
var _blow_time: float = 0.0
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
	add_to_group(&"player_combat")
	hurtbox.interceptor = _intercept
	_base_health = health.maximum
	_apply_difficulty()
	hitbox.landed.connect(_on_landed)
	gun.landed.connect(_on_landed)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	loadout.melee_changed.connect(func(weapon: MeleeWeaponData) -> void: player.visual.melee = weapon)
	swing_started.connect(func(attack: AttackData) -> void: memory.note_action(&"air" if player.is_airborne() else (&"light" if attack.kind == HitData.Kind.LIGHT else &"heavy")))
	gun.fired.connect(func(_w: RangedWeaponData, _m: Vector2, _e: PackedVector2Array) -> void: memory.note_action(&"shoot"))
	loadout.ranged_changed.connect(func(weapon: RangedWeaponData) -> void: player.visual.ranged = weapon)
	$"../Visual".melee = loadout.melee
	$"../Visual".ranged = loadout.ranged


## Called by the player before its state runs, so every state sees fresh values.
func update(delta: float) -> void:
	clock += delta
	_safe_time = maxf(_safe_time - delta, 0.0)
	_counter_time = maxf(_counter_time - delta, 0.0)
	_transition_time = maxf(_transition_time - delta, 0.0)
	_blow_time = maxf(_blow_time - delta, 0.0)
	if not is_armed:
		for action: StringName in ARMED_ACTIONS:
			player.input.consume(action)
	hurtbox.elevation = player.height
	hitbox.elevation = player.height
	hitbox.facing = player.facing
	if not player.is_airborne():
		air_steps = 0
		air_shots = 0
	if not player.is_invulnerable:
		_dodge_rewarded = false
	if can_switch():
		var blade: int = read_blade_choice()
		if blade >= 0:
			switch_melee(blade)
		if player.input.consume(&"switch_ranged"):
			switch_ranged()
	if not health.is_dead() and player.input.consume(&"lock_on"):
		targeting.toggle_lock()


## Place of the blade the player has just asked for, or -1. Asking for the one in his hand, or for one he does not carry, is
## not a change.
func read_blade_choice() -> int:
	var wanted: int = -1
	if player.input.consume(&"switch_melee"):
		wanted = loadout.get_melee_index(1)
	if player.input.consume(&"switch_melee_back"):
		wanted = loadout.get_melee_index(-1)
	for i: int in BLADES.size():
		if player.input.consume(BLADES[i]) and i < loadout.melee_weapons.size():
			wanted = i
	return wanted if wanted != loadout.get_melee_index() else -1


## Changes the blade. In the middle of a combo the next blow uses the change.
func switch_melee(index: int) -> void:
	loadout.choose_melee(index)
	open_transition()


func switch_ranged() -> void:
	loadout.cycle_ranged()


func open_transition() -> void:
	if combo.count > 0:
		_transition_time = TRANSITION_WINDOW


## True once, when a transition attack may start now.
func take_transition() -> bool:
	var is_open: bool = _transition_time > 0.0 and combo.count > 0
	_transition_time = 0.0
	return is_open


func can_shoot_in_air() -> bool:
	return air_shots < AIR_SHOTS.get(loadout.ranged.id, 3) and loadout.get_magazine() > 0


## Someone was hurt by a thing that Mabullet set in motion. It counts like a blow of his own.
func credit_environment(target: Hurtbox, hit: HitData, label: String) -> void:
	if target.team != Hurtbox.Team.ENEMY:
		return
	combo.add()
	combo.tag(label)
	fury.add_for_hit(target, hit)
	# Blasts and falling things have a show of their own.
	if hit.kind != HitData.Kind.EXPLOSIVE:
		hit_landed.emit(target, hit, Hurtbox.Result.HIT)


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


## Something solid close behind a beaten enemy, on the side away from Mabullet, or null.
func get_finisher_wall(enemy: Enemy) -> Ledge:
	if enemy.is_down():
		return null
	var side: float = 1.0 if enemy.position.x >= player.position.x else -1.0
	for ledge: Ledge in get_tree().get_nodes_in_group(Ledge.GROUP):
		var gap: float = (ledge.position.x - enemy.position.x) * side - ledge.width * 0.5
		if ledge.is_solid and ledge.height - enemy.height >= WALL_HEIGHT and gap > 0.0 and gap < WALL_RANGE:
			return ledge
	return null


## The blade in his hand, or the wall if one stands ready.
func choose_finisher() -> StringName:
	var enemy: Enemy = find_finishable()
	return &"wall" if enemy != null and get_finisher_wall(enemy) != null else loadout.melee.id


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
		execution_weapon = choose_finisher()
		return true
	if player.input.has(&"shoot") and loadout.get_magazine() > 0:
		player.input.consume(&"shoot")
		execution_weapon = loadout.ranged.id
		return true
	return false


## Time without harm after a blow: short on higher difficulties, but nobody is ever beaten without a way out.
func get_mercy(seconds: float) -> float:
	if _blows_taken >= MOST_BLOWS:
		_blows_taken = 0
		return REPRIEVE
	return seconds * GameSession.difficulty.mercy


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
	_transition_time = 0.0
	_apply_difficulty()
	combo.reset()
	memory.clear()
	_blows_taken = 0


func _apply_difficulty() -> void:
	health.maximum = _base_health * GameSession.difficulty.player_health
	health.refill()


func _intercept(hit: HitData) -> Hurtbox.Result:
	var state: StringName = player.state_machine.current.name
	if _safe_time > 0.0 or state in [&"Fury", &"Knockdown", &"Dead", &"Victory", &"Execute"]:
		return Hurtbox.Result.IGNORED
	if player.is_invulnerable:
		if hit.kind == HitData.Kind.RANGED:
			_dodge_bullet(hit)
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


## Several shooters can miss him in one roll. Each bullet is seen to pass, but only the first one pays.
func _dodge_bullet(hit: HitData) -> void:
	var roll: PlayerDodgeState = player.state_machine.current as PlayerDodgeState
	var is_perfect: bool = roll != null and roll.get_age() <= PERFECT_TIME and not _dodge_rewarded
	bullet_dodged.emit(hit.source.global_position if hit.source != null else player.global_position, is_perfect)
	if is_perfect:
		_perfect_left = PERFECT_COUNTER


func _reward_evasion(result: Hurtbox.Result, hit: HitData, gauge: float) -> void:
	_counter_time = maxf(COUNTER_WINDOW, _perfect_left)
	_perfect_left = 0.0
	fury.add(gauge)
	evaded.emit(result, hit)


func _is_in_front(source: Node2D) -> bool:
	return (source.global_position.x - player.global_position.x) * player.facing >= 0.0


func _on_landed(target: Hurtbox, hit: HitData, result: Hurtbox.Result) -> void:
	if result == Hurtbox.Result.HIT:
		if target.team == Hurtbox.Team.ENEMY:
			combo.add()
			if hit.kind == HitData.Kind.RANGED:
				open_transition()
		fury.add_for_hit(target, hit)
	hit_landed.emit(target, hit, result)


func _on_damaged(hit: HitData, _amount: float) -> void:
	last_hit = hit
	_blows_taken = _blows_taken + 1 if _blow_time > 0.0 else 1
	_blow_time = BLOW_MEMORY
	combo.reset(ComboCounter.HURT)
	var falls: bool = hit.knocks_down or player.is_airborne()
	player.state_machine.change_to(&"Knockdown" if falls else &"Hurt")


func _on_died(hit: HitData) -> void:
	last_hit = hit
	combo.reset(ComboCounter.HURT)
	player.state_machine.change_to(&"Dead")

class_name Hitbox
extends Node
## Delivers an attack while it is open. The attacker's state opens it, ticks it and closes it.
##
## Overlap is tested along the ground and in height.

signal landed(target: Hurtbox, hit: HitData, result: Hurtbox.Result)

## How far behind Mabullet's centre his one-sided attacks still connect. Enemies get nothing for free: see AttackRegion.
const BACK_REACH: float = 30.0

@export var team: Hurtbox.Team = Hurtbox.Team.ENEMY
@export var attacker: Node2D

var is_open: bool = false
var attack: AttackData
var reach: float = 0.0
var facing: int = 1
var elevation: float = 0.0
var is_fury: bool = false
var can_parry: bool = true
## Id of the weapon, for blood, sound and the way someone falls.
var weapon: StringName = &""

var _damage: float = 0.0
var _stagger: float = 0.0
var _armour_damage: float = 0.0
var _swing_id: int = 0
var _time: float = 0.0
## Hurtbox -> [hits so far, time of the last one].
var _hits: Dictionary = {}


func _ready() -> void:
	add_to_group(&"hitboxes")


## The base values are real units; the attack's multipliers are applied here.
func open(
	new_attack: AttackData, damage: float, base_reach: float, stagger: float, armour_damage: float
) -> void:
	attack = new_attack
	reach = base_reach * attack.reach
	_damage = damage * attack.damage
	_stagger = stagger * attack.stagger
	_armour_damage = armour_damage
	_swing_id = HitData.next_swing_id()
	_time = 0.0
	_hits.clear()
	is_open = true


func close() -> void:
	is_open = false
	is_fury = false
	can_parry = true
	weapon = &""
	_hits.clear()


func tick(delta: float) -> void:
	for target: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		# A parry or a counter-explosion can close this swing halfway through the loop.
		if not is_open:
			return
		if target.is_hostile_to(team) and overlaps(target) and _may_hit(target):
			_strike(target)
	_time += delta


func overlaps(target: Hurtbox) -> bool:
	var offset: Vector2 = target.global_position - attacker.global_position
	var forward: float = offset.x * facing
	if team == Hurtbox.Team.ENEMY:
		var span: Vector2 = AttackRegion.get_span(attack, reach, target.half_width)
		return forward >= span.x and forward <= span.y and _overlaps_height(target, offset)
	var back: float = reach if attack.both_sides else BACK_REACH
	if forward > reach + target.half_width or forward < -back - target.half_width:
		return false
	return _overlaps_height(target, offset)


func _overlaps_height(target: Hurtbox, offset: Vector2) -> bool:
	if absf(offset.y) > attack.depth_reach + target.half_depth:
		return false
	return elevation + attack.high >= target.elevation \
			and elevation + attack.low <= target.elevation + target.body_height


func _may_hit(target: Hurtbox) -> bool:
	if not _hits.has(target):
		return true
	var record: Array = _hits[target]
	return record[0] < attack.max_hits_per_target and _time - record[1] >= attack.hit_interval


func _strike(target: Hurtbox) -> void:
	# Dodged and parried blows count too, so a long swing cannot catch the end of a dodge.
	_hits[target] = [_hits[target][0] + 1 if _hits.has(target) else 1, _time]
	var hit: HitData = HitData.new()
	hit.damage = _damage
	hit.stagger = _stagger
	hit.armour_damage = _armour_damage
	hit.kind = attack.kind
	hit.knocks_down = attack.knocks_down
	hit.can_parry = can_parry and not is_fury
	hit.is_fury = is_fury
	hit.launch = attack.launch
	hit.slams = attack.slams
	hit.hits_downed = attack.hits_downed
	hit.weapon = weapon
	hit.move = attack.animation
	hit.swing_id = _swing_id
	hit.order = _hits.size() - 1
	hit.source = attacker
	var side: float = signf(target.global_position.x - attacker.global_position.x)
	hit.knockback = Vector2(attack.knockback * (side if attack.both_sides and side != 0.0 else float(facing)), 0.0)
	landed.emit(target, hit, target.receive(hit))

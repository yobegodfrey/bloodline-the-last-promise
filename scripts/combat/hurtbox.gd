class_name Hurtbox
extends Node2D
## The volume that can be hit. Its position is the owner's place on the fighting plane.

enum Team { PLAYER, ENEMY, NEUTRAL }
enum Result { IGNORED, HIT, DODGED, PARRIED, BLOCKED }

const GROUP: StringName = &"hurtboxes"

@export var team: Team = Team.ENEMY
@export var health: Health
@export var half_width: float = 36.0
@export var half_depth: float = 14.0
@export var body_height: float = 210.0
@export var is_boss: bool = false
## Bosses lower this so Ghost Fury cannot trivialise them.
@export var fury_damage_scale: float = 1.0
## Multiplies every blow taken. Special rules of a fight change it.
var damage_scale: float = 1.0

## Height of the owner's feet above the ground.
var elevation: float = 0.0
## Optional func(hit: HitData) -> Result. Lets the owner dodge or parry before damage is applied.
var interceptor: Callable


func _ready() -> void:
	add_to_group(GROUP)


func receive(hit: HitData) -> Result:
	if health.is_dead():
		return Result.IGNORED
	if interceptor.is_valid():
		var result: Result = interceptor.call(hit)
		if result != Result.HIT:
			return result
	health.apply(hit, damage_scale * (fury_damage_scale if hit.is_fury else 1.0))
	return Result.HIT


func is_hostile_to(attacker_team: Team) -> bool:
	return team != attacker_team

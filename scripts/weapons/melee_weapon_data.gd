class_name MeleeWeaponData
extends Resource
## A melee weapon. The four scores are the 0-100 design values from the GDD; the get_ functions turn
## them into real units, so balancing never needs a code change.

@export var id: StringName
@export var display_name: String
@export var color: Color = Color.WHITE

## Set on the copies WeaponProgress makes; the resource files always describe stage 1.
var mastery_stage: int = 1
## Stage 2: light after both heavy moves. Stage 4: heavy after the whole light chain.
var mastery_combo: AttackData
var mastery_finisher: AttackData

@export_group("Design scores")
@export_range(0, 100) var damage: float = 50.0
@export_range(0, 100) var attack_speed: float = 50.0
@export_range(0, 100) var attack_range: float = 50.0
@export_range(0, 100) var stagger: float = 50.0

@export_group("Moves")
@export var light_combo: Array[AttackData] = []
@export var heavy_combo: Array[AttackData] = []
## Heavy pressed after at least two light hits.
@export var combo_finisher: AttackData
@export var air_light: AttackData
@export var air_heavy: AttackData
@export var dodge_attack: AttackData
@export var fury_attack: AttackData
## Added to the end of the light chain while the combo is hot.
@export var combo_extensions: Array[AttackData] = []
## Heavy after three light hits, and after four or more. After two it is the combo finisher.
@export var enders: Array[AttackData] = []
## Up and heavy: throws someone into the air.
@export var launcher: AttackData
## Down and light, or down and heavy.
@export var low_attack: AttackData
## For someone lying at his feet.
@export var ground_attack: AttackData
## Answers someone behind him.
@export var back_attack: AttackData
@export var air_combo: Array[AttackData] = []
## First blow after taking this blade in hand, or after a shot, in the middle of a combo.
@export var switch_attack: AttackData
## Out of a run: light, and heavy. The light one also carries him after somebody he has just sent flying.
@export var run_attack: AttackData
@export var run_heavy: AttackData

@export_group("Armour")
@export var armour_damage: float = 10.0


func get_damage() -> float:
	return damage * 0.2


func get_reach() -> float:
	return 60.0 + attack_range * 2.0


func get_stagger() -> float:
	return stagger * 0.5


## Multiplies every move's duration. Lower is faster.
func get_time_scale() -> float:
	return lerpf(1.7, 0.85, attack_speed / 100.0)


func open(hitbox: Hitbox, attack: AttackData, damage_bonus: float = 1.0) -> void:
	var breaks: float = 1.0 if attack.kind == HitData.Kind.LIGHT else 1.5
	hitbox.open(attack, get_damage() * damage_bonus, get_reach(), get_stagger(), armour_damage * breaks)
	hitbox.weapon = id

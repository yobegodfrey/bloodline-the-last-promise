class_name RangedWeaponData
extends Resource
## An arcade firearm. Scores are the 0-100 design values from the GDD.

@export var id: StringName
@export var display_name: String
@export var color: Color = Color.WHITE

## Set on the copies WeaponProgress makes; the resource files always describe stage 1.
var mastery_stage: int = 1
## Distance from his centre to the end of the barrel, in pixels.
@export var muzzle_forward: float = 115.0

@export_group("Design scores")
@export_range(0, 100) var damage: float = 50.0
@export_range(0, 100) var fire_rate: float = 50.0
@export_range(0, 100) var fire_range: float = 50.0

@export_group("Shot")
## Balances one trigger pull against the weapon's rate of fire.
@export var shot_factor: float = 1.0
@export var automatic: bool = false
@export var pellets: int = 1
@export var spread_degrees: float = 1.5
## Extra spread per shot, and the most it can reach.
@export var recoil_degrees: float = 1.0
@export var recoil_limit: float = 5.0
@export var stagger: float = 10.0
@export var armour_damage: float = 5.0
@export var knockback: float = 60.0
@export var knocks_down: bool = false

@export_group("Falloff")
## Share of the range with full damage, then the share of damage left at full range.
@export_range(0, 1) var falloff_start: float = 0.6
@export_range(0, 1) var falloff_minimum: float = 0.5

@export_group("Ammunition")
@export var magazine: int = 12
@export var reserve: int = 60
@export var reload_time: float = 1.2


## Damage of a whole trigger pull if every pellet hits.
func get_damage() -> float:
	return damage * 0.2 * shot_factor


func get_range() -> float:
	return fire_range * 14.0


func get_interval() -> float:
	return 1.0 / (10.0 * pow(fire_rate / 100.0, 2.0))


func get_falloff(distance: float) -> float:
	var full: float = get_range() * falloff_start
	return remap(clampf(distance, full, get_range()), full, get_range(), 1.0, falloff_minimum)

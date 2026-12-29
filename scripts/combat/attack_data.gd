class_name AttackData
extends Resource
## Timing and shape of one move. Damage, reach and stagger multiply the attacker's base values.

@export var animation: StringName = &"slash_a"
@export var kind: HitData.Kind = HitData.Kind.LIGHT

@export_group("Timing in seconds")
@export var startup: float = 0.08
@export var active: float = 0.08
@export var recovery: float = 0.18

@export_group("Power")
@export var damage: float = 1.0
@export var stagger: float = 1.0
@export var knockback: float = 160.0
@export var knocks_down: bool = false
## Deliberate multi-hit moves raise this. Everything else hits each target once.
@export var max_hits_per_target: int = 1
@export var hit_interval: float = 0.1
## Upward speed given to whoever is light enough, or already off balance.
@export var launch: float = 0.0
## Drives someone in the air into the ground.
@export var slams: bool = false
## Reaches those who already lie on the ground.
@export var hits_downed: bool = false

@export_group("Shape in pixels")
@export var reach: float = 1.0
@export var depth_reach: float = 45.0
@export var low: float = 20.0
@export var high: float = 200.0
@export var both_sides: bool = false

@export_group("Movement")
@export var lunge: float = 200.0
## Downward speed for plunging air attacks.
@export var plunge_speed: float = 0.0
## Upward speed the attacker keeps when an air attack lands.
@export var air_lift: float = 0.0


func get_duration() -> float:
	return startup + active + recovery

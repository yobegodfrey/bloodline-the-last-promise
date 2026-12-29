class_name EnemyMove
extends Resource
## One thing an enemy can do on its turn. `attack` holds timing and shape; startup is the warning.

enum Kind { MELEE, SHOT, CHARGE, SLAM, LOB }

@export var kind: Kind = Kind.MELEE
@export var attack: AttackData
@export var damage: float = 8.0
@export var stagger: float = 20.0
## Reach of the blow in pixels. Unused by shots.
@export var reach: float = 150.0
## Nearest and furthest distance from which the enemy starts this move.
@export var distance: Vector2 = Vector2(0.0, 120.0)
@export var weight: float = 1.0
## Red warnings cannot be parried, only dodged. Yellow ones can.
@export var can_parry: bool = true
## Off for shots fired from cover, which are aimed instead of lined up.
@export var needs_line: bool = true

@export_group("Shots")
@export var shots: int = 1
@export var shot_interval: float = 0.2
@export var shot_speed: float = 850.0

@export_group("Thrown")
@export var blast_radius: float = 190.0
@export var flight_time: float = 1.0

@export_group("Combination")
@export var follow_up: EnemyMove
## Lowest difficulty combo level that uses the follow-up: 0 Easy, 1 Medium, 2 Hard.
@export var follow_up_level: int = 0

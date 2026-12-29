class_name GhostFuryData
extends Resource
## Gauge gains in percent, and the limits that stop them being farmed.

@export var melee_hit: float = 2.0
@export var ranged_hit: float = 1.0
@export var takedown: float = 8.0
@export var perfect_dodge: float = 5.0
@export var parry: float = 5.0
@export var boss_hit: float = 3.0

@export_group("Limits")
## Most enemies one swing can earn from.
@export var targets_per_swing: int = 3
## Seconds before the same enemy can give gauge again.
@export var target_cooldown: float = 0.15
@export var boss_cooldown: float = 0.5

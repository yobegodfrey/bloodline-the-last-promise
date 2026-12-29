class_name DifficultyData
extends Resource
## One campaign difficulty. It changes how enemies behave, never how much health they have.

@export var id: StringName
@export var display_name: String
## 0 Easy, 1 Medium, 2 Hard. Encounters and boss combinations use it to add or remove content.
@export_range(0, 2) var level: int = 1
@export var enemy_damage: float = 1.0
@export var player_health: float = 1.0
## Pause between an enemy's attacks. Higher is calmer.
@export var cooldown_scale: float = 1.0
## Length of attack warnings. Higher is more readable.
@export var warning_scale: float = 1.0
## Chance of enemies blocking and dodging.
@export var defence_scale: float = 1.0
## Longest attack combination enemies use, compared with EnemyMove.follow_up_level.
@export_range(0, 2) var combo_level: int = 1
@export var melee_slots: int = 2
@export var ranged_slots: int = 1
## Least time between two enemies starting to attack.
@export var attack_gap: float = 0.5
@export var pickup_scale: float = 1.0

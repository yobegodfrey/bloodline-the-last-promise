class_name SpawnEntry
extends Resource
## A group of identical enemies in a wave.

@export var enemy: EnemyData
@export var count: int = 1
## Difficulty levels on which it appears: 0 Easy, 1 Medium, 2 Hard.
@export_range(0, 2) var lowest_level: int = 0
@export_range(0, 2) var highest_level: int = 2

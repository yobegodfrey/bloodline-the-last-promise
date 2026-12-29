class_name BossPhase
extends Resource
## How a boss fights until its health falls to the next phase.

## Share of full health at which this phase begins. The first phase uses 1.
@export_range(0, 1) var starts_at: float = 1.0
@export var moves: Array[EnemyMove] = []
@export var speed_scale: float = 1.0
@export var cooldown_scale: float = 1.0
@export var line: String
@export var color: Color = Color(0.3, 0.32, 0.4)

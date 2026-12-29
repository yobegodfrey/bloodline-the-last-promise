class_name BossData
extends EnemyData
## A boss: an enemy with phases and a short presentation.

@export var phases: Array[BossPhase] = []
@export var subtitle: String
@export var defeat_line: String

class_name BossData
extends EnemyData
## A boss: an enemy with phases and a short presentation.

@export var phases: Array[BossPhase] = []
@export var subtitle: String
@export var defeat_line: String
## How well he strings blows together that were not planned as one: 0 not at all, 1 a captain, who does it in a fixed order
## that can be learnt, 2 a boss, who chooses what fits. See Boss.improvise().
@export_range(0, 2) var chain: int = 0

@export_group("Armour")
## Light attacks and bullets cannot wear his armour down.
@export var heavy_armour: bool = false
## Seconds until broken armour returns. 0 means never.
@export var armour_return: float = 0.0

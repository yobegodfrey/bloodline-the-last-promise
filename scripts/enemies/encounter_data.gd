class_name EncounterData
extends Resource
## A fight: waves that arrive one after the other.

@export var title: String
@export var waves: Array[EncounterWave] = []
## Clothing of everyone in it, from Cast.OUTFITS. Empty keeps each enemy's own look.
@export var outfit: StringName
## Above 0, waves repeat until this many seconds have passed.
## Meant to surround him: more fighters on Medium and Hard, who arrive in turns.
@export var is_ambush: bool = false
@export var survive_seconds: float = 0.0


## A single enemy, used for practice and tests.
static func create_single(enemy: EnemyData) -> EncounterData:
	var entry: SpawnEntry = SpawnEntry.new()
	entry.enemy = enemy
	var wave: EncounterWave = EncounterWave.new()
	wave.entries.append(entry)
	var encounter: EncounterData = EncounterData.new()
	encounter.title = enemy.display_name
	encounter.waves.append(wave)
	return encounter

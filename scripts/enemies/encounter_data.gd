class_name EncounterData
extends Resource
## A fight: waves that arrive one after the other.

@export var title: String
@export var waves: Array[EncounterWave] = []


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

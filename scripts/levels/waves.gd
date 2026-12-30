class_name Waves
extends RefCounted
## Turns a line such as "street_fighter*2 gunman +assassin" into a fight. A stage file lists one line for each wave.
##
## `*2` is how many. `+` in front means from Medium on, `++` only on Hard, `-` only on Easy.

const FOLDERS: Array[String] = ["res://resources/enemies/%s.tres", "res://resources/captains/%s.tres"]


static func get_enemy(id: String) -> EnemyData:
	for folder: String in FOLDERS:
		if ResourceLoader.exists(folder % id):
			return load(folder % id)
	push_error("No enemy called %s" % id)
	return null


static func read(lines: Array, outfit: StringName = &"", title: String = "") -> EncounterData:
	var encounter: EncounterData = EncounterData.new()
	encounter.title = title
	encounter.outfit = outfit
	for line: String in lines:
		encounter.waves.append(read_wave(line))
	return encounter


static func read_wave(line: String) -> EncounterWave:
	var wave: EncounterWave = EncounterWave.new()
	for word: String in line.split(" ", false):
		var entry: SpawnEntry = SpawnEntry.new()
		if word.begins_with("++"):
			entry.lowest_level = 2
		elif word.begins_with("+"):
			entry.lowest_level = 1
		elif word.begins_with("-"):
			entry.highest_level = 0
		var parts: PackedStringArray = word.lstrip("+-").split("*")
		entry.count = int(parts[1]) if parts.size() > 1 else 1
		entry.enemy = get_enemy(parts[0])
		wave.entries.append(entry)
	return wave

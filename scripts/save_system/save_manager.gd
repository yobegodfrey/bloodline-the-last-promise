extends Node
## Autoload "SaveManager". One campaign save: versioned, checked on load, and never half-written.

const VERSION: int = 1
const FILE: String = "slot_1.json"
const DIFFICULTY_IDS: Array[String] = ["easy", "medium", "hard"]
const PARTS_PER_STAR: int = 30
## Shape and safe defaults of a save. Loaded values of the wrong type fall back to these.
const TEMPLATE: Dictionary = {
	"version": VERSION,
	"difficulty": "medium",
	"current_level": "level_01",
	"checkpoint": "",
	"run": {"time": 0.0, "damage": 0.0, "defeats": 0, "best_combo": 0, "objectives": [], "tally": {}, "step": 0, "step_x": 0.0},
	"loadout": {"melee": "katana", "ranged": "pistol", "gauge": 0.0, "ammo": {}},
	"levels": {},
	"parts": 0,
	"weapons": {},
	"collectibles": [],
	"seen_scenes": [],
}

## Tests point this elsewhere so they never touch the player's real save.
var folder: String = "user://saves"
var data: Dictionary = TEMPLATE.duplicate(true)
## Something the player should know about the last load, or empty.
var notice: String = ""


func has_save() -> bool:
	return FileAccess.file_exists(_path()) or FileAccess.file_exists(_path(".bak"))


## Starts a new campaign and erases the old one. Which story scenes were seen is kept, so they can be skipped.
func start_new(difficulty_level: int) -> void:
	var seen: Array = data.seen_scenes
	data = TEMPLATE.duplicate(true)
	data.seen_scenes = seen
	begin_level("level_01", difficulty_level)


## Starts one level from its beginning and keeps everything earned.
func begin_level(level_id: String, difficulty_level: int) -> void:
	data.current_level = level_id
	data.checkpoint = ""
	data.run = TEMPLATE.run.duplicate(true)
	data.loadout.ammo = {}
	data.loadout.gauge = 0.0
	data.difficulty = DIFFICULTY_IDS[difficulty_level]
	GameSession.set_difficulty(difficulty_level)
	save()


func get_xp(weapon_id: StringName) -> int:
	return int(data.weapons.get(String(weapon_id), {}).get("xp", 0))


func get_upgrades(weapon_id: StringName) -> Array:
	return data.weapons.get(String(weapon_id), {}).get("upgrades", [])


## Returns true when the weapon reached a new mastery stage.
func add_xp(weapon_id: StringName, amount: int) -> bool:
	var entry: Dictionary = _get_weapon(weapon_id)
	var before: int = WeaponProgress.get_stage(int(entry.xp))
	entry.xp = int(entry.xp) + amount
	return WeaponProgress.get_stage(entry.xp) > before


## Pays for an upgrade. Returns false if it is owned already or too expensive.
func buy_upgrade(weapon: Resource, upgrade_id: String) -> bool:
	var price: int = WeaponProgress.get_upgrades(weapon)[upgrade_id][2]
	if upgrade_id in get_upgrades(weapon.id) or int(data.parts) < price:
		return false
	data.parts = int(data.parts) - price
	_get_weapon(weapon.id).upgrades.append(upgrade_id)
	save()
	return true


## Returns false if it was found before.
func collect(collectible_id: String) -> bool:
	if collectible_id in data.collectibles:
		return false
	data.collectibles.append(collectible_id)
	save()
	return true


func _get_weapon(weapon_id: StringName) -> Dictionary:
	var key: String = String(weapon_id)
	if not data.weapons.has(key):
		data.weapons[key] = {"xp": 0, "upgrades": []}
	return data.weapons[key]


## Writes a temporary file first and keeps the previous save, so a crash cannot destroy progress.
func save() -> bool:
	DirAccess.make_dir_recursive_absolute(folder)
	var file: FileAccess = FileAccess.open(_path(".tmp"), FileAccess.WRITE)
	if file == null:
		push_warning("Save failed: %s" % error_string(FileAccess.get_open_error()))
		return false
	var written: bool = file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if not written:
		push_warning("Save failed: the storage may be full")
		return false
	if FileAccess.file_exists(_path()):
		DirAccess.rename_absolute(_path(), _path(".bak"))
	return DirAccess.rename_absolute(_path(".tmp"), _path()) == OK


## Falls back to the previous save, and keeps an unreadable file for inspection.
func load_save() -> bool:
	notice = ""
	for suffix: String in ["", ".bak"]:
		if not FileAccess.file_exists(_path(suffix)):
			continue
		var loaded: Dictionary = _read(_path(suffix))
		if not loaded.is_empty():
			data = loaded
			GameSession.set_difficulty(DIFFICULTY_IDS.find(data.difficulty))
			if suffix == ".bak":
				notice = "Your latest save could not be read. An earlier one was loaded."
			return true
		DirAccess.rename_absolute(_path(suffix), _path(suffix + ".damaged"))
	if notice.is_empty() and FileAccess.file_exists(_path(".damaged")):
		notice = "Your save could not be read. The damaged file was kept."
	return false


func mark_seen(scene_id: String) -> void:
	if not scene_id in data.seen_scenes:
		data.seen_scenes.append(scene_id)


func has_seen(scene_id: String) -> bool:
	return scene_id in data.seen_scenes


## Records a finished level, keeping the best result. Parts are paid for new stars only.
## Returns the parts earned.
func complete_level(level_id: String, stars: int, seconds: float) -> int:
	var old: Dictionary = data.levels.get(level_id, {"stars": 0, "best_time": seconds})
	var parts: int = PARTS_PER_STAR * maxi(stars - int(old.stars), 0)
	data.parts = int(data.parts) + parts
	data.levels[level_id] = {
		"completed": true, "stars": maxi(stars, int(old.stars)), "best_time": minf(seconds, old.best_time),
	}
	data.checkpoint = ""
	data.run = TEMPLATE.run.duplicate(true)
	save()
	return parts


func _read(path: String) -> Dictionary:
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	var version: Variant = json.data.get("version")
	# A newer game's save must not be guessed at. Older versions will be migrated here.
	if not version is float or int(version) != VERSION:
		return {}
	return _clean(json.data)


func _clean(raw: Dictionary) -> Dictionary:
	var result: Dictionary = _merge(TEMPLATE, raw)
	result.version = VERSION
	if not result.difficulty in DIFFICULTY_IDS:
		result.difficulty = TEMPLATE.difficulty
	for key: String in ["time", "damage", "defeats", "best_combo", "step", "step_x"]:
		result.run[key] = maxf(result.run[key], 0.0)
	result.loadout.gauge = clampf(result.loadout.gauge, 0.0, 100.0)
	for list: Array in [result.seen_scenes, result.collectibles, result.run.objectives]:
		list.assign(list.filter(func(entry: Variant) -> bool: return entry is String))
	for key: String in result.run.tally.keys():
		if not (result.run.tally[key] is float or result.run.tally[key] is int):
			result.run.tally.erase(key)
	result.parts = maxi(int(result.parts), 0)
	result.weapons = _clean_weapons(result.weapons)
	var levels: Dictionary = {}
	for id: String in result.levels:
		var entry: Variant = result.levels[id]
		if entry is Dictionary and entry.get("stars") is float and entry.get("best_time") is float:
			levels[id] = {
				"completed": entry.get("completed") == true, "stars": clampi(int(entry.stars), 0, 3),
				"best_time": maxf(entry.best_time, 0.0),
			}
	result.levels = levels
	return result


func _clean_weapons(raw: Dictionary) -> Dictionary:
	var known: Array = WeaponProgress.MELEE_UPGRADES.keys() + WeaponProgress.RANGED_UPGRADES.keys()
	var result: Dictionary = {}
	for id: String in raw:
		var entry: Variant = raw[id]
		if not entry is Dictionary or not (entry.get("xp") is float or entry.get("xp") is int):
			continue
		var upgrades: Variant = entry.get("upgrades")
		result[id] = {
			"xp": clampi(int(entry.xp), 0, 1_000_000),
			"upgrades": upgrades.filter(func(item: Variant) -> bool: return item in known) if upgrades is Array else [],
		}
	return result


## Takes each known key from `raw` when its type fits. Empty dictionaries accept any content.
func _merge(template: Dictionary, raw: Dictionary) -> Dictionary:
	var result: Dictionary = template.duplicate(true)
	for key: String in template:
		var default: Variant = template[key]
		var value: Variant = raw.get(key)
		if default is Dictionary:
			if value is Dictionary:
				result[key] = value.duplicate(true) if default.is_empty() else _merge(default, value)
		elif default is int or default is float:
			if (value is float or value is int) and is_finite(value):
				result[key] = value
		elif typeof(value) == typeof(default):
			result[key] = value
	return result


func _path(suffix: String = "") -> String:
	return folder.path_join(FILE + suffix)

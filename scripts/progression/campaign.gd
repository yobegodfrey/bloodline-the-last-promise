class_name Campaign
extends RefCounted
## The twelve levels, read from data/missions/campaign.json, and the rules for unlocking and rating them.

const PATH: String = "res://data/missions/campaign.json"
## Goals met, out of five, that earn a second and a third star. Finishing always earns the first.
const TWO_STARS: int = 2
const THREE_STARS: int = 4

static var _levels: Array = []


static func get_levels() -> Array:
	if _levels.is_empty():
		_levels = (load(PATH) as JSON).data.levels
	return _levels


static func get_level(id: String) -> Dictionary:
	for level: Dictionary in get_levels():
		if level.id == id:
			return level
	return {}


## Levels without a scene are still in production.
static func is_built(level: Dictionary) -> bool:
	return level.has("scene")


## The first level is always open; the others open when the one before is finished.
static func is_unlocked(index: int) -> bool:
	return index == 0 or SaveManager.data.levels.has(get_levels()[index - 1].id)


## The five goals of a finished run: text -> whether it was met.
static func get_goals(level: Dictionary, run: Dictionary) -> Dictionary:
	var done: Array = run.objectives
	return {
		"Finish within %d minutes" % level.par_minutes: run.time <= level.par_minutes * 60.0,
		"Take at most %d damage" % level.par_damage: run.damage <= level.par_damage,
		"Never be defeated": run.defeats == 0,
		"Land a %d-hit combo" % level.par_combo: run.best_combo >= level.par_combo,
		"Complete an optional objective": not done.is_empty(),
	}


static func rate(level: Dictionary, run: Dictionary) -> int:
	var met: int = get_goals(level, run).values().count(true)
	return 3 if met >= THREE_STARS else (2 if met >= TWO_STARS else 1)


## Strongboxes hidden in the districts of a level, side rooms included. They are named after their place.
static func get_boxes(id: String) -> PackedStringArray:
	var path: String = StageScript.FOLDER % id
	var names: PackedStringArray = []
	if not ResourceLoader.exists(path):
		return names
	for district: Dictionary in (load(path) as JSON).data.districts:
		for i: int in district.get("stashes", []).size():
			names.append("%s_%s_box_%d" % [id, district.id, i + 1])
		for room: Dictionary in district.get("rooms", []):
			for i: int in room.place.get("stashes", []).size():
				names.append("%s_%s_%s_box_%d" % [id, district.id, room.id, i + 1])
	return names


## The built level after this one, or nothing at the end of the campaign.
static func get_following(id: String) -> Dictionary:
	for i: int in get_levels().size() - 1:
		if get_levels()[i].id == id and is_built(get_levels()[i + 1]):
			return get_levels()[i + 1]
	return {}


## Where Continue leads: the current checkpoint, or else the first open level that is not finished yet.
static func get_continue() -> Dictionary:
	if SaveManager.data.checkpoint != "":
		return get_level(SaveManager.data.current_level)
	for i: int in get_levels().size():
		var level: Dictionary = get_levels()[i]
		if is_built(level) and is_unlocked(i) and not SaveManager.data.levels.has(level.id):
			return level if i > 0 else {}
	return {}

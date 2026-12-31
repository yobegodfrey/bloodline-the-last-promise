class_name LevelSelectMenu
extends MenuScreen
## The campaign: progress, best results and optional replays on any difficulty.

signal chosen(level_id: String, difficulty: int)

const DIFFICULTY_NAMES: Array[String] = ["Easy", "Medium", "Hard"]

var _difficulty: int = 1
var _difficulty_button: Button
var _status: ComicCaption
var _buttons: Array[ComicButton] = []


func open() -> void:
	_difficulty = GameSession.difficulty.level
	_refresh()
	super()


func _title() -> String:
	return "Level selection"


func _get_scene() -> Dictionary:
	return {"kind": &"wide", "top": Color(0.08, 0.1, 0.24), "bottom": Color(0.36, 0.22, 0.48), "centre": Vector2(0.5, 0.3), "edge": ComicButton.GOLD}


func _build() -> void:
	_status = add_caption()
	_difficulty_button = add_button("", _change_difficulty.bind(1))
	add_ways(_difficulty_button, _change_difficulty)
	var act: String = ""
	var grid: GridContainer
	for i: int in Campaign.get_levels().size():
		var level: Dictionary = Campaign.get_levels()[i]
		if level.act != act:
			act = level.act
			add_heading(act)
			grid = add_grid(3)
		_buttons.append(add_card("", _choose.bind(i), CardArt.level(level, func() -> bool: return Campaign.is_unlocked(i)), 270.0, grid))
	_difficulty_button.focus_neighbor_bottom = _difficulty_button.get_path_to(_buttons[0])
	add_back()


func _change_difficulty(step: int) -> void:
	_difficulty = posmod(_difficulty + step, DIFFICULTY_NAMES.size())
	_refresh()


func _refresh() -> void:
	_status.text = "Starting a level replaces your current checkpoint." if SaveManager.data.checkpoint != "" else "Choose a level."
	_difficulty_button.text = "Difficulty:  %s" % DIFFICULTY_NAMES[_difficulty]
	for i: int in _buttons.size():
		var level: Dictionary = Campaign.get_levels()[i]
		var record: Dictionary = SaveManager.data.levels.get(level.id, {})
		var state: String = ""
		if not Campaign.is_built(level):
			state = "Coming later"
		elif not Campaign.is_unlocked(i):
			state = "Locked"
		elif record.is_empty():
			state = "Not finished"
		else:
			state = "%d of 3 stars   %d:%02d" % [record.stars, int(record.best_time) / 60, int(record.best_time) % 60]
		_buttons[i].text = "%s   |   %s" % [level.title, state]
		_buttons[i].is_closed = not (Campaign.is_built(level) and Campaign.is_unlocked(i))
		_buttons[i].queue_redraw()


## Closed levels can still be focused, so a controller player learns why they are closed.
func _choose(index: int) -> void:
	var level: Dictionary = Campaign.get_levels()[index]
	if not Campaign.is_built(level):
		_status.text = "%s is still being made." % level.title
	elif not Campaign.is_unlocked(index):
		_status.text = "Finish %s first." % Campaign.get_levels()[index - 1].title
	else:
		chosen.emit(level.id, _difficulty)

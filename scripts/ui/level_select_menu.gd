class_name LevelSelectMenu
extends MenuScreen
## The campaign: progress, best results and optional replays on any difficulty.

signal chosen(level_id: String, difficulty: int)

const DIFFICULTY_NAMES: Array[String] = ["Easy", "Medium", "Hard"]

var _difficulty: int = 1
var _difficulty_button: Button
var _status: Label
var _buttons: Array[Button] = []


func open() -> void:
	_difficulty = GameSession.difficulty.level
	_refresh()
	super()


func _title() -> String:
	return "Level selection"


func _build() -> void:
	_status = add_label()
	_status.modulate = ACCENT
	_difficulty_button = add_button("", func() -> void:
		_difficulty = (_difficulty + 1) % DIFFICULTY_NAMES.size()
		_refresh())
	var act: String = ""
	for i: int in Campaign.get_levels().size():
		var level: Dictionary = Campaign.get_levels()[i]
		if level.act != act:
			act = level.act
			add_label(act)
		_buttons.append(add_button("", _choose.bind(i)))
	add_button("Back", close)


func _refresh() -> void:
	_status.text = "Starting a level replaces your current checkpoint." if SaveManager.data.checkpoint != "" else "Choose a level."
	_difficulty_button.text = "Difficulty: %s" % DIFFICULTY_NAMES[_difficulty]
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
		_buttons[i].text = "%d.  %s   |   %s" % [i + 1, level.title, state]
		_buttons[i].modulate = Color.WHITE if Campaign.is_built(level) and Campaign.is_unlocked(i) else Color(1, 1, 1, 0.5)


## Closed levels can still be focused, so a controller player learns why they are closed.
func _choose(index: int) -> void:
	var level: Dictionary = Campaign.get_levels()[index]
	if not Campaign.is_built(level):
		_status.text = "%s is still being made." % level.title
	elif not Campaign.is_unlocked(index):
		_status.text = "Finish %s first." % Campaign.get_levels()[index - 1].title
	else:
		chosen.emit(level.id, _difficulty)

class_name NewGameMenu
extends MenuScreen
## Chooses the difficulty of a new campaign.

signal started(level: int)

## Text of the card, who stands for it, mood, colour.
const CARDS: Array = [
	["Easy   |   Calmer enemies, longer warnings", &"nia", &"happy", Color(0.98, 0.7, 0.26)],
	["Medium   |   The intended fight", &"mabullet", &"determined", Color(0.2, 0.5, 0.56)],
	["Hard   |   Fast, crowded, unforgiving", &"street_enforcer", &"angry", Color(0.68, 0.14, 0.18)],
]

var _notice: ComicCaption


func open() -> void:
	var has_progress: bool = SaveManager.data.checkpoint != "" or not SaveManager.data.levels.is_empty()
	_notice.text = "This erases your whole campaign: levels, stars, weapons and notes. To replay one level, use Level selection." if has_progress else ""
	_notice.visible = has_progress
	super()


func _title() -> String:
	return "New game"


func _get_scene() -> Dictionary:
	return {"kind": &"wide", "width": 1560.0, "top": Color(0.12, 0.1, 0.25), "bottom": Color(0.8, 0.34, 0.28), "centre": Vector2(0.5, 0.6)}


func _build() -> void:
	_notice = add_caption()
	var grid: GridContainer = add_grid(3)
	for level: int in CARDS.size():
		add_card(CARDS[level][0], started.emit.bind(level), CardArt.head(CARDS[level][1], CARDS[level][2], CARDS[level][3]), 610.0, grid)
	add_button("Back", close)

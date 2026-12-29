class_name NewGameMenu
extends MenuScreen
## Chooses the difficulty of a new campaign.

signal started(level: int)

const TEXTS: Array[String] = [
	"Easy:  calmer enemies, longer warnings", "Medium:  the intended fight", "Hard:  fast, crowded, unforgiving",
]

var _notice: Label


func open() -> void:
	var has_progress: bool = SaveManager.data.checkpoint != "" or not SaveManager.data.levels.is_empty()
	_notice.text = "This erases your whole campaign: levels, stars, weapons and notes. To replay one level, use Level selection." if has_progress else ""
	_notice.visible = has_progress
	super()


func _title() -> String:
	return "New game"


func _build() -> void:
	_notice = add_label()
	_notice.modulate = ACCENT
	for level: int in TEXTS.size():
		add_button(TEXTS[level], started.emit.bind(level))
	add_button("Back", close)

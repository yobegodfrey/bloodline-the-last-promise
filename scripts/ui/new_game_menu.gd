class_name NewGameMenu
extends MenuScreen
## Chooses the difficulty of a new campaign.

signal started(level: int)

const TEXTS: Array[String] = [
	"Easy:  calmer enemies, longer warnings", "Medium:  the intended fight", "Hard:  fast, crowded, unforgiving",
]

var _notice: Label = Label.new()


func open() -> void:
	_notice.text = "This replaces your saved progress in the level." if SaveManager.data.checkpoint != "" else ""
	super()


func _title() -> String:
	return "New game"


func _build() -> void:
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.modulate = ACCENT
	content.add_child(_notice)
	for level: int in TEXTS.size():
		add_button(TEXTS[level], started.emit.bind(level))
	add_button("Back", close)

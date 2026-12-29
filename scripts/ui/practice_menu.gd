class_name PracticeMenu
extends MenuScreen
## Arenas for trying enemies, weapons and movement. Nothing is earned there.

const STAGES: Dictionary = {
	"Enemies and boss": "res://scenes/gameplay/encounter_arena.tscn",
	"Combat arena": "res://scenes/gameplay/combat_arena.tscn",
	"Movement": "res://scenes/gameplay/movement_test.tscn",
}


func _title() -> String:
	return "Practice"


func _build() -> void:
	add_label("Practice does not earn mastery or parts.")
	for stage: String in STAGES:
		add_button(stage, SceneRouter.go_to.bind(STAGES[stage]))
	add_button("Back", close)

class_name PracticeMenu
extends MenuScreen
## Arenas for trying enemies, weapons and movement. Nothing is earned there.

const STAGES: Dictionary = {
	"Enemies and a boss": "res://scenes/gameplay/encounter_arena.tscn",
	"Weapons and targets": "res://scenes/gameplay/combat_arena.tscn",
}
## Only in builds for development.
const TEST_STAGE: String = "res://scenes/gameplay/movement_test.tscn"


func _title() -> String:
	return "Practice"


func _build() -> void:
	add_label("Practice does not earn mastery or parts.")
	for stage: String in STAGES:
		add_button(stage, SceneRouter.go_to.bind(STAGES[stage]))
	if OS.is_debug_build():
		add_button("Movement test", SceneRouter.go_to.bind(TEST_STAGE))
	add_button("Back", close)

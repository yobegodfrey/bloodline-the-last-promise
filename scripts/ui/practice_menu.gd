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


func _get_scene() -> Dictionary:
	return {
		"actor": &"bruiser", "bust": false, "size": 3.7, "at": Vector2(0.44, 0.98), "mood": &"angry", "bubble": "Come on, then!\nShow me something.", "voice": &"voice_low", "acts": [&"crack_knuckles", &"beckon", &"laugh"],
		"top": Color(0.2, 0.1, 0.16), "bottom": Color(0.86, 0.42, 0.2), "skyline": ["#3c1c2c", 0.5, "#ffc070"], "edge": Color(0.95, 0.55, 0.2),
	}


func _build() -> void:
	add_label("Practice does not earn mastery or parts.")
	for stage: String in STAGES:
		add_button(stage, SceneRouter.go_to.bind(STAGES[stage])).custom_minimum_size.y = 118.0
	if OS.is_debug_build():
		add_button("Movement test", SceneRouter.go_to.bind(TEST_STAGE))
	add_button("Back", close)

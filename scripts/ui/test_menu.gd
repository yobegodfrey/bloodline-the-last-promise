extends MenuScreen
## Temporary first screen for development. The real main menu replaces it in step 8.

const STAGE: String = "res://scenes/gameplay/movement_test.tscn"
const ARENA: String = "res://scenes/gameplay/combat_arena.tscn"
const ENCOUNTERS: String = "res://scenes/gameplay/encounter_arena.tscn"

@onready var _controls: ControlsMenu = $Controls


func _ready() -> void:
	super()
	# The shared frame is created last, so bring the sub-menu back on top of it.
	move_child(_controls, -1)
	_controls.hide()
	_controls.closed.connect(restore_focus)


func restore_focus() -> void:
	if is_node_ready() and not _controls.visible:
		super()


func _title() -> String:
	return "BLOODLINE: THE LAST PROMISE"


func _build() -> void:
	add_button("Movement test", func() -> void: get_tree().change_scene_to_file(STAGE))
	add_button("Combat arena", func() -> void: get_tree().change_scene_to_file(ARENA))
	add_button("Enemies and boss", func() -> void: get_tree().change_scene_to_file(ENCOUNTERS))
	add_button("Settings", func() -> void: _controls.open())
	add_button("Exit", func() -> void: get_tree().quit())


## There is nothing behind this screen, and quitting on one press would be too easy.
func _cancel() -> void:
	pass

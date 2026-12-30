class_name PauseMenu
extends MenuScreen
## Pauses the tree while open.

signal quit_requested
signal weapons_requested

const LINES: Array[String] = ["One breath.", "Hold on, Nia.", "I am not done.", "Think. Then hit."]

var _notice: ComicCaption
var _pauses: int = -1

@onready var _controls: ControlsMenu = $Controls


func _ready() -> void:
	super()
	move_child(_controls, -1)
	_controls.hide()
	_controls.closed.connect(restore_focus)
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if has_open_submenu():
		return
	if visible and event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		close()
		return
	super(event)


func pause(notice: String = "") -> void:
	if not notice.is_empty() or not visible:
		_notice.text = notice
	if visible:
		return
	get_tree().paused = true
	_pauses += 1
	backdrop.scene.bubble = LINES[_pauses % LINES.size()]
	open()


func close() -> void:
	get_tree().paused = false
	super()


func _title() -> String:
	return "Paused"


func _get_scene() -> Dictionary:
	return {"actor": &"mabullet", "size": 185.0, "at": Vector2(0.44, 0.6), "bubble": LINES[0], "voice": &"voice_mabullet", "see_through": true}


## The game must stop at once, so nothing sweeps over it.
func _turns_page() -> bool:
	return false


func _build() -> void:
	_notice = add_caption()
	add_button("Resume", close)
	add_button("Weapons", weapons_requested.emit)
	add_button("Settings", func() -> void: _controls.open())
	add_button("Quit to menu", func() -> void: quit_requested.emit())

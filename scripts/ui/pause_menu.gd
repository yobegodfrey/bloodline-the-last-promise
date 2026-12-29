class_name PauseMenu
extends MenuScreen
## Pauses the tree while open.

signal quit_requested

var _notice: Label

@onready var _controls: ControlsMenu = $Controls


func _ready() -> void:
	super()
	move_child(_controls, -1)
	_controls.hide()
	_controls.closed.connect(restore_focus)
	hide()


func _unhandled_input(event: InputEvent) -> void:
	if _controls.visible:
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
	open()


func close() -> void:
	get_tree().paused = false
	super()


func restore_focus() -> void:
	if is_node_ready() and not _controls.visible:
		super()


func _title() -> String:
	return "Paused"


func _build() -> void:
	_notice = Label.new()
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_notice)
	add_button("Resume", close)
	add_button("Settings", func() -> void: _controls.open())
	add_button("Quit to menu", func() -> void: quit_requested.emit())

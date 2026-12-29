class_name TouchLayoutMenu
extends MenuScreen
## Moves the on-screen buttons. Drag them by touch or mouse; with a controller or keyboard, Accept picks
## the next button, the arrows move it, and Back saves.

const STEP: float = 10.0
const NEUTRAL: Color = Color.WHITE

var _preview: TouchControls = TouchControls.new()
var _selected: int = 0
var _dragged: TouchButton
var _start: Vector2
var _grip: Vector2


func _ready() -> void:
	super()
	# Only a picture here: the real one reacts to touches, this one must not.
	_preview.set_process_input(false)
	_preview.is_preview = true
	add_child(_preview)
	hide()


func open() -> void:
	_selected = 0
	super()
	_preview.refresh()
	_mark()


func close() -> void:
	SettingsManager.changed.emit(&"touch_layout")
	SettingsManager.save_file()
	super()


## The arrows move buttons here, so nothing may take the focus.
func restore_focus() -> void:
	if is_visible_in_tree():
		get_viewport().gui_release_focus()


func _title() -> String:
	return "Move touch buttons"


func _get_shade() -> float:
	return 1.0


func _build() -> void:
	add_label("Drag a button to move it.\nController or keyboard: Accept picks the next button, the arrows move it, Back saves.")
	for button: Button in [add_button("Reset positions", _reset), add_button("Save and go back", close)]:
		button.custom_minimum_size.x = 420.0
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.focus_mode = Control.FOCUS_NONE


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	for move: Array in [[&"ui_left", Vector2.LEFT], [&"ui_right", Vector2.RIGHT], [&"ui_up", Vector2.UP], [&"ui_down", Vector2.DOWN]]:
		if event.is_action_pressed(move[0], true):
			get_viewport().set_input_as_handled()
			_start = _get_selected().position
			_place(_get_selected(), _start + move[1] * STEP)
			_drop(_get_selected())
			return
	if event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		_selected = (_selected + 1) % _preview.buttons.size()
		_mark()
		return
	super(event)


## Touches arrive here as mouse events too.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			for i: int in _preview.buttons.size():
				if _preview.buttons[i].contains(event.position):
					_selected = i
					_dragged = _preview.buttons[i]
					_start = _dragged.position
					_grip = _start - event.position
					_mark()
					get_viewport().set_input_as_handled()
					return
		elif _dragged != null:
			_drop(_dragged)
			_dragged = null
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragged != null:
		_place(_dragged, event.position + _grip)
		get_viewport().set_input_as_handled()


func _get_selected() -> TouchButton:
	return _preview.buttons[_selected]


func _place(button: TouchButton, point: Vector2) -> void:
	_preview.move_button(button, point)
	button.modulate = NEUTRAL if _preview.is_clear(button) else Color(1.0, 0.4, 0.4)


## Buttons may not overlap each other or the joystick, so a bad drop returns to where it started.
func _drop(button: TouchButton) -> void:
	if not _preview.is_clear(button):
		_preview.move_button(button, _start)
		AudioManager.play(&"denied")
	button.modulate = NEUTRAL


func _mark() -> void:
	for i: int in _preview.buttons.size():
		_preview.buttons[i].set_highlighted(i == _selected)


func _reset() -> void:
	SettingsManager.set_touch_layout({})
	_preview.refresh()

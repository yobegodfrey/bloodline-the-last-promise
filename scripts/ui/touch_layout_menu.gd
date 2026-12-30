class_name TouchLayoutMenu
extends MenuScreen
## Changes place, size and visibility of each touch control. Works on a draft: nothing counts until Save, and "Try it" lets
## the player press the new layout first. Drag by touch or mouse; with a controller or keyboard, "Move" hands over the arrows.

enum Mode { EDIT, NUDGE, TRY }

const PANEL_WIDTH: float = 800.0
const NUDGE: float = 10.0
const SIZE_STEP: float = 0.1
const FADE_STEP: float = 0.1
const NAMES: Dictionary = {TouchLayout.STICK: "Movement stick", &"move_left": "Move left", &"move_right": "Move right", &"pause": "Pause"}
const HELP: String = "Drag a control to move it. Nothing changes until you save."

var mode: Mode = Mode.EDIT
var selected: StringName = &"interact"

var _preview: TouchControls = TouchControls.new()
var _dragged: TouchControl
var _grip: Vector2
var _is_changed: bool = false
var _wants_out: bool = false
var _name: Label
var _size: Label
var _fade: Label
var _help: Label
var _rows: Array[Control] = []
var _stop: Button
var _move: Button


func _ready() -> void:
	super()
	_preview.is_preview = true
	_preview.set_process_input(false)
	add_child(_preview)
	# Above the background, below the panel.
	move_child(_preview, 1)
	for control: TouchControl in _preview.get_controls() + [_preview.joystick] + _preview.arrows:
		control.is_muted = true
	_preview.joystick.shows_field = true
	hide()


func open() -> void:
	_preview.draft = SettingsManager.touch_layout.duplicate(true)
	_is_changed = false
	_wants_out = false
	_preview.refresh()
	if _preview.get_control(selected) == null:
		selected = &"interact"
	_set_mode(Mode.EDIT)
	super()
	_refresh()
	_focus_move()


func save() -> void:
	SettingsManager.set_touch_layout(_preview.draft)
	SettingsManager.save_file()
	close()


func close() -> void:
	_preview.release_all()
	_dragged = null
	super()


func restore_focus() -> void:
	if mode == Mode.NUDGE:
		get_viewport().gui_release_focus()
	else:
		super()


func select(action: StringName) -> void:
	selected = action
	_refresh()


## Tries to put a control there. If something is too close it takes the nearest free place. False if there is none near.
func move_to(action: StringName, point: Vector2) -> bool:
	var control: TouchControl = _preview.get_control(action)
	var spot: Vector2 = TouchLayout.find_free(_preview.placed, action, point, control.radius, _preview.area)
	if not spot.is_finite():
		return false
	var entry: Dictionary = TouchLayout.get_entry(_preview.draft, action)
	TouchLayout.place_entry(entry, spot, _preview.area, _preview.placed.fit)
	_store(action, entry)
	return true


func resize(action: StringName, change: float) -> void:
	var entry: Dictionary = TouchLayout.get_entry(_preview.draft, action)
	var wanted: float = clampf(snappedf(entry.size + change, 0.05), TouchLayout.SIZES.x, TouchLayout.SIZES.y)
	var control: TouchControl = _preview.get_control(action)
	var radius: float = control.radius / entry.size * wanted
	var spot: Vector2 = TouchLayout.find_free(_preview.placed, action, control.home, radius, _preview.area)
	if is_equal_approx(wanted, entry.size) or not spot.is_finite():
		AudioManager.play(&"denied")
		return
	entry.size = wanted
	if not spot.is_equal_approx(control.home):
		TouchLayout.place_entry(entry, spot, _preview.area, _preview.placed.fit)
	_store(action, entry)


func change_fade(action: StringName, change: float) -> void:
	var entry: Dictionary = TouchLayout.get_entry(_preview.draft, action)
	var now: float = entry.fade if entry.fade >= 0.0 else SettingsManager.get_value(&"touch_opacity")
	entry.fade = clampf(snappedf(now + change, 0.05), TouchLayout.FADES.x, TouchLayout.FADES.y)
	_store(action, entry)


func reset_one(action: StringName) -> void:
	_preview.draft.erase(action)
	_mark_changed()


func reset_all() -> void:
	_preview.draft = {}
	_mark_changed()


func _title() -> String:
	return "Touch controls"


func _get_scene() -> Dictionary:
	return {"kind": &"plain", "width": PANEL_WIDTH, "top": Color(0.09, 0.08, 0.16), "bottom": Color(0.2, 0.15, 0.3), "ray": Color(1, 1, 1, 0.025), "dots": Color(0.05, 0.04, 0.075, 0.5)}


## Controls are dragged here, so they are shown at once.
func _turns_page() -> bool:
	return false


func _build() -> void:
	content.custom_minimum_size.x = PANEL_WIDTH
	add_back(_cancel)
	title.letters = 56.0
	content.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_BEGIN
	_help = add_label(HELP)
	_help.add_theme_font_size_override(&"font_size", 28)
	_stop = add_button("Stop trying", _set_mode.bind(Mode.EDIT))
	_name = _add_stepper("", func(way: int) -> void: _choose(way), "<", ">")
	_size = _add_stepper("Size", func(way: int) -> void: resize(selected, way * SIZE_STEP))
	_fade = _add_stepper("Opacity", func(way: int) -> void: change_fade(selected, way * FADE_STEP))
	_move = _add_row(["Move with arrows", _set_mode.bind(Mode.NUDGE), "Try it", _set_mode.bind(Mode.TRY)])
	_add_row(["Reset this one", func() -> void: reset_one(selected), "Reset all", reset_all])
	_add_row(["Move panel", _swap_side, "Cancel", close, "Save", save])


## The panel sits in the middle, between the hands.
func _apply_safe_area() -> void:
	super()
	var side: int = maxi(int((get_viewport_rect().size.x - PANEL_WIDTH) * 0.5), 0)
	_margin.add_theme_constant_override(&"margin_left", side)
	_margin.add_theme_constant_override(&"margin_right", side)


func _cancel() -> void:
	if mode != Mode.EDIT:
		_set_mode(Mode.EDIT)
	elif _is_changed and not _wants_out:
		_wants_out = true
		_help.text = "Not saved. Go back once more to drop the changes, or choose Save."
	else:
		close()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and mode == Mode.NUDGE:
		for way: Array in [[&"ui_left", Vector2.LEFT], [&"ui_right", Vector2.RIGHT], [&"ui_up", Vector2.UP], [&"ui_down", Vector2.DOWN]]:
			if event.is_action_pressed(way[0], true):
				get_viewport().set_input_as_handled()
				_nudge(way[1])
				return
		if event.is_action_pressed(&"ui_accept"):
			get_viewport().set_input_as_handled()
			_set_mode(Mode.EDIT)
			return
	super(event)


## The first finger arrives here as mouse events too, so dragging works the same with both.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if mode != Mode.TRY:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and _grab(event.position):
				get_viewport().set_input_as_handled()
				return
			if not event.pressed and _dragged != null:
				_drop(event.position + _grip)
				get_viewport().set_input_as_handled()
				return
		elif event is InputEventMouseMotion and _dragged != null:
			_drag_to(event.position + _grip)
			get_viewport().set_input_as_handled()
			return
	super(event)


func _process(_delta: float) -> void:
	if is_visible_in_tree() and mode == Mode.TRY:
		var held: PackedStringArray = []
		for control: TouchControl in _preview.get_controls():
			if control.is_held():
				held.append(_describe(control.action))
		_help.text = "Pressed: %s" % ", ".join(held) if not held.is_empty() else "Press the controls. Nothing happens in the game."


func _grab(point: Vector2) -> bool:
	if find_button(point) != null:
		return false
	for control: TouchControl in _preview.get_controls():
		if control.home.distance_to(point) <= control.radius * TouchButton.HIT_MARGIN:
			if mode == Mode.NUDGE:
				_set_mode(Mode.EDIT)
			_dragged = control
			_grip = control.home - point
			select(control.action)
			return true
	return false


func _drag_to(point: Vector2) -> void:
	_margin.modulate.a = 0.15
	_dragged.position = point.clamp(_preview.area.position, _preview.area.end)
	var is_clear: bool = TouchLayout.is_clear(_preview.placed, _dragged.action, _dragged.position, _dragged.radius)
	_dragged.self_modulate = Color.WHITE if is_clear else Color(1.0, 0.4, 0.4)


func _drop(point: Vector2) -> void:
	var control: TouchControl = _dragged
	_dragged = null
	_margin.modulate.a = 1.0
	control.self_modulate = Color.WHITE
	if point.distance_to(control.home) < 1.0:
		_refresh()
	elif not move_to(control.action, point):
		AudioManager.play(&"denied")
		_refresh()


## Steps over whatever stands in the way.
func _nudge(way: Vector2) -> void:
	var control: TouchControl = _preview.get_control(selected)
	var room: Rect2 = _preview.area.grow(-control.radius - TouchLayout.EDGE * minf(_preview.placed.fit, 1.0))
	var point: Vector2 = control.home + way * NUDGE
	while room.grow(1.0).has_point(point):
		if TouchLayout.is_clear(_preview.placed, selected, point, control.radius):
			move_to(selected, point)
			return
		point += way * NUDGE
	AudioManager.play(&"denied")


func _choose(way: int) -> void:
	var all: Array[StringName] = TouchLayout.get_actions(_preview.uses_arrows)
	select(all[posmod(all.find(selected) + way, all.size())])


func _swap_side() -> void:
	content.size_flags_vertical ^= Control.SIZE_SHRINK_END


func _store(action: StringName, entry: Dictionary) -> void:
	_preview.draft[action] = entry
	_mark_changed()


func _mark_changed() -> void:
	_is_changed = true
	_wants_out = false
	_help.text = HELP
	_refresh()


func _set_mode(value: Mode) -> void:
	mode = value
	_preview.release_all()
	_preview.set_process_input(mode == Mode.TRY)
	for row: Control in _rows:
		row.visible = mode == Mode.EDIT
	_stop.visible = mode == Mode.TRY
	_help.text = "Arrows move it. Accept or Back when done." if mode == Mode.NUDGE else HELP
	if is_node_ready():
		_refresh()
		restore_focus()
		_focus_move()


func _focus_move() -> void:
	if mode == Mode.EDIT and is_visible_in_tree() and InputManager.device_kind != InputManager.DeviceKind.TOUCH:
		_move.grab_focus()


func _refresh() -> void:
	_preview.refresh()
	for control: TouchControl in _preview.get_controls():
		control.self_modulate = Color.WHITE
		if control != _preview.joystick:
			control.set_highlighted(control.action == selected and mode != Mode.TRY)
	_preview.joystick.modulate = Color(1.0, 0.85, 0.45, _preview.joystick.modulate.a) if selected == TouchLayout.STICK and mode != Mode.TRY else Color(1, 1, 1, _preview.joystick.modulate.a)
	var entry: Dictionary = TouchLayout.get_entry(_preview.draft, selected)
	_name.text = _describe(selected)
	_size.text = "Size  %d%%" % roundi(entry.size * 100.0)
	_fade.text = "Opacity  %d%%" % roundi((entry.fade if entry.fade >= 0.0 else SettingsManager.get_value(&"touch_opacity")) * 100.0)


func _describe(action: StringName) -> String:
	return NAMES.get(action, TouchLayout.get_label(action))


## [ - ]  text  [ + ]
func _add_stepper(text: String, step: Callable, less: String = "-", more: String = "+") -> Label:
	var row: HBoxContainer = _new_row()
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: Array in [[less, -1], [more, 1]]:
		var button: Button = add_button(side[0], step.bind(side[1]))
		button.custom_minimum_size.x = 150.0
		button.reparent(row)
		if side[1] < 0:
			row.add_child(label)
	return label


## Takes text and callable in turn. Returns the first button.
func _add_row(parts: Array) -> Button:
	var row: HBoxContainer = _new_row()
	for i: int in range(0, parts.size(), 2):
		var button: Button = add_button(parts[i], parts[i + 1])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.reparent(row)
	return row.get_child(0)


func _new_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	content.add_child(row)
	_rows.append(row)
	return row

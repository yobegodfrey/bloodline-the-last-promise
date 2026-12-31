class_name BindingsMenu
extends SettingsPage
## Shared by the pages for controller, keyboard and mouse: a picture of the device on the left and one row for each action. Press
## a row, then the new button. A button that is taken is only given away after a question.

## A pad has no spare "cancel" button while listening, so listening ends by itself.
const LISTEN_SECONDS: float = 5.0

var device: InputRemapper.Device
var art: DeviceArt

var _status: ComicCaption
var _question: QuestionMenu = QuestionMenu.new()
## [action, which of its keys, button]
var _rows: Array[Array] = []
## Row that waits for a press, or -1.
var _listening: int = -1
var _time_left: float = 0.0


func _ready() -> void:
	title.letters = 60.0
	super()
	add_submenu(_question)
	add_child(art)
	# On the page, behind the buttons.
	move_child(art, 1)
	# Always in view, since the rows scroll.
	_status = ComicCaption.new()
	# Room for two lines at any time, or the rows would slip away under the pointer.
	_status.custom_minimum_size.y = 116.0
	_status.max_lines_visible = 2
	_column.add_child(_status)
	_column.move_child(_status, 1)
	_apply_safe_area()
	InputManager.device_changed.connect(func(_kind: InputManager.DeviceKind) -> void: _refresh())
	_refresh()
	_say("")


func open() -> void:
	_refresh()
	_say("")
	super()


func close() -> void:
	_listening = -1
	super()


func is_listening() -> bool:
	return _listening >= 0


func get_row(action: StringName, slot: int = 0) -> Button:
	for row: Array in _rows:
		if row[0] == action and row[1] == slot:
			return row[2]
	return null


## Override: what is said while nothing happens.
func _get_help() -> String:
	return ""


## Override: true for an input that may be given to an action here.
func _can_take(_event: InputEvent) -> bool:
	return false


## Override: true if the action can do without an input of this kind.
func _can_be_empty(_action: StringName) -> bool:
	return false


func add_binding(action: StringName, slot: int = 0) -> void:
	var index: int = _rows.size()
	var button: Button = add_button("", _listen.bind(index))
	button.focus_entered.connect(func() -> void: art.choose(_get_inputs(action, slot)))
	button.mouse_entered.connect(func() -> void: art.choose(_get_inputs(action, slot)))
	_rows.append([action, slot, button])


func add_reset(text: String) -> void:
	add_button(text, func() -> void:
		InputRemapper.restore_device(device)
		SettingsManager.save_file()
		_refresh()
		_say("As it was at first."))


func _apply_safe_area() -> void:
	super()
	if art != null:
		var room: Rect2 = backdrop.get_picture_area().grow_individual(-34, -30, -4, -24)
		art.position = room.position
		art.size = room.size
		art.queue_redraw()


func _process(delta: float) -> void:
	if is_listening():
		_time_left -= delta
		if _time_left <= 0.0:
			_stop("Nothing was pressed. All stays as it is.")


func _input(event: InputEvent) -> void:
	if not is_listening():
		super(event)
		return
	if event is InputEventScreenTouch and event.pressed:
		_stop("Cancelled.")
	elif event is InputEventKey and event.is_pressed() and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_stop("Cancelled.")
	elif event.device != InputEvent.DEVICE_ID_EMULATION and InputRemapper.get_device(event) == device and _can_take(event):
		get_viewport().set_input_as_handled()
		_take(event)


func _listen(index: int) -> void:
	_listening = index
	_time_left = LISTEN_SECONDS
	_status.text = "Press the new %s for: %s" % [["key", "mouse button", "button"][device], _describe(index)]
	(_rows[index][2] as Button).text = "%s:  ..." % _describe(index)


func _take(event: InputEvent) -> void:
	var index: int = _listening
	var action: StringName = _rows[index][0]
	var old: InputEvent = _get_input(action, _rows[index][1])
	var word: String = InputPrompts.for_event(event)
	if old != null and InputRemapper.to_data(old) == InputRemapper.to_data(event):
		if _can_be_empty(action):
			InputRemapper.unbind(action, old)
			_finish("%s has no button here any more." % _describe(index))
		else:
			_stop("It had %s already." % word)
		return
	var owner: StringName = InputRemapper.find_owner(event)
	if owner == &"" or owner == action:
		InputRemapper.rebind(action, event, _rows[index][1])
		_finish("%s is now on %s." % [_describe(index), word])
		return
	_listening = -1
	_refresh()
	var loss: String = "gets %s instead" % InputPrompts.for_event(old) if old != null else "loses it"
	var clean: InputEvent = InputRemapper.from_data(InputRemapper.to_data(event))
	_question.ask("%s is already used for %s.\nReplace it? %s then %s." % [word, InputRemapper.NAMES[owner], InputRemapper.NAMES[owner], loss], "Replace", "Cancel", func() -> void:
		InputRemapper.rebind(action, clean, _rows[index][1])
		_finish("%s is now on %s. %s %s." % [_describe(index), word, InputRemapper.NAMES[owner], loss]))


func _finish(message: String) -> void:
	SettingsManager.save_file()
	_stop(message)


func _stop(message: String) -> void:
	_listening = -1
	_refresh()
	_say(message)


func _say(message: String) -> void:
	_status.text = message if message != "" else _get_help()


func _get_input(action: StringName, slot: int) -> InputEvent:
	var events: Array[InputEvent] = InputRemapper.get_events(action, device)
	return events[slot] if slot < events.size() else null


## What lights up in the picture for a row.
func _get_inputs(action: StringName, slot: int) -> Array[InputEvent]:
	var event: InputEvent = _get_input(action, slot)
	var found: Array[InputEvent] = []
	if event != null:
		found.append(event)
	return found


func _get_input_name(action: StringName, slot: int) -> String:
	return InputPrompts.for_event(_get_input(action, slot))


func _refresh() -> void:
	if is_listening():
		return
	for i: int in _rows.size():
		(_rows[i][2] as Button).text = "%s:  %s" % [_describe(i), _get_input_name(_rows[i][0], _rows[i][1])]
		if (_rows[i][2] as Button).has_focus():
			art.choose(_get_inputs(_rows[i][0], _rows[i][1]))
	art.queue_redraw()


func _describe(index: int) -> String:
	return "%s%s" % [InputRemapper.NAMES[_rows[index][0]], ", second key" if _rows[index][1] == 1 else ""]

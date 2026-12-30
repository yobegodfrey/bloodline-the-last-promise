class_name TouchControls
extends Control
## On-screen controls. Every finger belongs to exactly one control from the moment it lands until it is lifted.
##
## Who gets a new finger: a button, then the balloon over something that can be used, then the stick, and the stick only
## inside its own field and not right beside a button. The player can have two arrows in place of the stick.
## A finger that has an owner is not passed on to anything else.

## The stick leaves this much room around a button, at 100% size, so a near miss never makes him walk.
const NEAR_MISS: float = 26.0
## There only while they can do something.
const CONTEXTUAL: Array[StringName] = [&"ghost_fury", &"interact"]

var buttons: Array[TouchButton] = []
var joystick: TouchJoystick = TouchJoystick.new()
var arrows: Array[TouchArrow] = []
## Which of the two ways to move is on the screen.
var uses_arrows: bool = false
## A preview is always shown, whatever device is in use, and uses `draft` instead of the saved layout.
var is_preview: bool = false
var draft: Dictionary = {}
## What TouchLayout.solve made of it.
var placed: Dictionary = {}
var area: Rect2

## Finger number -> TouchControl.
var _owners: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(joystick)
	for action: StringName in TouchLayout.ARROWS:
		arrows.append(TouchArrow.new(action, TouchLayout.get_label(action)))
		add_child(arrows.back())
	arrows[0].partner = arrows[1]
	arrows[1].partner = arrows[0]
	for action: StringName in TouchLayout.CONTROLS:
		if action == TouchLayout.STICK or action in TouchLayout.ARROWS:
			continue
		var button: TouchButton = TouchButton.new(action, TouchLayout.get_label(action))
		button.set_absent(action in CONTEXTUAL and not is_preview)
		buttons.append(button)
		add_child(button)
	InputManager.device_changed.connect(func(_kind: InputManager.DeviceKind) -> void: refresh())
	InputManager.screen_changed.connect(refresh)
	SettingsManager.changed.connect(_on_setting_changed)
	get_viewport().size_changed.connect(refresh)
	visibility_changed.connect(_on_visibility_changed)
	refresh()


func _notification(what: int) -> void:
	# In all of these the release of a finger may never arrive.
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_PAUSED, NOTIFICATION_EXIT_TREE]:
		release_all()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		# A touch that Android takes back arrives as a release, too.
		if event.pressed and not event.canceled:
			_begin(event.index, event.position)
			if _owners.has(event.index):
				InputManager.claim_touch(event)
		elif _owners.has(event.index):
			_end(event.index)
			InputManager.claim_touch(event)
	elif event is InputEventScreenDrag and _owners.has(event.index):
		var arrow: TouchArrow = _owners[event.index] as TouchArrow
		if arrow != null and arrow.wants_partner(event.position):
			_end(event.index)
			_give(event.index, arrow.partner, event.position)
		_owners[event.index].drag(event.index, event.position)
		get_viewport().set_input_as_handled()


func refresh() -> void:
	layout(SafeArea.get_rect(get_viewport()))
	visible = is_preview or InputManager.device_kind == InputManager.DeviceKind.TOUCH \
			or SettingsManager.get_value(&"touch_always_visible")


func layout(new_area: Rect2, device_fit: float = SafeArea.get_touch_fit()) -> void:
	area = new_area
	var custom: Dictionary = draft if is_preview else SettingsManager.touch_layout
	_choose_movement(SettingsManager.get_value(&"touch_arrows"))
	placed = TouchLayout.solve(custom, area, SettingsManager.get_value(&"touch_scale") * device_fit, uses_arrows)
	joystick.area = area
	for control: TouchControl in get_controls():
		if not placed.has(control.action):
			continue
		control.home = placed[control.action][0]
		control.radius = placed[control.action][1]
		# A stick under a thumb stays under it.
		if not (control == joystick and joystick.is_held()):
			control.position = control.home
		var fade: float = TouchLayout.get_entry(custom, control.action).fade
		control.modulate.a = fade if fade >= 0.0 else SettingsManager.get_value(&"touch_opacity")
		control.queue_redraw()


## The controls in use, those included that wait for their moment.
func get_controls() -> Array[TouchControl]:
	var result: Array[TouchControl] = []
	if uses_arrows:
		result.append_array(arrows)
	else:
		result.append(joystick)
	result.append_array(buttons)
	return result


## Changes between stick and arrows. A thumb on the one that goes lets go of it, so he never keeps running by himself.
func _choose_movement(wants_arrows: bool) -> void:
	if wants_arrows != uses_arrows:
		release_all()
	uses_arrows = wants_arrows
	joystick.visible = not uses_arrows
	for arrow: TouchArrow in arrows:
		arrow.visible = uses_arrows


func get_control(action: StringName) -> TouchControl:
	for control: TouchControl in get_controls():
		if control.action == action:
			return control
	return null


## The Ghost Fury button is there only while the gauge is full.
func set_can_unleash(on: bool) -> void:
	var button: TouchButton = get_control(&"ghost_fury") as TouchButton
	button.set_highlighted(on)
	button.set_absent(not on)


## The Interact button is there only while something can be used, always where the player has put it.
func set_can_interact(on: bool) -> void:
	var button: TouchButton = get_control(&"interact") as TouchButton
	button.set_highlighted(on)
	button.set_absent(not on, true)


func release_all() -> void:
	for finger: int in _owners.keys():
		_end(finger)


## Which control a finger landing here belongs to, or null.
func find_owner(point: Vector2) -> TouchControl:
	var nearest: TouchControl = null
	var is_near_miss: bool = false
	if uses_arrows:
		for arrow: TouchArrow in arrows:
			if arrow.contains(point):
				nearest = arrow
	for button: TouchButton in buttons:
		if button.contains(point):
			if nearest == null or button.home.distance_to(point) - button.radius < nearest.home.distance_to(point) - nearest.radius:
				nearest = button
		elif not button.is_absent and button.home.distance_to(point) <= button.radius * TouchButton.HIT_MARGIN + NEAR_MISS * placed.fit:
			is_near_miss = true
	if nearest != null:
		return nearest
	for prompt: InteractPrompt in get_tree().get_nodes_in_group(InteractPrompt.GROUP):
		if prompt.is_wanted() and prompt.get_screen_rect().has_point(point):
			return get_control(&"interact")
	if uses_arrows:
		return null
	if joystick.home.distance_to(point) <= joystick.radius or (joystick.contains(point) and not is_near_miss):
		return joystick
	return null


func _begin(finger: int, point: Vector2) -> void:
	_end(finger)
	var control: TouchControl = find_owner(point)
	if control != null:
		_give(finger, control, point)


func _give(finger: int, control: TouchControl, point: Vector2) -> void:
	_owners[finger] = control
	control.begin(finger, point)


func _end(finger: int) -> void:
	var control: TouchControl = _owners.get(finger)
	_owners.erase(finger)
	if control != null:
		control.end(finger)


func _on_setting_changed(key: StringName) -> void:
	if String(key).begins_with("touch_"):
		refresh()


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		release_all()

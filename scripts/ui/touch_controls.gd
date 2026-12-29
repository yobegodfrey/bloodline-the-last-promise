class_name TouchControls
extends Control
## On-screen controls. Gives each finger to one control, so fingers never interfere.

## Offset from the safe area's bottom right corner, then radius, at 100% size.
const BUTTONS: Dictionary = {
	&"jump": ["Jump", Vector2(-130, -130), 80.0],
	&"attack_light": ["Light", Vector2(-320, -120), 86.0],
	&"attack_heavy": ["Heavy", Vector2(-475, -290), 78.0],
	&"shoot": ["Shoot", Vector2(-300, -315), 78.0],
	&"dodge": ["Dodge", Vector2(-130, -325), 74.0],
	&"ghost_fury": ["Fury", Vector2(-505, -110), 72.0],
	&"parry": ["Guard", Vector2(-300, -492), 66.0],
}
## The same, measured from the top right corner.
const TOP_BUTTONS: Dictionary = {
	&"pause": ["II", Vector2(-80, 80), 50.0],
	&"switch_ranged": ["Gun", Vector2(-220, 80), 50.0],
	&"switch_melee": ["Blade", Vector2(-360, 80), 50.0],
	&"reload": ["Load", Vector2(-500, 80), 50.0],
}
const STICK_OFFSET: Vector2 = Vector2(240, -230)
const STICK_RADIUS: float = 130.0
## Part of the screen, from the left and from the bottom, where a touch starts the stick.
const STICK_ZONE: Vector2 = Vector2(0.45, 0.7)
## Dragging this far from where the finger landed on Shoot turns the drag into aiming.
const AIM_DRAG: float = 45.0

var buttons: Array[TouchButton] = []
var joystick: TouchJoystick = TouchJoystick.new()
## A preview is always shown, whatever device is in use.
var is_preview: bool = false

## Finger index -> TouchButton or TouchJoystick.
var _fingers: Dictionary = {}
var _aim_origin: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(joystick)
	for action: StringName in BUTTONS.merged(TOP_BUTTONS):
		var spec: Array = BUTTONS.get(action, TOP_BUTTONS.get(action))
		var button: TouchButton = TouchButton.new(action, spec[0])
		buttons.append(button)
		add_child(button)
	InputManager.device_changed.connect(func(_kind: InputManager.DeviceKind) -> void: refresh())
	SettingsManager.changed.connect(func(_key: StringName) -> void: refresh())
	get_viewport().size_changed.connect(refresh)
	visibility_changed.connect(_on_visibility_changed)
	refresh()


func _notification(what: int) -> void:
	# The release event never arrives if the app loses focus while a finger is down.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		release_all()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_begin(event.index, event.position)
		else:
			_end(event.index)
	elif event is InputEventScreenDrag:
		var control: Node2D = _fingers.get(event.index)
		if control == joystick:
			joystick.drag(event.position)
		elif control is TouchButton and control.action == &"shoot":
			_set_aim(event.position - _aim_origin)


func refresh() -> void:
	layout(SafeArea.get_rect(get_viewport()))
	modulate.a = SettingsManager.get_value(&"touch_opacity")
	visible = is_preview or InputManager.device_kind == InputManager.DeviceKind.TOUCH \
			or SettingsManager.get_value(&"touch_always_visible")


func layout(area: Rect2) -> void:
	var size_scale: float = SettingsManager.get_value(&"touch_scale")
	var top_right: Vector2 = Vector2(area.end.x, area.position.y)
	for button: TouchButton in buttons:
		var at_top: bool = TOP_BUTTONS.has(button.action)
		var spec: Array = TOP_BUTTONS[button.action] if at_top else BUTTONS[button.action]
		var offset: Vector2 = SettingsManager.touch_layout.get(button.action, spec[1])
		button.position = (top_right if at_top else area.end) + offset * size_scale
		button.radius = spec[2] * size_scale
		# A layout made at another size or on another phone must never lose a button.
		var reach: Vector2 = Vector2.ONE * button.radius
		button.position = button.position.clamp(area.position + reach, area.end - reach)
		button.queue_redraw()
	joystick.radius = STICK_RADIUS * size_scale
	joystick.rest_position = Vector2(area.position.x, area.end.y) + STICK_OFFSET * size_scale
	if not _fingers.values().has(joystick):
		joystick.position = joystick.rest_position
	joystick.queue_redraw()


## Stores a button's place, measured from its corner so it suits every screen shape.
func move_button(button: TouchButton, point: Vector2) -> void:
	var area: Rect2 = SafeArea.get_rect(get_viewport())
	var corner: Vector2 = Vector2(area.end.x, area.position.y) if TOP_BUTTONS.has(button.action) else area.end
	SettingsManager.touch_layout[button.action] = (point - corner) / SettingsManager.get_value(&"touch_scale")
	layout(area)


func is_clear(button: TouchButton) -> bool:
	if button.position.distance_to(joystick.rest_position) < button.radius + joystick.radius:
		return false
	return buttons.all(func(other: TouchButton) -> bool:
		return other == button or button.position.distance_to(other.position) > button.radius + other.radius)


func set_highlight(action: StringName, on: bool) -> void:
	for button: TouchButton in buttons:
		if button.action == action:
			button.set_highlighted(on)


func release_all() -> void:
	for finger: int in _fingers.keys():
		_end(finger)


func _begin(finger: int, point: Vector2) -> void:
	_end(finger)
	var nearest: TouchButton = null
	for button: TouchButton in buttons:
		if button.contains(point) and not button.is_pressed:
			if nearest == null or button.position.distance_to(point) < nearest.position.distance_to(point):
				nearest = button
	if nearest != null:
		_fingers[finger] = nearest
		if nearest.action == &"shoot":
			_aim_origin = point
		nearest.set_pressed(true)
	elif _is_in_stick_zone(point) and not _fingers.values().has(joystick):
		_fingers[finger] = joystick
		joystick.begin(point)


func _end(finger: int) -> void:
	var control: Node2D = _fingers.get(finger)
	_fingers.erase(finger)
	if control is TouchButton:
		control.set_pressed(false)
		if control.action == &"shoot":
			_set_aim(Vector2.ZERO)
	elif control is TouchJoystick:
		control.end()


func _set_aim(drag: Vector2) -> void:
	var aim: Vector2 = drag.normalized() if drag.length() >= AIM_DRAG else Vector2.ZERO
	var strengths: Dictionary = {
		&"aim_left": -aim.x, &"aim_right": aim.x, &"aim_up": -aim.y, &"aim_down": aim.y,
	}
	for action: StringName in strengths:
		if strengths[action] > 0.0:
			Input.action_press(action, strengths[action])
		else:
			Input.action_release(action)


func _is_in_stick_zone(point: Vector2) -> bool:
	var view: Vector2 = get_viewport_rect().size
	return point.x <= view.x * STICK_ZONE.x and point.y >= view.y * (1.0 - STICK_ZONE.y)


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		release_all()

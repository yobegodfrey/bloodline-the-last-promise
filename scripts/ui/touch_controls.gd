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
}
## The same, measured from the top right corner.
const TOP_BUTTONS: Dictionary = {
	&"pause": ["II", Vector2(-80, 80), 50.0],
	&"switch_ranged": ["Gun", Vector2(-220, 80), 50.0],
	&"switch_melee": ["Blade", Vector2(-360, 80), 50.0],
}
const STICK_OFFSET: Vector2 = Vector2(240, -230)
const STICK_RADIUS: float = 130.0
## Part of the screen, from the left and from the bottom, where a touch starts the stick.
const STICK_ZONE: Vector2 = Vector2(0.45, 0.7)

var buttons: Array[TouchButton] = []
var joystick: TouchJoystick = TouchJoystick.new()

## Finger index -> TouchButton or TouchJoystick.
var _fingers: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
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
	elif event is InputEventScreenDrag and _fingers.get(event.index) == joystick:
		joystick.drag(event.position)


func refresh() -> void:
	layout(SafeArea.get_rect(get_viewport()))
	modulate.a = SettingsManager.get_value(&"touch_opacity")
	visible = InputManager.device_kind == InputManager.DeviceKind.TOUCH \
			or SettingsManager.get_value(&"touch_always_visible")


func layout(area: Rect2) -> void:
	var size_scale: float = SettingsManager.get_value(&"touch_scale")
	var top_right: Vector2 = Vector2(area.end.x, area.position.y)
	for button: TouchButton in buttons:
		var at_top: bool = TOP_BUTTONS.has(button.action)
		var spec: Array = TOP_BUTTONS[button.action] if at_top else BUTTONS[button.action]
		button.position = (top_right if at_top else area.end) + spec[1] * size_scale
		button.radius = spec[2] * size_scale
		button.queue_redraw()
	joystick.radius = STICK_RADIUS * size_scale
	joystick.rest_position = Vector2(area.position.x, area.end.y) + STICK_OFFSET * size_scale
	if not _fingers.values().has(joystick):
		joystick.position = joystick.rest_position
	joystick.queue_redraw()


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
		nearest.set_pressed(true)
	elif _is_in_stick_zone(point) and not _fingers.values().has(joystick):
		_fingers[finger] = joystick
		joystick.begin(point)


func _end(finger: int) -> void:
	var control: Node2D = _fingers.get(finger)
	_fingers.erase(finger)
	if control is TouchButton:
		control.set_pressed(false)
	elif control is TouchJoystick:
		control.end()


func _is_in_stick_zone(point: Vector2) -> bool:
	var view: Vector2 = get_viewport_rect().size
	return point.x <= view.x * STICK_ZONE.x and point.y >= view.y * (1.0 - STICK_ZONE.y)


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		release_all()

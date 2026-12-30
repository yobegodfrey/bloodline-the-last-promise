class_name PlayerInput
extends Node
## Turns raw input into player intent: movement, buffered presses and controller chords.

signal action_pressed(action: StringName)
signal interact_changed(can_interact: bool)

const BUFFERED_ACTIONS: Array[StringName] = [
	&"jump", &"dodge", &"attack_light", &"attack_heavy", &"shoot", &"switch_melee", &"switch_ranged",
	&"ghost_fury", &"reload", &"parry", &"interact", &"lock_on",
]

## Seconds a press stays valid while the player is busy with something else.
var buffer_time: float = 0.15
var dodge_buffer: float = 0.24
## Set by the player when something nearby can be used.
var can_interact: bool = false:
	set(value):
		if value != can_interact:
			can_interact = value
			interact_changed.emit(value)

var _buffer: Dictionary = {}
var _axis_held: Dictionary = {}
var _run_latched: bool = false


func _physics_process(delta: float) -> void:
	for action: StringName in _buffer.keys():
		_buffer[action] -= delta
		if _buffer[action] <= 0.0:
			_buffer.erase(action)
	if get_move().is_zero_approx():
		_run_latched = false


func _unhandled_input(event: InputEvent) -> void:
	# Holding L3 while steering is awkward, so on a pad one click runs until the stick is released.
	if event is InputEventJoypadButton and event.is_action_pressed(&"sprint"):
		_run_latched = true
	for action: StringName in BUFFERED_ACTIONS:
		if _is_new_press(event, action):
			var resolved: StringName = _resolve(event, action)
			_buffer[resolved] = dodge_buffer if resolved == &"dodge" else buffer_time
			action_pressed.emit(resolved)


func get_move() -> Vector2:
	var raw: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	return _scale_stick(raw)


func get_aim() -> Vector2:
	var aim: Vector2 = _scale_stick(Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down"))
	if InputManager.device_kind == InputManager.DeviceKind.GAMEPAD and SettingsManager.get_value(&"invert_aim_y"):
		aim.y = -aim.y
	return aim


func is_running() -> bool:
	return _run_latched or Input.is_action_pressed(&"sprint")


## True while a recent press is waiting to be used.
func has(action: StringName) -> bool:
	return _buffer.has(action)


## True once per press, if the press is recent enough.
func consume(action: StringName) -> bool:
	return _buffer.erase(action)


## Puts a press back, so the next state can use it.
func press(action: StringName) -> void:
	_buffer[action] = buffer_time


func clear() -> void:
	_buffer.clear()
	_axis_held.clear()
	_run_latched = false


func _scale_stick(value: Vector2) -> Vector2:
	if InputManager.device_kind == InputManager.DeviceKind.GAMEPAD:
		value *= SettingsManager.get_value(&"stick_sensitivity")
	return value.limit_length(1.0)


func _resolve(event: InputEvent, action: StringName) -> StringName:
	if InputRemapper.is_pad_event(event) and InputPrompts.CHORDS.has(action) \
			and Input.is_action_pressed(&"aim"):
		return InputPrompts.CHORDS[action]
	# The keyboard and the touch screen have an interact button of their own, so there the attack button always attacks.
	if action == &"attack_light" and can_interact and InputRemapper.is_pad_event(event):
		return &"interact"
	return action


## Triggers send a stream of events while held; only the first one is a press.
func _is_new_press(event: InputEvent, action: StringName) -> bool:
	if not event.is_action(action):
		return false
	var pressed: bool = event.is_action_pressed(action)
	if not event is InputEventJoypadMotion:
		return pressed
	var was_held: bool = _axis_held.get(action, false)
	_axis_held[action] = pressed
	return pressed and not was_held

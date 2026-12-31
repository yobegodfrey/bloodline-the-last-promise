class_name PlayerInput
extends Node
## Turns raw input into player intent: movement, buffered presses and controller chords.

signal action_pressed(action: StringName)
signal interact_changed(can_interact: bool)

const BUFFERED_ACTIONS: Array[StringName] = [
	&"jump", &"dodge", &"attack_light", &"attack_heavy", &"shoot", &"switch_melee", &"switch_ranged",
	&"ghost_fury", &"reload", &"parry", &"interact", &"lock_on", &"switch_melee_back", &"blade_1", &"blade_2", &"blade_3", &"blade_4",
]

## How far a stick has to be pushed before he runs.
const RUN_PUSH: float = 0.28

## A mouse used this recently, in seconds, takes over the aim. One that lies still on the desk does not.
const MOUSE_MEMORY: float = 3.0
## Where the gun is held, above his feet, and the smallest distance at which the pointer has a direction.
const GUN_HEIGHT: float = 130.0
const CLOSEST_POINT: float = 40.0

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
## True while the pointer says where the gun points. It stays so until he lowers it.
var _aims_with_mouse: bool = false


func _physics_process(delta: float) -> void:
	for action: StringName in _buffer.keys():
		_buffer[action] -= delta
		if _buffer[action] <= 0.0:
			_buffer.erase(action)
	if InputManager.device_kind != InputManager.DeviceKind.KEYBOARD or not Input.is_action_pressed(&"aim"):
		_aims_with_mouse = false
	elif InputManager.get_mouse_age() < MOUSE_MEMORY:
		_aims_with_mouse = true


func _unhandled_input(event: InputEvent) -> void:
	for action: StringName in BUFFERED_ACTIONS:
		if _is_new_press(event, action):
			var resolved: StringName = _resolve(event, action)
			_buffer[resolved] = dodge_buffer if resolved == &"dodge" else buffer_time
			action_pressed.emit(resolved)


func get_move() -> Vector2:
	var raw: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	return _scale_stick(raw)


func get_aim() -> Vector2:
	if _aims_with_mouse:
		return _get_pointer_direction()
	var aim: Vector2 = _scale_stick(Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down"))
	if InputManager.device_kind == InputManager.DeviceKind.GAMEPAD and SettingsManager.get_value(&"invert_aim_y"):
		aim.y = -aim.y
	return aim


## From his gun to the pointer of the mouse.
func _get_pointer_direction() -> Vector2:
	var player: Player = get_parent() as Player
	var way: Vector2 = player.get_global_mouse_position() - player.global_position + Vector2(0.0, player.height + GUN_HEIGHT)
	return way.normalized() if way.length() > CLOSEST_POINT else Vector2.ZERO


## The way he runs: fully left, fully right, or not at all. There is no walking, so a stick that is only half pushed runs
## as fast as a key. A stick held mostly up or down is meant for an attack and leaves him where he is.
func get_run() -> Vector2:
	var move: Vector2 = get_move()
	if absf(move.x) < RUN_PUSH or absf(move.x) < absf(move.y) * 0.5:
		return Vector2.ZERO
	return Vector2(signf(move.x), 0.0)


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


func _scale_stick(value: Vector2) -> Vector2:
	if InputManager.device_kind == InputManager.DeviceKind.GAMEPAD:
		value *= SettingsManager.get_value(&"stick_sensitivity")
	return value.limit_length(1.0)


func _resolve(event: InputEvent, action: StringName) -> StringName:
	if InputRemapper.is_pad_event(event) and InputPrompts.CHORDS.has(action) and Input.is_action_pressed(&"aim"):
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

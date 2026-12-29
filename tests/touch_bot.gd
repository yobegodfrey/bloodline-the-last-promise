class_name TouchBot
extends LevelBot
## Plays with fingers only: one on the stick, others on the round buttons, and taps for the story.

const BUTTONS: Dictionary = {
	KEY_J: &"attack_light", KEY_K: &"attack_heavy", KEY_L: &"dodge", KEY_SPACE: &"jump", KEY_E: &"attack_light", KEY_F: &"parry", KEY_Q: &"ghost_fury",
	KEY_I: &"shoot", KEY_1: &"switch_melee", KEY_2: &"switch_ranged",
}
const DIRECTIONS: Dictionary = {KEY_A: Vector2.LEFT, KEY_D: Vector2.RIGHT, KEY_W: Vector2.UP, KEY_S: Vector2.DOWN}
const STORY_FINGER: int = 9

var _stick: Vector2 = Vector2.ZERO


func _hold(key: Key, pressed: bool) -> void:
	if _held.get(key, false) == pressed:
		return
	_held[key] = pressed
	if DIRECTIONS.has(key) or key == KEY_SHIFT:
		_update_stick()
	elif key == KEY_ENTER:
		_touch(STORY_FINGER, level.get_viewport_rect().size * Vector2(0.5, 0.45), pressed)
	elif BUTTONS.has(key):
		for i: int in level.touch.buttons.size():
			if level.touch.buttons[i].action == BUTTONS[key]:
				_touch(i + 1, level.touch.buttons[i].position, pressed)


func _update_stick() -> void:
	var way: Vector2 = Vector2.ZERO
	for key: Key in DIRECTIONS:
		if _held.get(key, false):
			way += DIRECTIONS[key]
	way = way.limit_length(1.0) * (1.0 if _held.get(KEY_SHIFT, false) else 0.85)
	if way.is_equal_approx(_stick):
		return
	var rest: Vector2 = level.touch.joystick.rest_position
	if _stick == Vector2.ZERO:
		_touch(0, rest, true)
	_stick = way
	if way == Vector2.ZERO:
		_touch(0, rest, false)
		return
	var event: InputEventScreenDrag = InputEventScreenDrag.new()
	event.index = 0
	event.position = get_viewport().get_screen_transform() * (rest + way * level.touch.joystick.radius)
	Input.parse_input_event(event)


func _touch(finger: int, point: Vector2, pressed: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = finger
	event.position = get_viewport().get_screen_transform() * point
	event.pressed = pressed
	Input.parse_input_event(event)

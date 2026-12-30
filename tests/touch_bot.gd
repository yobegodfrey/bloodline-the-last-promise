class_name TouchBot
extends LevelBot
## Plays with fingers only: one on the stick, others on the round buttons, and taps for the story.

const BUTTONS: Dictionary = {
	KEY_J: &"attack_light", KEY_K: &"attack_heavy", KEY_L: &"dodge", KEY_SPACE: &"jump", KEY_E: &"interact", KEY_F: &"parry", KEY_Q: &"ghost_fury",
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
				_touch(i + 1, level.touch.buttons[i].home, pressed)


func _update_stick() -> void:
	var way: Vector2 = Vector2.ZERO
	for key: Key in DIRECTIONS:
		if _held.get(key, false):
			way += DIRECTIONS[key]
	way = way.limit_length(1.0) * (1.0 if _held.get(KEY_SHIFT, false) else 0.85)
	if way.is_equal_approx(_stick):
		return
	if level.touch.uses_arrows:
		_update_arrow(way)
		return
	var rest: Vector2 = level.touch.joystick.home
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


## With arrows: a thumb on one of them, slid up or down where the stick would be pushed that way.
func _update_arrow(way: Vector2) -> void:
	var is_same: bool = _stick != Vector2.ZERO and signf(way.x) == signf(_stick.x)
	var last: TouchArrow = level.touch.arrows[1] if _get_side(_stick) > 0.0 else level.touch.arrows[0]
	var arrow: TouchArrow = level.touch.arrows[1] if _get_side(way) > 0.0 else level.touch.arrows[0]
	if _stick != Vector2.ZERO and (way == Vector2.ZERO or not is_same):
		_touch(0, last.home, false)
	if way != Vector2.ZERO and not is_same:
		_touch(0, arrow.home, true)
	_stick = way
	if way != Vector2.ZERO:
		var event: InputEventScreenDrag = InputEventScreenDrag.new()
		event.index = 0
		event.position = get_viewport().get_screen_transform() * (arrow.home + Vector2(0.0, signf(way.y) * arrow.radius if absf(way.y) > 0.3 else 0.0))
		Input.parse_input_event(event)


func _get_side(way: Vector2) -> float:
	return way.x if way.x != 0.0 else float(level.player.facing)


func _touch(finger: int, point: Vector2, pressed: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = finger
	event.position = get_viewport().get_screen_transform() * point
	event.pressed = pressed
	Input.parse_input_event(event)

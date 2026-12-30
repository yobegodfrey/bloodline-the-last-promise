class_name TouchButton
extends TouchControl
## A round on-screen button that presses an InputMap action. Shoot can also be dragged to aim.

## Fingers are imprecise, so the touchable circle is larger than the drawn one.
const HIT_MARGIN: float = 1.15
## Dragging this far from where the finger landed turns the drag into aiming.
const AIM_DRAG: float = 45.0
const LEAVE_TIME: float = 0.16
const RING_TIME: float = 0.55

## Not there at all while it could do nothing: it takes no fingers, and is not drawn or fades away.
var is_absent: bool = false
## How far the ring has spread that announces it, from 0 to 1.
var ring: float = 1.0:
	set(value):
		ring = value
		queue_redraw()

var _entrance: Tween


func _init(button_action: StringName, text: String) -> void:
	action = button_action
	label = text


func contains(point: Vector2) -> bool:
	return not is_absent and home.distance_to(point) <= radius * HIT_MARGIN


## A second finger on the same button presses it again, so two fingers can hammer it.
func begin(finger: int, point: Vector2) -> void:
	send(action, 0.0)
	super(finger, point)
	send(action, 1.0)


func drag(finger: int, point: Vector2) -> void:
	if action == &"shoot" and fingers.has(finger):
		_set_aim(point - fingers[finger])


func end(finger: int) -> void:
	super(finger)
	if is_held():
		return
	send(action, 0.0)
	if action == &"shoot":
		_set_aim(Vector2.ZERO)


## It pops up when its moment comes. When that is over it is gone at once, or shrinks away if it leaves `softly`. Either way
## it stops taking fingers immediately, and one that still rests on it lets go of the action as usual.
func set_absent(value: bool, softly: bool = false) -> void:
	if is_absent == value:
		return
	is_absent = value
	if _entrance != null:
		_entrance.kill()
	var is_calm: bool = not is_inside_tree() or SettingsManager.get_value(&"reduced_effects")
	if value and softly and not is_calm:
		_entrance = create_tween().set_parallel()
		_entrance.tween_property(self, ^"scale", Vector2.ONE * 0.6, LEAVE_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		_entrance.tween_property(self, ^"self_modulate:a", 0.0, LEAVE_TIME)
		_entrance.chain().tween_callback(hide)
		return
	visible = not value
	scale = Vector2.ONE
	self_modulate.a = 1.0
	ring = 1.0
	if not value and not is_calm:
		scale = Vector2.ONE * 0.5
		ring = 0.0
		_entrance = create_tween().set_parallel()
		_entrance.tween_property(self, ^"scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_entrance.tween_property(self, ^"ring", 1.0, RING_TIME).set_ease(Tween.EASE_OUT)


func _set_aim(way: Vector2) -> void:
	var aim: Vector2 = way.normalized() if way.length() >= AIM_DRAG else Vector2.ZERO
	send(&"aim_left", maxf(-aim.x, 0.0))
	send(&"aim_right", maxf(aim.x, 0.0))
	send(&"aim_up", maxf(-aim.y, 0.0))
	send(&"aim_down", maxf(aim.y, 0.0))


func _paint() -> void:
	if ring < 1.0:
		ink.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * radius * (1.0 + 0.55 * ring))
		ink.draw_arc(Vector2.ZERO, 1.0, 0.0, TAU, 40, Color(1.0, 0.85, 0.4, 1.0 - ring), 0.13)
		ink.draw_set_transform(Vector2.ZERO)
	paint_disc(Color(0.12, 0.11, 0.17))
	IconArt.draw(ink, Vector2(0, -radius * 0.14), radius * 0.4, action, Color.WHITE)
	var font_size: int = maxi(int(radius * 0.27), 14)
	InkArt.text(ink, Vector2(0, radius * 0.63), label, font_size, Color.WHITE, 5, radius * 2.0)

class_name TouchButton
extends TouchControl
## A round on-screen button that presses an InputMap action. Shoot can also be dragged to aim.

## Fingers are imprecise, so the touchable circle is larger than the drawn one.
const HIT_MARGIN: float = 1.15
## Dragging this far from where the finger landed turns the drag into aiming.
const AIM_DRAG: float = 45.0

## Marks a move that is ready to use.
var is_highlighted: bool = false
## Drawn faintly while pressing it would do nothing. It still keeps its touches to itself.
var is_idle: bool = false
## Not there at all while it could do nothing: it is not drawn and takes no fingers.
var is_absent: bool = false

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


func set_highlighted(value: bool) -> void:
	is_highlighted = value
	queue_redraw()


func set_idle(value: bool) -> void:
	is_idle = value
	queue_redraw()


## It pops up when its moment comes, and is gone at once when that is over.
func set_absent(value: bool) -> void:
	if is_absent == value:
		return
	is_absent = value
	visible = not value
	if _entrance != null:
		_entrance.kill()
	scale = Vector2.ONE
	if not value and is_inside_tree() and not SettingsManager.get_value(&"reduced_effects"):
		scale = Vector2.ONE * 0.5
		_entrance = create_tween()
		_entrance.tween_property(self, ^"scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _set_aim(way: Vector2) -> void:
	var aim: Vector2 = way.normalized() if way.length() >= AIM_DRAG else Vector2.ZERO
	send(&"aim_left", maxf(-aim.x, 0.0))
	send(&"aim_right", maxf(aim.x, 0.0))
	send(&"aim_up", maxf(-aim.y, 0.0))
	send(&"aim_down", maxf(aim.y, 0.0))


func _paint() -> void:
	var fill: Color = Color(0.1, 0.45, 0.6) if is_highlighted else Color(0.12, 0.11, 0.17)
	if is_held():
		fill = Color(0.85, 0.22, 0.2)
	var rim: Color = Color(0.45, 0.9, 1.0) if is_highlighted else Color(0.97, 0.95, 0.88)
	var face: Color = Color.WHITE
	if is_idle and not is_held() and not is_highlighted:
		rim = Color(rim, 0.45)
		face = Color(1, 1, 1, 0.5)
	ink.draw_circle(Vector2(0, radius * 0.06), radius * 1.02, InkArt.INK)
	ink.draw_circle(Vector2.ZERO, radius * 0.97, rim)
	ink.draw_circle(Vector2.ZERO, radius * (0.86 if is_highlighted else 0.9), fill)
	IconArt.draw(ink, Vector2(0, -radius * 0.14), radius * 0.4, action, face)
	var font_size: int = maxi(int(radius * 0.27), 14)
	InkArt.text(ink, Vector2(0, radius * 0.63), label, font_size, face, 5, radius * 2.0)

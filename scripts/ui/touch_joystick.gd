class_name TouchJoystick
extends TouchControl
## A floating movement stick. It centres itself where the thumb lands, but only inside its own round field.

## Pushing this far makes Mabullet run, because touch has no sprint button.
const RUN_THRESHOLD: float = 0.98
## Size of the field in which a touch starts the stick, compared with the stick itself.
const FIELD: float = 1.9

## The usable part of the screen. The stick never centres itself so close to an edge that a direction is lost.
var area: Rect2 = Rect2(0, 0, 1920, 1080)
## Shows the field. For the layout editor.
var shows_field: bool = false

var _knob: Vector2 = Vector2.ZERO


func _init() -> void:
	action = TouchLayout.STICK
	label = "Stick"


func contains(point: Vector2) -> bool:
	return home.distance_to(point) <= radius * FIELD


## Only one thumb steers. A second finger in the field is ignored.
func begin(finger: int, point: Vector2) -> void:
	if is_held():
		return
	super(finger, point)
	var room: Rect2 = area.grow(-radius)
	position = point.clamp(room.position, room.end) if room.has_area() else point
	drag(finger, point)


func drag(finger: int, point: Vector2) -> void:
	if fingers.has(finger):
		_steer((point - position) / radius * SettingsManager.get_value(&"touch_stick_sensitivity"))


func end(finger: int) -> void:
	if not fingers.has(finger):
		return
	super(finger)
	_steer(Vector2.ZERO)
	position = home


func _steer(value: Vector2) -> void:
	value = value.limit_length(1.0)
	_knob = value * radius
	send(&"move_left", maxf(-value.x, 0.0))
	send(&"move_right", maxf(value.x, 0.0))
	send(&"move_up", maxf(-value.y, 0.0))
	send(&"move_down", maxf(value.y, 0.0))
	send(&"sprint", 1.0 if value.length() >= RUN_THRESHOLD else 0.0)
	queue_redraw()


func _paint() -> void:
	if shows_field:
		for i: int in 24:
			ink.draw_arc(Vector2.ZERO, radius * FIELD, TAU * i / 24.0, TAU * (i + 0.55) / 24.0, 4, Color(1.0, 0.82, 0.36, 0.8), 4.0)
	ink.draw_circle(Vector2.ZERO, radius, Color(InkArt.INK, 0.55))
	ink.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(0.97, 0.95, 0.88), 5.0)
	for i: int in 4:
		var way: Vector2 = Vector2.from_angle(i * PI * 0.5)
		var side: Vector2 = way.orthogonal() * radius * 0.1
		ink.draw_colored_polygon(PackedVector2Array([way * radius * 0.88, way * radius * 0.72 + side, way * radius * 0.72 - side]), Color(1, 1, 1, 0.55))
	# The rim lights up when he runs.
	if _knob.length() >= radius * RUN_THRESHOLD:
		ink.draw_arc(Vector2.ZERO, radius * 1.07, 0.0, TAU, 48, Color(1.0, 0.75, 0.25), 8.0)
	ink.draw_circle(_knob + Vector2(0, 5), radius * 0.47, InkArt.INK)
	ink.draw_circle(_knob, radius * 0.44, Color(0.93, 0.91, 0.86))
	ink.draw_circle(_knob - Vector2(radius, radius) * 0.1, radius * 0.24, Color(1, 1, 1, 0.5))

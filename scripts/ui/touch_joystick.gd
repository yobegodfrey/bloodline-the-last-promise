class_name TouchJoystick
extends Node2D
## A floating movement stick. It centres itself wherever the thumb lands.

## Pushing this far makes Mabullet run, because touch has no sprint button.
const RUN_THRESHOLD: float = 0.98

var ink: InkBatch = InkBatch.new()

var radius: float
var rest_position: Vector2

var _knob: Vector2 = Vector2.ZERO


func begin(point: Vector2) -> void:
	position = point
	drag(point)


func drag(point: Vector2) -> void:
	var sensitivity: float = SettingsManager.get_value(&"touch_stick_sensitivity")
	var value: Vector2 = ((point - position) / radius * sensitivity).limit_length(1.0)
	_knob = value * radius
	_set_axis(&"move_left", -value.x)
	_set_axis(&"move_right", value.x)
	_set_axis(&"move_up", -value.y)
	_set_axis(&"move_down", value.y)
	_set_axis(&"sprint", 1.0 if value.length() >= RUN_THRESHOLD else 0.0)
	queue_redraw()


func end() -> void:
	drag(position)
	position = rest_position


func _set_axis(action: StringName, strength: float) -> void:
	if strength > 0.0:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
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

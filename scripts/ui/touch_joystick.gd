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
	ink.draw_circle(Vector2.ZERO, radius, Color(0.1, 0.1, 0.14, 0.7))
	ink.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, Color.WHITE, 4.0, true)
	ink.draw_circle(_knob, radius * 0.45, Color(0.9, 0.9, 0.95))

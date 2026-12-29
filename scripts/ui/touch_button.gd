class_name TouchButton
extends Node2D
## A round on-screen button that presses an InputMap action. TouchControls sends it touches.

## Fingers are imprecise, so the touchable circle is larger than the drawn one.
const HIT_MARGIN: float = 1.15

var ink: InkBatch = InkBatch.new()

var action: StringName
var label: String
var radius: float
var is_pressed: bool = false
## Marks a special move that is ready to use.
var is_highlighted: bool = false


func _init(button_action: StringName, text: String) -> void:
	action = button_action
	label = text


func contains(point: Vector2) -> bool:
	return position.distance_to(point) <= radius * HIT_MARGIN


func set_pressed(value: bool) -> void:
	if is_pressed == value:
		return
	is_pressed = value
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = value
	Input.parse_input_event(event)
	queue_redraw()


func set_highlighted(value: bool) -> void:
	is_highlighted = value
	queue_redraw()


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var fill: Color = Color(0.1, 0.45, 0.6) if is_highlighted else Color(0.1, 0.1, 0.14)
	ink.draw_circle(Vector2.ZERO, radius, Color(0.85, 0.2, 0.2) if is_pressed else fill)
	var rim: Color = Color(0.45, 0.9, 1.0) if is_highlighted else Color.WHITE
	ink.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, rim, 9.0 if is_highlighted else 4.0, true)
	var font: Font = ThemeDB.fallback_font
	var font_size: int = int(radius * 0.42)
	var baseline: float = (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	ink.draw_string(
		font, Vector2(-radius, baseline), label, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, font_size
	)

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
	var fill: Color = Color(0.1, 0.45, 0.6) if is_highlighted else Color(0.12, 0.11, 0.17)
	if is_pressed:
		fill = Color(0.85, 0.22, 0.2)
	var rim: Color = Color(0.45, 0.9, 1.0) if is_highlighted else Color(0.97, 0.95, 0.88)
	ink.draw_circle(Vector2(0, radius * 0.06), radius * 1.02, InkArt.INK)
	ink.draw_circle(Vector2.ZERO, radius * 0.97, rim)
	ink.draw_circle(Vector2.ZERO, radius * (0.86 if is_highlighted else 0.9), fill)
	IconArt.draw(ink, Vector2(0, -radius * 0.14), radius * 0.4, action)
	var font_size: int = maxi(int(radius * 0.27), 14)
	InkArt.text(ink, Vector2(0, radius * 0.63), label, font_size, Color.WHITE, 5, radius * 2.0)

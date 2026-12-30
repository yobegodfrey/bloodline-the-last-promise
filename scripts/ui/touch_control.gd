class_name TouchControl
extends Node2D
## Base of everything a finger can hold on the screen. It knows its own fingers and what it has pressed, so lifting one
## finger never touches another control, and never lets go of a key that somebody holds on a keyboard or controller.

## Input made here carries this device number. Godot keeps the state of each device apart.
const DEVICE: int = 900

var ink: InkBatch = InkBatch.new()

var action: StringName
var label: String
var radius: float = 60.0
## Where the layout puts it.
var home: Vector2 = Vector2.ZERO
## Marks a move that is ready to use, or the control chosen in the layout editor.
var is_highlighted: bool = false
## Reacts on screen but does nothing in the game. For trying a layout.
var is_muted: bool = false

## Finger number -> where it landed.
var fingers: Dictionary = {}
## Action -> strength, for everything this control holds down now.
var _sent: Dictionary = {}


func is_held() -> bool:
	return not fingers.is_empty()


## Whether a finger that lands here belongs to this control.
func contains(point: Vector2) -> bool:
	return home.distance_to(point) <= radius


func begin(finger: int, point: Vector2) -> void:
	fingers[finger] = point
	queue_redraw()


func drag(_finger: int, _point: Vector2) -> void:
	pass


func end(finger: int) -> void:
	fingers.erase(finger)
	queue_redraw()


func set_highlighted(value: bool) -> void:
	is_highlighted = value
	queue_redraw()


func send(what: StringName, strength: float) -> void:
	if is_muted or is_equal_approx(_sent.get(what, 0.0), strength):
		return
	if strength > 0.0:
		_sent[what] = strength
	else:
		_sent.erase(what)
	var event: InputEventAction = InputEventAction.new()
	event.device = DEVICE
	event.action = what
	event.pressed = strength > 0.0
	event.strength = strength
	Input.parse_input_event(event)


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


## The round plate under every button: ink, rim and a face that turns red under a finger.
func paint_disc(fill: Color, rim: Color = Color(0.97, 0.95, 0.88)) -> void:
	if is_highlighted:
		fill = Color(0.1, 0.45, 0.6)
		rim = Color(0.45, 0.9, 1.0)
	if is_held():
		fill = Color(0.85, 0.22, 0.2)
	ink.draw_circle(Vector2(0, radius * 0.06), radius * 1.02, InkArt.INK)
	ink.draw_circle(Vector2.ZERO, radius * 0.97, rim)
	ink.draw_circle(Vector2.ZERO, radius * (0.86 if is_highlighted else 0.9), fill)


func _paint() -> void:
	pass

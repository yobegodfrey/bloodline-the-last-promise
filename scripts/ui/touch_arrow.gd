class_name TouchArrow
extends TouchControl
## One of the two buttons that move him left and right when the player prefers them to the stick. Holding it runs, as the
## stick does at its edge, so both ways of moving are equally fast. Sliding the thumb up or down on it does what pushing
## the stick up or down does: directional attacks, dropping from a platform and climbing.

## Fingers are imprecise, so the touchable circle is larger than the drawn one.
const HIT_MARGIN: float = 1.15
## Sliding this far, compared with its radius, adds up or down.
const SLIDE: float = 0.8
## Enough for everything that asks for up or down, while he keeps most of his speed.
const SLIDE_STRENGTH: float = 0.8

## The arrow for the other direction. While both are held, the one pressed last decides.
var partner: TouchArrow

## -1 up, 1 down.
var _slide: int = 0


func _init(arrow_action: StringName, text: String) -> void:
	action = arrow_action
	label = text


func contains(point: Vector2) -> bool:
	return home.distance_to(point) <= radius * HIT_MARGIN


func begin(finger: int, point: Vector2) -> void:
	super(finger, point)
	partner._drive(false)
	_drive(true)


func drag(finger: int, point: Vector2) -> void:
	if not fingers.has(finger):
		return
	var way: float = point.y - fingers[finger].y
	_set_slide(int(signf(way)) if absf(way) >= radius * SLIDE else 0)


func end(finger: int) -> void:
	super(finger)
	if is_held():
		return
	_drive(false)
	# A thumb that has waited on the other one takes over at once.
	if partner.is_held():
		partner._drive(true)


## A thumb that slides across to the other arrow turns him round without being lifted.
func wants_partner(point: Vector2) -> bool:
	return partner.contains(point) and partner.home.distance_to(point) < home.distance_to(point)


func _drive(on: bool) -> void:
	if not on:
		_set_slide(0)
	send(action, float(on))
	send(&"sprint", float(on))


func _set_slide(value: int) -> void:
	if _slide != value:
		_slide = value
		queue_redraw()
	send(&"move_up", SLIDE_STRENGTH * float(value < 0))
	send(&"move_down", SLIDE_STRENGTH * float(value > 0))


func _paint() -> void:
	paint_disc(Color(0.12, 0.11, 0.17))
	var way: float = -1.0 if action == &"move_left" else 1.0
	var face: Color = Color.WHITE
	# A heavy arrow, cut like the letters on the page.
	var shape: PackedVector2Array = [Vector2(0.6, 0.0), Vector2(0.0, -0.54), Vector2(0.03, -0.2), Vector2(-0.52, -0.17), Vector2(-0.48, 0.18), Vector2(0.02, 0.2), Vector2(-0.02, 0.54)]
	for i: int in shape.size():
		shape[i] = Vector2(shape[i].x * way, shape[i].y) * radius
	ink.draw_set_transform(Vector2(0, radius * 0.07))
	ink.draw_colored_polygon(shape, InkArt.INK)
	ink.draw_set_transform(Vector2.ZERO)
	ink.draw_colored_polygon(shape, face)
	if _slide != 0:
		var tip: Vector2 = Vector2(0.0, radius * 0.86 * _slide)
		ink.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-radius * 0.24, -radius * 0.24 * _slide), tip + Vector2(radius * 0.24, -radius * 0.24 * _slide)]), Color(1.0, 0.85, 0.4))

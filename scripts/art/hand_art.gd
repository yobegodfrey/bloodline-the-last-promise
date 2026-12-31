class_name HandArt
extends RefCounted
## Draws hands. People hold their weapon in the same hand whichever way they face, so the two directions show different
## sides of it and have configurations of their own, LEFT and RIGHT. Neither is the mirror image of the other:
##
##   facing left    the back of the hand is in front of the weapon. Fingers wrap around it. There is no thumb and no palm.
##   facing right   the hand is behind the weapon. The thumb lies against it on this side, and only fingertips curl round.
##
## Figures are drawn facing right and mirrored as a whole, so all points are written for that direction, in the weapon's
## own space: the grip is at (0, 0), +x runs along the weapon, +y is down.
##
##   bar              handles, hilts and shafts. Written for a wrist above the handle, and turned over when it is below
##   pistol           the slanted grip of a gun, with one finger at the trigger
##   ball             something round
##   under, upright   the other hand below a barrel, or around a front grip
##   aid              the other hand around the first one on a pistol
##   top              the other hand pulling a slide from above

const INK: float = 1.9
const THICK: float = 6.4

## Every finger and thumb is a line of two or three points, from the hand to the tip. `back` is the back of the hand.
const LEFT: Dictionary = {
	&"bar": {
		"back": [Vector2(-12, -6), Vector2(-8, -9.5), Vector2(6, -9), Vector2(12, -5), Vector2(12.5, 2), Vector2(-12, 3)],
		"fingers": [[Vector2(-8.6, 0.6), Vector2(-9.8, 6.6)], [Vector2(-2.5, 0.6), Vector2(-3.7, 8.4)], [Vector2(3.6, 0.6), Vector2(2.4, 9)], [Vector2(9.7, 0.6), Vector2(8.5, 8.2)]],
	},
	&"pistol": {
		"back": [Vector2(-12, -6), Vector2(-6, -10.5), Vector2(4, -10), Vector2(6, -3), Vector2(2, 14), Vector2(-9, 13), Vector2(-13, 4)],
		"fingers": [[Vector2(-3.4, 11.6), Vector2(3.6, 11.4)], [Vector2(-2, 5.8), Vector2(5.6, 5.4)], [Vector2(-0.6, 0), Vector2(7.4, -0.4)], [Vector2(0.6, -5.8), Vector2(8, -6), Vector2(13, -4.4)]],
	},
	&"ball": {
		"back": [Vector2(-9, -7), Vector2(-2, -11), Vector2(6, -9), Vector2(6, 3), Vector2(-4, 8), Vector2(-9, 5)],
		"fingers": [[Vector2(-1, 5), Vector2(6, 6)], [Vector2(1, 0), Vector2(9, 0.5)], [Vector2(2, -5), Vector2(10, -5.5)], [Vector2(1, -10), Vector2(8.5, -12)]],
	},
	&"under": {"fingers": [[Vector2(-10.4, 5.5), Vector2(-8.2, -4)], [Vector2(-4.3, 5.5), Vector2(-2.1, -6)], [Vector2(1.8, 5.5), Vector2(4, -6.6)], [Vector2(7.9, 5.5), Vector2(10.1, -5)]]},
	&"upright": {"fingers": [[Vector2(7.5, 9.5), Vector2(-5.5, 10.5)], [Vector2(7.5, 3.9), Vector2(-5.5, 4.9)], [Vector2(7.5, -1.7), Vector2(-5.5, -0.7)], [Vector2(7.5, -7.3), Vector2(-5.5, -6.3)]]},
	&"aid": {"fingers": [[Vector2(6.9, 11), Vector2(-4.1, 11.8)], [Vector2(8.3, 5.2), Vector2(-2.7, 6)], [Vector2(9.8, -0.6), Vector2(-1.2, 0.2)]]},
	&"top": {"fingers": [[Vector2(-9.8, -9), Vector2(-8.6, 3.4)], [Vector2(-3.7, -9), Vector2(-2.5, 5)], [Vector2(2.4, -9), Vector2(3.6, 5.4)], [Vector2(8.5, -9), Vector2(9.7, 4)]]},
}
const RIGHT: Dictionary = {
	&"bar": {
		"thumb": [Vector2(-8, -7.5), Vector2(-1, -4.5), Vector2(8.5, -3)],
		"fingers": [[Vector2(-7.6, 7.4), Vector2(-7.2, 4.6)], [Vector2(-1.6, 8), Vector2(-1.2, 4.6)], [Vector2(4.4, 8), Vector2(4.8, 4.6)], [Vector2(10.4, 7.4), Vector2(10.8, 4.8)]],
	},
	&"pistol": {
		"thumb": [Vector2(-10, -2), Vector2(-5, -8), Vector2(7, -9)],
		"fingers": [[Vector2(5, 12.2), Vector2(1.6, 12.4)], [Vector2(6.4, 6.4), Vector2(2.8, 6.6)], [Vector2(8, 0.6), Vector2(4.2, 0.8)], [Vector2(15, -4.2), Vector2(12.4, -3.6)]],
	},
	&"ball": {
		"thumb": [Vector2(-7, -3), Vector2(-1, -9), Vector2(6, -11)],
		"fingers": [[Vector2(10, 5), Vector2(8.6, 2.4)], [Vector2(16, 2), Vector2(13.4, 0.4)], [Vector2(20.6, -3), Vector2(17.4, -3.4)]],
	},
	&"under": {
		"thumb": [Vector2(-11, 5), Vector2(-9, -3), Vector2(-1, -8.5)],
		"fingers": [[Vector2(-3.4, 6.4), Vector2(-3, 2.6)], [Vector2(2.6, 6.8), Vector2(3, 2.4)], [Vector2(8.6, 6.4), Vector2(9, 2.6)]],
	},
	&"upright": {
		"thumb": [Vector2(-9, 0), Vector2(-5, -7), Vector2(4.5, -8.5)],
		"fingers": [[Vector2(8, 10), Vector2(4.6, 10.2)], [Vector2(8, 4.4), Vector2(4.6, 4.6)], [Vector2(8, -1.2), Vector2(4.6, -1)]],
	},
	# It stays behind the first hand, whose thumb and fingertips are what can be seen.
	&"aid": {"fingers": []},
	&"top": {
		"thumb": [Vector2(-10, -7), Vector2(-7, 0), Vector2(0, 3.5)],
		"fingers": [[Vector2(-0.6, -9), Vector2(-0.2, -5.4)], [Vector2(5.4, -9), Vector2(5.8, -5.2)], [Vector2(11.4, -8.6), Vector2(11.8, -5.4)]],
	},
}
const EMPTY: Array[StringName] = [&"fist", &"open", &"splayed"]

## The hand itself, from the wrist toward the knuckles.
const BACK: Array[Vector2] = [
	Vector2(-9, -6.5), Vector2(-2, -9), Vector2(6, -9.5), Vector2(10.5, -6), Vector2(11, 4), Vector2(7, 9), Vector2(-2, 8.5), Vector2(-9, 6.5),
]


## What a grip looks like from the side that is seen.
static func get_config(hold: StringName, is_left: bool) -> Dictionary:
	return (LEFT if is_left else RIGHT).get(hold, {})


## The hand without its fingers. It has to be drawn before the weapon for somebody who faces right.
static func draw_hand(canvas: InkBatch, base: Transform2D, look: FigureLook, at: Vector2, way: float, is_far: bool, flash: float) -> void:
	var is_up: bool = sin(way) < 0.0
	_part(canvas, base * Transform2D(way, at), look, [&"back", is_far, is_up], flash, func() -> void: _back(canvas, look, is_far, is_up, flash))


## Everything in front of the weapon. `way` is the angle of the forearm and `turn` that of the weapon.
static func draw(
	canvas: InkBatch, base: Transform2D, look: FigureLook, at: Vector2, way: float, hold: StringName, turn: float, is_far: bool, is_left: bool, flash: float
) -> void:
	if hold in EMPTY:
		var is_up: bool = sin(way) < 0.0
		_part(canvas, base * Transform2D(way, at), look, [hold, is_far, is_up, is_left], flash, func() -> void: _empty(canvas, look, hold, is_far, is_up, is_left, flash))
		return
	# Fingers close on the side away from the wrist.
	var is_over: bool = hold == &"bar" and sin(way - turn) < -0.4
	_part(canvas, base * Transform2D(turn, at), look, [hold, is_far, is_left, is_over], flash, func() -> void: _grip(canvas, look, get_config(hold, is_left), is_far, is_over, flash))


static func _part(canvas: InkBatch, place: Transform2D, look: FigureLook, part: Array, flash: float, painter: Callable) -> void:
	var key: int = hash([&"hand", part, look.get_instance_id(), flash, FigureArt.faces_left])
	if not canvas.reuse(key, place):
		canvas.stamp(key, place, painter)


static func _get_color(look: FigureLook, is_far: bool, flash: float) -> Color:
	var color: Color = look.gloves if FigureLook.has_color(look.gloves) else look.skin
	return FigureArt.lit(color.darkened(0.2) if is_far else color, flash)


static func _get_size(look: FigureLook) -> float:
	return lerpf(1.0, look.bulk, 0.7) * (0.88 if look.soft else 1.0)


static func _back(canvas: InkBatch, look: FigureLook, is_far: bool, is_up: bool, flash: float) -> void:
	var s: float = _get_size(look)
	FigureArt.solid(canvas, FigureArt.scaled(BACK, s, s), _get_color(look, is_far, flash), Vector2(0, -5.5 if is_up else 5.5), 2.6)
	if FigureLook.has_color(look.gloves):
		# The hem of the glove.
		canvas.draw_line(Vector2(-7, -7) * s, Vector2(-7, 7) * s, InkArt.INK, 2.2)


static func _grip(canvas: InkBatch, look: FigureLook, config: Dictionary, is_far: bool, is_over: bool, flash: float) -> void:
	var s: float = _get_size(look)
	var place: Transform2D = Transform2D(0.0, Vector2(s, -s if is_over else s), 0.0, Vector2.ZERO)
	var color: Color = _get_color(look, is_far, flash)
	var has_thumb: bool = config.has("thumb")
	# Thumb and fingertips catch the light, so they stand out from the weapon at the size of the game.
	var dark: Vector2 = Vector2(1.8, 4.4) if has_thumb else Vector2(1.4, 2.0)
	var has_nails: bool = has_thumb and not FigureLook.has_color(look.gloves)
	if config.has("back"):
		FigureArt.solid(canvas, place * PackedVector2Array(config.back), color, Vector2(-1.5, 3.0), INK, 0.3)
	for line: Array in config.get("fingers", []):
		_digit(canvas, place * PackedVector2Array(line), THICK * s, color.lightened(0.06) if has_thumb else color, dark, has_nails)
	if config.has("thumb"):
		_digit(canvas, place * PackedVector2Array(config.thumb), 7.4 * s, color.lightened(0.13), dark, has_nails)


static func _empty(canvas: InkBatch, look: FigureLook, hold: StringName, is_far: bool, is_up: bool, is_left: bool, flash: float) -> void:
	var s: float = _get_size(look)
	var color: Color = _get_color(look, is_far, flash)
	var dark: Vector2 = Vector2(0, -2.2 if is_up else 2.2)
	if hold == &"fist":
		# Knuckles in front. From the palm side the fingertips are folded in, with the thumb across them.
		var is_palm: bool = is_far and not is_left
		for i: int in 4:
			var y: float = (3 - i) * 5.0 - 7.4
			var long: float = [1.0, 2.4, 2.6, 1.6][3 - i]
			_finger(canvas, Vector2(3.0 if is_palm else 7.5, y) * s, Vector2(9.5 + long, y * 0.94) * s, THICK * s, color, dark)
		if is_palm:
			_finger(canvas, Vector2(-1, -7.5) * s, Vector2(7.5, -1.5) * s, 6.6 * s, color.lightened(0.05), dark)
		elif not is_left:
			_finger(canvas, Vector2(1, -9) * s, Vector2(9.5, -10) * s, 5.4 * s, color, dark)
		return
	var spread: float = 1.7 if hold == &"splayed" else 1.0
	if not is_left:
		_finger(canvas, Vector2(-2, -7) * s, Vector2(8.5, -12.5 - 3.0 * (spread - 1.0)) * s, 6.0 * s, color, dark)
	for i: int in 4:
		var y: float = (3 - i) * 4.7 - 6.6
		var middle: Vector2 = Vector2(14, y * lerpf(1.0, spread, 0.5) + 0.6)
		var tip: Vector2 = Vector2([22.0, 26.0, 25.0, 20.5][3 - i], y * spread + (2.6 if spread == 1.0 else 0.0))
		_bent(canvas, Vector2(7, y) * s, middle * s, tip * s, 5.8 * s, color, dark)


## One finger or thumb along a line, with a nail at its end when the tip is turned this way.
static func _digit(canvas: InkBatch, line: PackedVector2Array, width: float, color: Color, dark: Vector2, has_nail: bool) -> void:
	if line.size() > 2:
		_bent(canvas, line[0], line[1], line[2], width, color, dark)
	else:
		_finger(canvas, line[0], line[1], width, color, dark)
	if has_nail:
		var way: Vector2 = (line[-1] - line[-2]).normalized()
		canvas.draw_line(line[-1] - way * width * 0.05, line[-1] + way * width * 0.3, color.lerp(Color(1.0, 0.9, 0.8), 0.5), width * 0.42)


static func _finger(canvas: InkBatch, from: Vector2, to: Vector2, width: float, color: Color, dark: Vector2) -> void:
	FigureArt.solid(canvas, _capsule(from, to, width), color, dark, INK, 0.3)


## A finger with a joint in the middle.
static func _bent(canvas: InkBatch, from: Vector2, joint: Vector2, to: Vector2, width: float, color: Color, dark: Vector2) -> void:
	var merged: Array[PackedVector2Array] = Geometry2D.merge_polygons(_capsule(from, joint, width), _capsule(joint, to, width * 0.94))
	FigureArt.solid(canvas, merged[0], color, dark, INK, 0.3)


static func _capsule(from: Vector2, to: Vector2, width: float) -> PackedVector2Array:
	var points: PackedVector2Array = []
	var turn: float = (to - from).angle()
	for i: int in 5:
		points.append(from + Vector2.from_angle(turn + PI * 0.5 + PI * i / 4.0) * width * 0.5)
	for i: int in 5:
		points.append(to + Vector2.from_angle(turn - PI * 0.5 + PI * i / 4.0) * width * 0.5)
	return points

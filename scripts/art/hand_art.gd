class_name HandArt
extends RefCounted
## Draws hands: a back or palm that follows the forearm, and fingers that close around whatever is held.
##
## The near hand is seen from its back, the far one from its palm. Kinds of grip:
##   fist, open       empty hands
##   bar              handles, hilts and shafts: four fingers across
##   pistol           three fingers around a grip and one along the trigger
##   palm             only the hand; its fingers are drawn later, in front of the weapon
##   ball             fingers over something round
##   under, upright   the supporting hand below a barrel, or around a front grip
##   top              the same hand pulling a slide from above

const INK: float = 1.9
const THICK: float = 6.4

## The back of the hand, from the wrist toward the knuckles.
const BACK: Array[Vector2] = [
	Vector2(-9, -6.5), Vector2(-2, -9), Vector2(6, -9.5), Vector2(10.5, -6), Vector2(11, 4), Vector2(7, 9), Vector2(-2, 8.5), Vector2(-9, 6.5),
]


## `way` is the angle of the forearm and `turn` that of the weapon.
static func draw(
	canvas: InkBatch, base: Transform2D, look: FigureLook, at: Vector2, way: float, hold: StringName, turn: float, is_far: bool, flash: float
) -> void:
	var is_up: bool = sin(way) < 0.0
	_part(canvas, base * Transform2D(way, at), look, [&"back", is_far, is_up], flash, func() -> void: _back(canvas, look, is_far, is_up, flash))
	match hold:
		&"palm":
			pass
		&"fist", &"open", &"splayed":
			_part(canvas, base * Transform2D(way, at), look, [hold, is_far, is_up], flash, func() -> void: _empty(canvas, look, hold, is_far, is_up, flash))
		_:
			# Fingers close on the side away from the wrist.
			var side: int = roundi(sin(way - turn) * 1.3)
			_part(canvas, base * Transform2D(turn, at), look, [hold, is_far, side], flash, func() -> void: _closed(canvas, look, hold, is_far, side, flash))


## Fingers of the supporting hand, which show in front of the weapon.
static func draw_support(canvas: InkBatch, base: Transform2D, look: FigureLook, at: Vector2, over: StringName, turn: float, flash: float) -> void:
	_part(canvas, base * Transform2D(turn, at), look, [&"over", over], flash, func() -> void: _over(canvas, look, over, flash))


static func _part(canvas: InkBatch, place: Transform2D, look: FigureLook, part: Array, flash: float, painter: Callable) -> void:
	var key: int = hash([&"hand", part, look.get_instance_id(), flash])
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


static func _empty(canvas: InkBatch, look: FigureLook, hold: StringName, is_far: bool, is_up: bool, flash: float) -> void:
	var s: float = _get_size(look)
	var color: Color = _get_color(look, is_far, flash)
	var dark: Vector2 = Vector2(0, -2.2 if is_up else 2.2)
	if hold == &"fist":
		# Knuckles in front. From the palm side the fingertips are folded in, with the thumb across them.
		for i: int in 4:
			var y: float = (3 - i) * 5.0 - 7.4
			var long: float = [1.0, 2.4, 2.6, 1.6][3 - i]
			_finger(canvas, Vector2(3.0 if is_far else 7.5, y) * s, Vector2(9.5 + long, y * 0.94) * s, THICK * s, color, dark)
		if is_far:
			_finger(canvas, Vector2(-1, -7.5) * s, Vector2(7.5, -1.5) * s, 6.6 * s, color.lightened(0.05), dark)
		else:
			_finger(canvas, Vector2(1, -9) * s, Vector2(9.5, -10) * s, 5.4 * s, color, dark)
		return
	var spread: float = 1.7 if hold == &"splayed" else 1.0
	_finger(canvas, Vector2(-2, -7) * s, Vector2(8.5, -12.5 - 3.0 * (spread - 1.0)) * s, 6.0 * s, color, dark)
	for i: int in 4:
		var y: float = (3 - i) * 4.7 - 6.6
		var middle: Vector2 = Vector2(14, y * lerpf(1.0, spread, 0.5) + 0.6)
		var tip: Vector2 = Vector2([22.0, 26.0, 25.0, 20.5][3 - i], y * spread + (2.6 if spread == 1.0 else 0.0))
		_bent(canvas, Vector2(7, y) * s, middle * s, tip * s, 5.8 * s, color, dark)


static func _closed(canvas: InkBatch, look: FigureLook, hold: StringName, is_far: bool, side: int, flash: float) -> void:
	var s: float = _get_size(look)
	var color: Color = _get_color(look, is_far, flash)
	var dark: Vector2 = Vector2(0.6, 2.4)
	match hold:
		&"pistol":
			# Along the slanted grip, little finger first.
			for i: int in 3:
				var y: float = 11.6 - i * 5.7
				_finger(canvas, Vector2(-6.5 - y * 0.3, y) * s, Vector2(7.0 - y * 0.28, y - 0.8) * s, THICK * s, color, dark)
			_bent(canvas, Vector2(-3, -5) * s, Vector2(8, -6) * s, Vector2(14.5, -3.2) * s, 5.6 * s, color, dark)
			# The web between thumb and finger sits high behind the grip.
			FigureArt.solid(canvas, _capsule(Vector2(-8.5, -7) * s, Vector2(-6, 7) * s, 8.0 * s), color, Vector2(-2, 2), 0.0, 0.0)
		&"ball":
			for i: int in 4:
				var turn: float = -1.7 + i * 0.62
				var root: Vector2 = Vector2(7, 0) + Vector2.from_angle(turn - 0.5) * 11.0
				_bent(canvas, Vector2(2, -6 + i * 3.6) * s, root * s, (Vector2(7, 0) + Vector2.from_angle(turn) * 9.0) * s, 5.8 * s, color, dark)
		_:
			# The back of the hand lies over the handle, and the fingers close below it.
			var up: float = -1.0 if side < 0 else 1.0
			FigureArt.solid(canvas, Transform2D(0.0, Vector2(s, s * up), 0.0, Vector2.ZERO) * PackedVector2Array([
				Vector2(-12, -6), Vector2(-8, -9.5), Vector2(6, -9), Vector2(12, -5), Vector2(12.5, 2), Vector2(-12, 3),
			]), color, Vector2(-1.5, 3.0), INK, 0.3)
			for i: int in 4:
				var x: float = -9.2 + i * 6.1
				var long: float = [6.6, 8.4, 9.0, 8.2][i]
				_finger(canvas, Vector2(x + 0.6, 0.6 * up) * s, Vector2(x - 0.6, long * up) * s, 6.2 * s, color, Vector2(1.6, 1.8))


static func _over(canvas: InkBatch, look: FigureLook, over: StringName, flash: float) -> void:
	var s: float = _get_size(look)
	var color: Color = _get_color(look, true, flash).lightened(0.05)
	var dark: Vector2 = Vector2(1.4, 1.8)
	match over:
		&"pistol":
			# Around the fingers that are already there.
			for i: int in 3:
				var y: float = 10.4 - i * 5.8
				_finger(canvas, Vector2(9.5 - y * 0.25, y + 0.6) * s, Vector2(-1.5 - y * 0.25, y + 1.4) * s, 6.0 * s, color, dark)
		&"top":
			for i: int in 4:
				var x: float = -9.2 + i * 6.1
				_finger(canvas, Vector2(x - 0.6, -9.0) * s, Vector2(x + 0.6, [3.4, 5.0, 5.4, 4.0][i]) * s, THICK * s, color, dark)
		&"upright":
			for i: int in 4:
				var y: float = 9.5 - i * 5.6
				_finger(canvas, Vector2(7.5, y) * s, Vector2(-5.5, y + 1.0) * s, 5.8 * s, color, dark)
		&"under":
			for i: int in 4:
				var x: float = -9.4 + i * 6.1
				var high: float = [-6.0, -8.2, -8.8, -7.2][i]
				_finger(canvas, Vector2(x - 1.0, 5.5) * s, Vector2(x + 1.2, high) * s, THICK * s, color, dark)
				# Nails.
				if not FigureLook.has_color(look.gloves):
					canvas.draw_line(Vector2(x + 1.1, high + 0.6) * s, Vector2(x + 1.3, high - 1.4) * s, color.lerp(Color(1.0, 0.9, 0.8), 0.45), 2.6 * s)
		_:
			for i: int in 4:
				var x: float = -9.2 + i * 6.1
				_finger(canvas, Vector2(x - 0.6, 7.6) * s, Vector2(x + 0.8, [-0.6, -2.0, -2.6, -1.4][i]) * s, THICK * s, color, dark)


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

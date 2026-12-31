class_name WeaponArt
extends RefCounted
## Draws a weapon held at the origin of `place`, pointing along +x. Firearms are in GunArt, and where hands go is in WeaponGrip.

const STEEL: Color = Color(0.82, 0.87, 0.95)
const WOOD: Color = Color(0.5, 0.32, 0.2)
const BONE: Color = Color(0.92, 0.87, 0.75)

static var _bounds: Dictionary = {}


## `action` is how far a slide or pump has gone back, and a gun that is not loaded shows no magazine.
static func draw(canvas: InkBatch, place: Transform2D, id: StringName, action: float = 0.0, is_loaded: bool = true) -> void:
	# Few steps, so that stored drawings can be reused.
	action = snappedf(action, 0.25)
	var key: int = hash(["weapon", id, action, is_loaded])
	if not canvas.reuse(key, place):
		# Steel has its own light, whoever holds it.
		var before: bool = FigureArt.faces_left
		FigureArt.faces_left = false
		canvas.stamp(key, place, func() -> void: _paint(canvas, id, action, is_loaded))
		FigureArt.faces_left = before


## The box a weapon fills in its own space, for pictures that show it as large as possible.
static func get_bounds(id: StringName) -> Rect2:
	if not _bounds.has(id):
		var ink: InkBatch = InkBatch.new()
		draw(ink, Transform2D.IDENTITY, id)
		_bounds[id] = ink.get_bounds()
	return _bounds[id]


## Where to draw a weapon turned by `turn`, so that it fills a box and has its middle in the middle.
static func fit(id: StringName, box: Rect2, turn: float) -> Transform2D:
	var own: Rect2 = get_bounds(id)
	var turned: Rect2 = Transform2D(turn, Vector2.ZERO) * own
	var large: float = minf(box.size.x / turned.size.x, box.size.y / turned.size.y)
	return Transform2D(turn, Vector2(large, large), 0.0, box.get_center() - turned.get_center() * large)


static func _paint(canvas: InkBatch, id: StringName, action: float, is_loaded: bool) -> void:
	GunArt.paint(canvas, id, action, is_loaded)
	match id:
		&"katana":
			InkArt.shape(canvas, PackedVector2Array([
				Vector2(16, -4), Vector2(80, -8), Vector2(128, -17), Vector2(138, -20), Vector2(130, -9), Vector2(80, 0), Vector2(16, 4),
			]), STEEL, 3.0)
			canvas.draw_line(Vector2(20, -1), Vector2(126, -13), Color.WHITE, 2.0)
			_bar(canvas, -34, 14, 5.0, Color(0.6, 0.12, 0.14))
			for i: int in 5:
				canvas.draw_colored_polygon(PackedVector2Array([Vector2(-30 + i * 9, -3.5), Vector2(-27 + i * 9, 0), Vector2(-30 + i * 9, 3.5), Vector2(-33 + i * 9, 0)]), BONE)
			InkArt.box(canvas, Rect2(-38, -6, 5, 12), Color(0.85, 0.68, 0.3), 2.5)
			InkArt.box(canvas, Rect2(12, -10, 6, 20), Color(0.85, 0.68, 0.3), 2.5)
		&"axe":
			_bar(canvas, -30, 98, 5.0, WOOD)
			for i: int in 3:
				canvas.draw_line(Vector2(16 + i * 24, -3), Vector2(30 + i * 24, -1), WOOD.darkened(0.35), 1.8)
			# A bearded head, bright only along its edge.
			FigureArt.solid(canvas, PackedVector2Array([
				Vector2(76, 9), Vector2(74, -10), Vector2(60, -34), Vector2(78, -45), Vector2(100, -47), Vector2(119, -38), Vector2(106, -14), Vector2(105, 9),
			]), Color(0.42, 0.45, 0.53), Vector2(5, 7), 3.2)
			FigureArt.solid(canvas, PackedVector2Array([Vector2(60, -34), Vector2(78, -45), Vector2(100, -47), Vector2(119, -38), Vector2(114, -31), Vector2(99, -38), Vector2(80, -36), Vector2(66, -27)]), STEEL, Vector2.ZERO, 2.2)
			InkArt.box(canvas, Rect2(80, -6, 20, 12), Color(0.62, 0.46, 0.25), 2.2)
		&"knives", &"knife":
			InkArt.shape(canvas, PackedVector2Array([Vector2(8, -6), Vector2(44, -7), Vector2(58, 0), Vector2(8, 5)]), STEEL, 3.0)
			_bar(canvas, -15, 10, 5.0, Color(0.2, 0.35, 0.3))
			InkArt.box(canvas, Rect2(9, -8, 4, 15), Color(0.7, 0.6, 0.35), 2.2)
			canvas.draw_circle(Vector2(-15, 0), 4.5, Color(0.7, 0.6, 0.35))
		&"fists":
			# Only for icons: in the game these are his hands. A wrapped fist from the side.
			FigureArt.solid(canvas, PackedVector2Array([Vector2(-34, -13), Vector2(-4, -15), Vector2(-4, 15), Vector2(-34, 13)]), Color(0.8, 0.74, 0.62), Vector2(0, 8), 3.0)
			for i: int in 4:
				canvas.draw_line(Vector2(-30 + i * 8, -13), Vector2(-34 + i * 8, 13), InkArt.INK, 2.0)
			FigureArt.solid(canvas, PackedVector2Array([Vector2(-6, -17), Vector2(16, -20), Vector2(27, -14), Vector2(29, 12), Vector2(18, 19), Vector2(-5, 17)]), Color(0.45, 0.29, 0.2), Vector2(-3, 8), 3.2)
			for i: int in 3:
				canvas.draw_line(Vector2(15, -9 + i * 8), Vector2(28, -8 + i * 8), InkArt.INK, 2.4)
			FigureArt.solid(canvas, PackedVector2Array([Vector2(-2, -6), Vector2(13, -9), Vector2(17, -2), Vector2(11, 4), Vector2(-2, 3)]), Color(0.52, 0.34, 0.24), Vector2(0, 4), 2.4)
		&"pipe":
			_bar(canvas, -14, 82, 5.0, Color(0.55, 0.57, 0.62))
			_bar(canvas, 72, 86, 8.0, Color(0.45, 0.47, 0.52))
		&"machete":
			InkArt.shape(canvas, PackedVector2Array([Vector2(12, -7), Vector2(80, -15), Vector2(98, -4), Vector2(84, 5), Vector2(12, 5)]), STEEL, 3.0)
			_bar(canvas, -12, 13, 5.0, WOOD)
		&"cleaver":
			InkArt.shape(canvas, PackedVector2Array([Vector2(12, -10), Vector2(78, -14), Vector2(80, 22), Vector2(20, 22), Vector2(12, 6)]), STEEL, 3.5)
			canvas.draw_circle(Vector2(68, -4), 4.0, InkArt.INK)
			_bar(canvas, -14, 13, 5.5, WOOD)
		&"hook":
			_bar(canvas, -14, 58, 5.0, Color(0.5, 0.52, 0.58))
			canvas.draw_arc(Vector2(62, 12), 20.0, -PI * 0.6, PI * 0.75, 12, InkArt.INK, 14.0)
			canvas.draw_arc(Vector2(62, 12), 20.0, -PI * 0.6, PI * 0.75, 12, STEEL, 7.0)
		&"sledge":
			_bar(canvas, -30, 96, 5.5, WOOD)
			InkArt.box(canvas, Rect2(84, -26, 34, 52), Color(0.42, 0.44, 0.5), 4.0)
			canvas.draw_rect(Rect2(86, -24, 9, 48), Color(0.62, 0.65, 0.72))
		&"twin_sticks":
			_bar(canvas, -10, 58, 4.5, Color(0.72, 0.3, 0.2))
			_bar(canvas, 44, 58, 6.0, Color(0.9, 0.8, 0.5))
		&"baton":
			_bar(canvas, -14, 72, 4.5, Color(0.16, 0.17, 0.22))
			canvas.draw_circle(Vector2(72, 0), 7.0, Color(0.5, 0.8, 1.0))
		&"cane":
			_bar(canvas, -16, 14, 5.0, Color(0.85, 0.68, 0.3))
			InkArt.shape(canvas, PackedVector2Array([Vector2(14, -3), Vector2(120, -2), Vector2(134, 0), Vector2(120, 3), Vector2(14, 3)]), STEEL, 2.5)
		&"charge":
			canvas.draw_circle(Vector2(9, -7), 14.0, InkArt.INK)
			canvas.draw_circle(Vector2(9, -7), 11.0, Color(0.4, 0.46, 0.34))
			canvas.draw_circle(Vector2(6, -11), 4.0, Color(0.56, 0.62, 0.48))
			InkArt.box(canvas, Rect2(5, -25, 9, 6), Color(0.7, 0.72, 0.76), 2.0)
			canvas.draw_arc(Vector2(19, -23), 4.0, 0.0, TAU, 10, Color(0.9, 0.75, 0.3), 2.4)
		&"chain":
			for i: int in 7:
				canvas.draw_arc(Vector2(12 + i * 13, sin(i * 0.9) * 5.0), 7.5, 0.0, TAU, 10, InkArt.INK, 6.0)
				canvas.draw_arc(Vector2(12 + i * 13, sin(i * 0.9) * 5.0), 7.5, 0.0, TAU, 10, Color(0.75, 0.77, 0.82), 3.0)


static func _bar(canvas: InkBatch, from: float, to: float, half: float, color: Color) -> void:
	InkArt.box(canvas, Rect2(from, -half, to - from, half * 2.0), color, 3.0)

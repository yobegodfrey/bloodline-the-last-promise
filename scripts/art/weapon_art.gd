class_name WeaponArt
extends RefCounted
## Draws a weapon held at the origin of `place`, pointing along +x.

const STEEL: Color = Color(0.82, 0.87, 0.95)
const WOOD: Color = Color(0.5, 0.32, 0.2)
const GUNMETAL: Color = Color(0.33, 0.36, 0.42)


static func draw(canvas: InkBatch, place: Transform2D, id: StringName) -> void:
	var key: int = hash(["weapon", id])
	if not canvas.reuse(key, place):
		canvas.stamp(key, place, func() -> void: _paint(canvas, id))


static func _paint(canvas: InkBatch, id: StringName) -> void:
	match id:
		&"katana":
			InkArt.shape(canvas, PackedVector2Array([
				Vector2(16, -4), Vector2(80, -8), Vector2(128, -17), Vector2(138, -20), Vector2(130, -9), Vector2(80, 0), Vector2(16, 4),
			]), STEEL, 3.0)
			canvas.draw_line(Vector2(20, -1), Vector2(126, -13), Color.WHITE, 2.0)
			_bar(canvas, -20, 14, 5.0, Color(0.6, 0.12, 0.14))
			InkArt.box(canvas, Rect2(12, -10, 6, 20), Color(0.85, 0.68, 0.3), 2.5)
		&"axe":
			_bar(canvas, -26, 98, 5.0, WOOD)
			InkArt.shape(canvas, PackedVector2Array([
				Vector2(74, -8), Vector2(66, -36), Vector2(92, -46), Vector2(114, -34), Vector2(104, -8), Vector2(104, 6), Vector2(76, 6),
			]), Color(0.7, 0.42, 0.36), 3.5)
			canvas.draw_line(Vector2(68, -37), Vector2(113, -36), STEEL, 6.0)
		&"knives", &"knife":
			InkArt.shape(canvas, PackedVector2Array([Vector2(8, -6), Vector2(44, -7), Vector2(58, 0), Vector2(8, 5)]), STEEL, 3.0)
			_bar(canvas, -12, 9, 4.5, Color(0.2, 0.35, 0.3))
		&"pistol":
			InkArt.shape(canvas, PackedVector2Array([Vector2(-6, -12), Vector2(36, -12), Vector2(36, 0), Vector2(8, 1), Vector2(4, 14), Vector2(-9, 12)]), GUNMETAL, 3.0)
			canvas.draw_line(Vector2(0, -8), Vector2(32, -8), GUNMETAL.lightened(0.35), 2.0)
		&"rifle":
			InkArt.shape(canvas, PackedVector2Array([
				Vector2(-44, -8), Vector2(-14, -13), Vector2(54, -12), Vector2(54, -8), Vector2(86, -8), Vector2(86, -3), Vector2(50, 0),
				Vector2(34, 1), Vector2(40, 20), Vector2(26, 21), Vector2(18, 2), Vector2(2, 12), Vector2(-6, 2), Vector2(-42, 9),
			]), Color(0.36, 0.42, 0.34), 3.0)
			InkArt.box(canvas, Rect2(4, -19, 26, 6), GUNMETAL, 2.0)
		&"shotgun":
			InkArt.shape(canvas, PackedVector2Array([Vector2(-44, -4), Vector2(-8, -10), Vector2(20, -9), Vector2(20, 2), Vector2(-4, 5), Vector2(-40, 14)]), WOOD, 3.0)
			InkArt.box(canvas, Rect2(16, -11, 72, 7), GUNMETAL, 2.5)
			InkArt.box(canvas, Rect2(34, -4, 34, 9), WOOD.lightened(0.1), 2.5)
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
			canvas.draw_circle(Vector2(6, 0), 12.0, InkArt.INK)
			canvas.draw_circle(Vector2(6, 0), 9.0, Color(0.4, 0.46, 0.34))
		&"chain":
			for i: int in 7:
				canvas.draw_arc(Vector2(12 + i * 13, sin(i * 0.9) * 5.0), 7.5, 0.0, TAU, 10, InkArt.INK, 6.0)
				canvas.draw_arc(Vector2(12 + i * 13, sin(i * 0.9) * 5.0), 7.5, 0.0, TAU, 10, Color(0.75, 0.77, 0.82), 3.0)


static func _bar(canvas: InkBatch, from: float, to: float, half: float, color: Color) -> void:
	InkArt.box(canvas, Rect2(from, -half, to - from, half * 2.0), color, 3.0)

class_name ObjectArt
extends RefCounted
## Loose things, hanging things and machines that can be used against people. A thin golden edge and a mark overhead
## set them apart from scenery.

const EDGE: Color = Color(1.0, 0.82, 0.3)
const COLORS: Dictionary = {&"box": Color(0.68, 0.46, 0.27), &"chair": Color(0.62, 0.4, 0.25), &"drum": Color(0.36, 0.5, 0.56), &"gas": Color(0.82, 0.22, 0.15), &"bottle": Color(0.4, 0.62, 0.42), &"bin": Color(0.5, 0.55, 0.6), &"tyre": Color(0.2, 0.2, 0.25), &"trolley": Color(0.66, 0.69, 0.75)}


## Draws a thing standing on the origin of `place`.
static func paint(canvas: InkBatch, place: Transform2D, kind: StringName) -> void:
	canvas.draw_set_transform_matrix(place)
	var color: Color = COLORS.get(kind, Color.GRAY)
	match kind:
		&"box":
			canvas.draw_rect(Rect2(-37, -66, 74, 70), EDGE)
			InkArt.box(canvas, Rect2(-33, -62, 66, 62), color, 5.0)
			canvas.draw_rect(Rect2(-31, -60, 14, 58), FigureArt.deep(color))
			canvas.draw_line(Vector2(-28, -6), Vector2(28, -56), InkArt.INK, 14.0)
			canvas.draw_line(Vector2(-28, -6), Vector2(28, -56), color.lightened(0.14), 8.0)
			for y: float in [-62.0, -11.0]:
				InkArt.box(canvas, Rect2(-33, y, 66, 11), color.lightened(0.1), 3.5)
		&"chair":
			canvas.draw_rect(Rect2(-36, -56, 72, 20), EDGE)
			for x: float in [-28.0, 19.0]:
				InkArt.box(canvas, Rect2(x, -46, 9, 46), color.darkened(0.2), 3.5)
			InkArt.box(canvas, Rect2(-32, -53, 64, 13), color, 4.0)
			for x: float in [-32.0, -14.0]:
				InkArt.box(canvas, Rect2(x, -98, 8, 48), color.darkened(0.1), 3.5)
			InkArt.box(canvas, Rect2(-35, -102, 34, 12), color, 4.0)
		&"drum":
			canvas.draw_rect(Rect2(-37, -94, 74, 98), EDGE)
			InkArt.box(canvas, Rect2(-33, -90, 66, 90), color, 5.0)
			canvas.draw_rect(Rect2(-31, -88, 15, 86), FigureArt.deep(color))
			canvas.draw_rect(Rect2(14, -86, 7, 82), color.lightened(0.3))
			for y: float in [-66.0, -28.0]:
				canvas.draw_line(Vector2(-34, y), Vector2(34, y), InkArt.INK, 5.0)
		&"gas":
			InkArt.shape(canvas, PackedVector2Array([Vector2(-25, 2), Vector2(-25, -88), Vector2(-14, -104), Vector2(14, -104), Vector2(25, -88), Vector2(25, 2)]), color, 9.0)
			canvas.draw_polyline(PackedVector2Array([Vector2(-27, 3), Vector2(-27, -90), Vector2(-15, -107), Vector2(15, -107), Vector2(27, -90), Vector2(27, 3)]), EDGE, 3.0)
			canvas.draw_rect(Rect2(-22, -86, 10, 84), FigureArt.deep(color))
			InkArt.box(canvas, Rect2(-9, -118, 18, 14), Color(0.6, 0.62, 0.68), 3.5)
			# A flame says what it does.
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(1, -74), Vector2(15, -46), Vector2(9, -30), Vector2(-7, -30), Vector2(-13, -46), Vector2(-4, -54)]), InkArt.INK)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(1, -64), Vector2(9, -45), Vector2(5, -35), Vector2(-4, -35), Vector2(-7, -46)]), Color(1.0, 0.82, 0.25))
		&"bottle":
			InkArt.shape(canvas, PackedVector2Array([Vector2(-13, 2), Vector2(-13, -30), Vector2(-5, -40), Vector2(-5, -54), Vector2(5, -54), Vector2(5, -40), Vector2(13, -30), Vector2(13, 2)]), EDGE, 6.0)
			InkArt.shape(canvas, PackedVector2Array([Vector2(-10, 0), Vector2(-10, -28), Vector2(-3, -38), Vector2(-3, -52), Vector2(3, -52), Vector2(3, -38), Vector2(10, -28), Vector2(10, 0)]), color, 2.0)
			canvas.draw_rect(Rect2(-9, -22, 18, 12), Color(0.94, 0.9, 0.78))
		&"bin":
			canvas.draw_rect(Rect2(-37, -92, 74, 96), EDGE)
			InkArt.shape(canvas, PackedVector2Array([Vector2(-32, -76), Vector2(32, -76), Vector2(26, 1), Vector2(-26, 1)]), color, 5.0)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-30, -74), Vector2(-17, -74), Vector2(-14, 0), Vector2(-24, 0)]), FigureArt.deep(color))
			for x: float in [-4.0, 12.0]:
				canvas.draw_line(Vector2(x, -70), Vector2(x * 0.8, -6), Color(InkArt.INK, 0.5), 3.5)
			InkArt.box(canvas, Rect2(-36, -86, 72, 12), color.lightened(0.15), 4.0)
			InkArt.box(canvas, Rect2(-9, -93, 18, 8), color.lightened(0.15), 3.0)
		&"tyre":
			canvas.draw_circle(Vector2(0, -36), 41.0, EDGE)
			canvas.draw_circle(Vector2(0, -36), 37.0, InkArt.INK)
			canvas.draw_circle(Vector2(0, -36), 32.0, color)
			for i: int in 8:
				canvas.draw_line(Vector2(0, -36) + Vector2.from_angle(TAU * i / 8.0) * 24.0, Vector2(0, -36) + Vector2.from_angle(TAU * i / 8.0) * 33.0, InkArt.INK, 4.0)
			canvas.draw_circle(Vector2(0, -36), 18.0, InkArt.INK)
			canvas.draw_circle(Vector2(0, -36), 13.0, Color(0.5, 0.52, 0.58))
		&"trolley":
			canvas.draw_polyline(PackedVector2Array([Vector2(-60, -100), Vector2(58, -92), Vector2(46, -36), Vector2(-44, -36), Vector2(-60, -100)]), EDGE, 13.0)
			InkArt.shape(canvas, PackedVector2Array([Vector2(-56, -98), Vector2(56, -90), Vector2(44, -38), Vector2(-42, -38)]), Color(color, 0.45), 5.0)
			for i: int in 6:
				canvas.draw_line(Vector2(-44 + i * 18, -96), Vector2(-34 + i * 14, -40), color, 4.0)
			canvas.draw_line(Vector2(-52, -68), Vector2(50, -64), color, 4.0)
			canvas.draw_line(Vector2(-56, -98), Vector2(-74, -112), InkArt.INK, 8.0)
			canvas.draw_line(Vector2(-44, -20), Vector2(46, -20), InkArt.INK, 7.0)
			canvas.draw_line(Vector2(-40, -38), Vector2(-44, -18), InkArt.INK, 6.0)
			for x: float in [-40.0, 42.0]:
				canvas.draw_circle(Vector2(x, -10), 11.0, InkArt.INK)
				canvas.draw_circle(Vector2(x, -10), 5.0, Color(0.6, 0.62, 0.68))
		&"lamp":
			# A chandelier, or a heavy hall lamp.
			canvas.draw_polyline(PackedVector2Array([Vector2(-84, -58), Vector2(0, -98), Vector2(84, -58)]), InkArt.INK, 9.0)
			InkArt.shape(canvas, PackedVector2Array([Vector2(-92, -62), Vector2(92, -62), Vector2(64, -24), Vector2(-64, -24)]), Color(0.8, 0.62, 0.26), 6.0)
			for i: int in 5:
				var x: float = -72.0 + i * 36.0
				InkArt.glow(canvas, Vector2(x, -76), 26.0, Color(1.0, 0.85, 0.5, 0.6))
				canvas.draw_circle(Vector2(x, -74), 9.0, Color(1.0, 0.93, 0.7))
				InkArt.shape(canvas, PackedVector2Array([Vector2(x - 7, -24), Vector2(x + 7, -24), Vector2(x, 0)]), Color(0.75, 0.9, 1.0), 2.5)
		&"engine":
			InkArt.box(canvas, Rect2(-72, -88, 144, 82), Color(0.4, 0.42, 0.48), 6.0)
			canvas.draw_rect(Rect2(-69, -85, 28, 76), Color(0.22, 0.22, 0.3))
			for i: int in 4:
				InkArt.box(canvas, Rect2(-60 + i * 32, -108, 23, 24), Color(0.55, 0.57, 0.63), 4.0)
			InkArt.box(canvas, Rect2(-50, -8, 100, 10), Color(0.7, 0.5, 0.2), 4.0)
		&"sign":
			InkArt.box(canvas, Rect2(-86, -92, 172, 84), Color(0.62, 0.16, 0.2), 6.0)
			canvas.draw_rect(Rect2(-76, -82, 152, 64), Color(0.2, 0.08, 0.12))
			for i: int in 3:
				canvas.draw_line(Vector2(-58, -66 + i * 16), Vector2(50 - i * 22, -66 + i * 16), Color(1.0, 0.78, 0.35), 7.0)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


## A golden chevron that dips toward the thing it marks. Upside down it points at something overhead.
static func paint_mark(canvas: InkBatch, at: Vector2, time: float, points_up: bool = false) -> void:
	var way: float = -1.0 if points_up else 1.0
	at.y -= way * (6.0 + 6.0 * sin(time * 6.0))
	for layer: Array in [[1.5, InkArt.INK], [1.0, EDGE]]:
		var s: float = layer[0]
		canvas.draw_colored_polygon(PackedVector2Array([
			at + Vector2(-17 * s, -11 * s * way), at + Vector2(0, -3 * s * way), at + Vector2(17 * s, -11 * s * way), at + Vector2(0, 14 * s * way),
		]), layer[1])

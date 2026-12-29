class_name LedgeArt
extends RefCounted
## Draws what can be climbed, standing on the origin. The top edge is always light, so it can be read at a glance.

const EDGE: Color = Color(1.0, 0.86, 0.5)


static func paint(ink: InkBatch, kind: StringName, width: float, height: float) -> void:
	var half: float = width * 0.5
	var body: Rect2 = Rect2(-half, -height, width, height + 10.0)
	match kind:
		&"crate":
			var columns: int = maxi(roundi(width / 170.0), 1)
			var rows: int = maxi(roundi(height / 120.0), 1)
			var size: Vector2 = Vector2(width / columns, (height + 10.0) / rows)
			for row: int in rows:
				for column: int in columns:
					_crate(ink, Rect2(body.position + Vector2(column, row) * size, size), (row + column) % 2)
		&"car":
			_car(ink, half, height)
		&"container":
			_solid(ink, body, Color(0.2, 0.42, 0.5))
			for i: int in int(width / 30.0):
				ink.draw_line(Vector2(-half + 16 + i * 30, -height + 16), Vector2(-half + 16 + i * 30, 0), Color(InkArt.INK, 0.35), 6.0)
		&"counter":
			_solid(ink, body, Color(0.44, 0.27, 0.2))
			for i: int in maxi(int(width / 90.0), 1):
				InkArt.box(ink, Rect2(-half + 14 + i * 90, -height + 26, 66, maxf(height - 44, 20)), Color(0.52, 0.33, 0.24), 3.5)
		&"pipes":
			for i: int in maxi(roundi(height / 42.0), 1):
				var y: float = -height + 21.0 + i * 42.0
				ink.draw_line(Vector2(-half, y), Vector2(half, y), InkArt.INK, 44.0)
				ink.draw_line(Vector2(-half + 4, y), Vector2(half - 4, y), Color(0.46, 0.4, 0.38), 35.0)
				ink.draw_line(Vector2(-half + 4, y - 9), Vector2(half - 4, y - 9), Color(0.68, 0.58, 0.5), 6.0)
			for x: float in [-half * 0.6, half * 0.6]:
				InkArt.box(ink, Rect2(x - 9, -height, 18, height + 8), Color(0.3, 0.3, 0.35), 4.0)
		&"vent":
			_solid(ink, body, Color(0.46, 0.5, 0.55))
			for i: int in maxi(int((height - 30.0) / 18.0), 1):
				ink.draw_line(Vector2(-half + 18, -height + 28 + i * 18), Vector2(half - 18, -height + 28 + i * 18), InkArt.INK, 6.0)
		&"scaffold", &"balcony", &"catwalk":
			_deck(ink, kind, half, height)
	# Where feet go.
	ink.draw_line(Vector2(-half + 4, -height + 1), Vector2(half - 4, -height + 1), EDGE, 5.0)


static func _solid(ink: InkBatch, rect: Rect2, color: Color) -> void:
	InkArt.box(ink, rect, color, 6.0)
	ink.draw_rect(Rect2(rect.position + Vector2(3, 3), Vector2(rect.size.x * 0.18, rect.size.y - 6)), FigureArt.deep(color))


static func _crate(ink: InkBatch, rect: Rect2, shade: int) -> void:
	var wood: Color = Color(0.62, 0.42, 0.25).darkened(shade * 0.1)
	_solid(ink, rect, wood)
	var from: Vector2 = rect.position + Vector2(16, rect.size.y - 18)
	var to: Vector2 = rect.position + Vector2(rect.size.x - 16, 24)
	ink.draw_line(from, to, InkArt.INK, 22.0)
	ink.draw_line(from, to, wood.lightened(0.12), 14.0)
	InkArt.box(ink, Rect2(rect.position, Vector2(rect.size.x, 18)), wood.lightened(0.14), 4.5)
	InkArt.box(ink, Rect2(rect.position + Vector2(0, rect.size.y - 18), Vector2(rect.size.x, 18)), wood.lightened(0.06), 4.5)


static func _car(ink: InkBatch, half: float, height: float) -> void:
	var paint_color: Color = Color(0.44, 0.17, 0.16)
	InkArt.shape(ink, PackedVector2Array([
		Vector2(-half, -14), Vector2(-half + 6, -height * 0.56), Vector2(-half * 0.62, -height * 0.62), Vector2(-half * 0.5, -height), Vector2(half * 0.5, -height),
		Vector2(half * 0.66, -height * 0.62), Vector2(half - 6, -height * 0.52), Vector2(half, -14),
	]), paint_color, 6.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(-half * 0.52, -height * 0.62), Vector2(-half * 0.42, -height + 14), Vector2(half * 0.42, -height + 14), Vector2(half * 0.54, -height * 0.62)]), Color(0.16, 0.18, 0.24), 4.0)
	ink.draw_line(Vector2(0, -height + 12), Vector2(0, -16), InkArt.INK, 4.0)
	for x: float in [-half * 0.62, half * 0.62]:
		ink.draw_circle(Vector2(x, -14), 27.0, InkArt.INK)
		ink.draw_circle(Vector2(x, -14), 13.0, Color(0.45, 0.45, 0.5))


## A platform on thin legs. People fight in front of the legs as well as on top.
static func _deck(ink: InkBatch, kind: StringName, half: float, height: float) -> void:
	var metal: Color = Color(0.36, 0.38, 0.44) if kind != &"balcony" else Color(0.4, 0.27, 0.2)
	if kind == &"catwalk":
		for x: float in [-half * 0.8, half * 0.8]:
			ink.draw_line(Vector2(x, -height), Vector2(x, -height - 700), InkArt.INK, 9.0)
			ink.draw_line(Vector2(x, -height), Vector2(x, -height - 700), metal, 4.0)
	else:
		for x: float in [-half + 14.0, half - 14.0]:
			InkArt.box(ink, Rect2(x - 7, -height, 14, height + 4), metal.darkened(0.2), 4.0)
		ink.draw_line(Vector2(-half + 14, -8), Vector2(half - 14, -height + 20), InkArt.INK, 8.0)
		ink.draw_line(Vector2(-half + 14, -8), Vector2(half - 14, -height + 20), metal.darkened(0.3), 4.0)
	InkArt.box(ink, Rect2(-half, -height, half * 2.0, 24), metal, 5.0)
	for i: int in int(half * 2.0 / 46.0):
		ink.draw_line(Vector2(-half + 24 + i * 46, -height + 5), Vector2(-half + 24 + i * 46, -height + 20), Color(InkArt.INK, 0.6), 4.0)

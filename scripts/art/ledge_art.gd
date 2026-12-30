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
			for corner: Vector2 in [Vector2(-half, -height), Vector2(half - 18, -height), Vector2(-half, -4), Vector2(half - 18, -4)]:
				InkArt.box(ink, Rect2(corner, Vector2(18, 14)), Color(0.34, 0.56, 0.64), 3.0)
			InkArt.text(ink, Vector2(0, -height * 0.42), ["NORDSUND", "ALBA LINE", "HALE"][int(width) % 3], int(clampf(width / 8.0, 20, 46)), Color(0.92, 0.95, 0.92, 0.6), 0, width)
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
		&"dumpster":
			StreetKit.paint(ink, Vector2(0, 0), "dumpster", int(width), SceneryStyle.new(), {"scale": height / 124.0, "color": "3b6a58"})
		&"bus_stop":
			StreetKit.paint(ink, Vector2(0, 0), "bus_stop", 3, SceneryStyle.new(), {"scale": height / 238.0})
		&"awning":
			_awning(ink, half, height)
		&"planks":
			for i: int in maxi(int(width / 60.0), 1):
				InkArt.box(ink, Rect2(-half + i * 60.0 + 2.0, -height + (i % 2) * 3.0, 56, 17), Color(0.52, 0.37, 0.24).darkened((i % 3) * 0.1), 4.0)
			ink.draw_line(Vector2(-half, -height + 24), Vector2(half, -height + 24), InkArt.INK, 7.0)
			for x: float in [-half + 14.0, half - 14.0]:
				ink.draw_line(Vector2(x, -height + 20), Vector2(x, -height - 260), Color(0.7, 0.58, 0.4), 5.0)
		&"beam":
			InkArt.box(ink, Rect2(-half, -height, width, 34), Color(0.7, 0.32, 0.2), 6.0)
			for i: int in int(width / 44.0):
				ink.draw_line(Vector2(-half + 12 + i * 44, -height + 8), Vector2(-half + 32 + i * 44, -height + 26), InkArt.INK, 5.0)
		&"platform":
			_solid(ink, body, Color(0.5, 0.48, 0.5))
			ink.draw_rect(Rect2(-half + 3, -height + 3, width - 6, 15), Color(0.95, 0.78, 0.25))
			for i: int in int(width / 90.0):
				ink.draw_line(Vector2(-half + 40 + i * 90, -height + 24), Vector2(-half + 40 + i * 90, 6), Color(InkArt.INK, 0.35), 4.0)
		&"stage":
			_solid(ink, body, Color(0.36, 0.2, 0.26))
			for i: int in int(width / 60.0):
				ink.draw_circle(Vector2(-half + 34 + i * 60, -height + 26), 7.0, Color(1.0, 0.85, 0.5))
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


## A parked car, stretched a little to the size people can stand on.
static func _car(ink: InkBatch, half: float, height: float) -> void:
	var real: Vector2 = VehicleArt.get_size("car")
	var place: Transform2D = ink._place * Transform2D(0.0, Vector2(half / real.x, height / real.y), 0.0, Vector2(0, 2))
	var before: Transform2D = ink._place
	VehicleArt.paint(ink, place, "car", int(half), {"color": "83302c", "dirt": 0.5})
	ink.draw_set_transform_matrix(before)


## Striped cloth on a frame, strong enough to stand on.
static func _awning(ink: InkBatch, half: float, height: float) -> void:
	for x: float in [-half + 12.0, half - 12.0]:
		InkArt.box(ink, Rect2(x - 5, -height, 10, height + 4), Color(0.36, 0.38, 0.44), 3.5)
	var count: int = maxi(int(half * 2.0 / 42.0), 1)
	var wide: float = half * 2.0 / count
	for i: int in count:
		var tone: Color = Color(0.72, 0.24, 0.22) if i % 2 == 0 else Color(0.9, 0.86, 0.76)
		ink.draw_rect(Rect2(-half + i * wide, -height, wide, 34), tone)
		ink.draw_circle(Vector2(-half + (i + 0.5) * wide, -height + 34), wide * 0.5, tone.darkened(0.08))
	ink.draw_rect(Rect2(-half, -height, half * 2.0, 34), InkArt.INK, false, 4.5)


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

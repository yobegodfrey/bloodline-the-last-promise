class_name WallMarks
extends RefCounted
## What time and people leave on a wall: cracks, stains, posters, graffiti, pipes, cables, boxes.
## `at` is a corner or the middle of a mark, in the space of the canvas.

const PAPERS: Array[Color] = [Color(0.86, 0.8, 0.66), Color(0.78, 0.34, 0.28), Color(0.32, 0.5, 0.58), Color(0.84, 0.66, 0.28), Color(0.55, 0.36, 0.5)]


static func bricks(ink: InkBatch, rng: RandomNumberGenerator, area: Rect2, wall: Color) -> void:
	# Patches of a few courses each suggest the whole wall.
	for i: int in int(area.size.x * area.size.y / 21000.0):
		var at: Vector2 = Vector2(rng.randf_range(area.position.x + 8, area.end.x - 120), rng.randf_range(area.position.y, area.end.y - 48))
		var tone: Color = wall.lightened(0.09) if rng.randf() < 0.6 else wall.darkened(0.16)
		for row: int in 3:
			for column: int in 1 + (i + row) % 3:
				ink.draw_rect(Rect2(at + Vector2(column * 36 + (row % 2) * 17, row * 15), Vector2(32, 11)), tone)


static func panels(ink: InkBatch, area: Rect2, wall: Color, step: Vector2) -> void:
	var y: float = area.position.y + step.y
	while y < area.end.y - 10.0:
		ink.draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), Color(InkArt.INK, 0.3), 3.0)
		ink.draw_line(Vector2(area.position.x, y + 4), Vector2(area.end.x, y + 4), wall.lightened(0.09), 2.0)
		y += step.y
	var x: float = area.position.x + step.x
	while x < area.end.x - 10.0:
		ink.draw_line(Vector2(x, area.position.y), Vector2(x, area.end.y), Color(InkArt.INK, 0.22), 3.0)
		x += step.x


## Dirt that rain has washed down from an edge.
static func streaks(ink: InkBatch, rng: RandomNumberGenerator, from: Vector2, length: float, count: int, tone: Color) -> void:
	for i: int in count:
		var x: float = from.x + rng.randf() * length
		var wide: float = rng.randf_range(4, 13)
		ink.draw_colored_polygon(PackedVector2Array([Vector2(x, from.y), Vector2(x + wide, from.y), Vector2(x + wide * 0.6, from.y + rng.randf_range(40, 130))]), tone)


static func crack(ink: InkBatch, rng: RandomNumberGenerator, at: Vector2, size: float) -> void:
	var line: PackedVector2Array = [at]
	for i: int in 5:
		line.append(line[-1] + Vector2(rng.randf_range(-0.3, 0.36), 0.22) * size)
	ink.draw_polyline(line, Color(InkArt.INK, 0.75), 4.0)
	ink.draw_line(line[2], line[2] + Vector2(size * 0.26, size * 0.12), Color(InkArt.INK, 0.65), 3.0)
	ink.draw_line(line[3], line[3] + Vector2(-size * 0.22, size * 0.16), Color(InkArt.INK, 0.65), 3.0)


## Plaster gone, bricks showing.
static func hole(ink: InkBatch, rng: RandomNumberGenerator, at: Vector2, size: float) -> void:
	var edge: PackedVector2Array = []
	for i: int in 9:
		edge.append(at + Vector2.from_angle(TAU * i / 9.0) * size * rng.randf_range(0.65, 1.0) * Vector2(1.0, 0.75))
	InkArt.shape(ink, edge, Color(0.36, 0.2, 0.18), 4.0)
	for i: int in 4:
		ink.draw_rect(Rect2(at + Vector2((i % 2) * size * 0.5 - size * 0.5, (i - 2) * size * 0.24), Vector2(size * 0.4, size * 0.15)), Color(0.5, 0.29, 0.24))


static func bullet_holes(ink: InkBatch, rng: RandomNumberGenerator, at: Vector2, count: int, spread: float) -> void:
	for i: int in count:
		var spot: Vector2 = at + Vector2(rng.randf_range(-1, 1) * spread, rng.randf_range(-0.4, 0.4) * spread)
		ink.draw_circle(spot, 7.0, Color(1, 1, 1, 0.14))
		ink.draw_circle(spot, 4.0, InkArt.INK)


## Sprayed letters with a drip or two.
static func graffiti(ink: InkBatch, rng: RandomNumberGenerator, at: Vector2, words: String, size: int, color: Color) -> void:
	var place: Transform2D = Transform2D(rng.randf_range(-0.09, 0.05), at)
	ink.draw_set_transform_matrix(place)
	InkArt.text(ink, Vector2(4, 5), words, size, Color(color.darkened(0.6), 0.6), 0, 900.0)
	InkArt.text(ink, Vector2.ZERO, words, size, Color(color, 0.82), 0, 900.0)
	var half: float = InkArt.get_title_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5
	for i: int in 3:
		var x: float = rng.randf_range(-half, half)
		ink.draw_line(Vector2(x, -size * 0.2), Vector2(x, rng.randf_range(8, 34)), Color(color, 0.6), 3.0)
	ink.draw_line(Vector2(-half, size * 0.24), Vector2(half, size * 0.16), Color(color, 0.6), 5.0)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


## A crown, an eye, an arrow or a heart. The closed eye belongs to the Covenant.
static func tag(ink: InkBatch, at: Vector2, kind: int, color: Color) -> void:
	var tint: Color = Color(color, 0.75)
	match kind % 4:
		0:
			ink.draw_polyline(PackedVector2Array([at + Vector2(-34, 22), at + Vector2(-38, -20), at + Vector2(-16, 4), at + Vector2(0, -30), at + Vector2(16, 4), at + Vector2(38, -20), at + Vector2(34, 22), at + Vector2(-34, 22)]), tint, 7.0)
		1:
			ink.draw_arc(at, 34.0, 0.12 * PI, 0.88 * PI, 14, tint, 7.0)
			for i: int in 3:
				ink.draw_line(at + Vector2(-18 + i * 18, 30 + (6 if i == 1 else 0)), at + Vector2(-24 + i * 24, 50 + (8 if i == 1 else 0)), tint, 6.0)
		2:
			ink.draw_line(at + Vector2(-44, 0), at + Vector2(38, 0), tint, 8.0)
			ink.draw_polyline(PackedVector2Array([at + Vector2(14, -24), at + Vector2(42, 0), at + Vector2(14, 24)]), tint, 8.0)
		3:
			ink.draw_polyline(PackedVector2Array([at + Vector2(0, 32), at + Vector2(-32, -4), at + Vector2(-20, -26), at + Vector2(0, -10), at + Vector2(20, -26), at + Vector2(32, -4), at + Vector2(0, 32)]), tint, 7.0)


## A printed sheet with a headline and a picture. Missing-person sheets show a small round face.
static func poster(ink: InkBatch, rng: RandomNumberGenerator, at: Vector2, words: String, is_torn: bool = false) -> void:
	var paper: Color = PAPERS[0] if words == "MISSING" else PAPERS[rng.randi() % PAPERS.size()]
	ink.draw_set_transform_matrix(Transform2D(rng.randf_range(-0.07, 0.07), at))
	ink.draw_rect(Rect2(3, 4, 78, 106), Color(InkArt.INK, 0.45))
	var sheet: PackedVector2Array = [Vector2(0, 0), Vector2(78, 0), Vector2(78, 106), Vector2(0, 106)]
	if is_torn:
		sheet = [Vector2(0, 0), Vector2(78, 0), Vector2(78, 54), Vector2(62, 70), Vector2(66, 88), Vector2(40, 82), Vector2(24, 106), Vector2(0, 106)]
	InkArt.shape(ink, sheet, paper, 3.5)
	var dark: Color = paper.darkened(0.55)
	InkArt.text(ink, Vector2(39, 21), words, clampi(int(110.0 / maxf(words.length(), 1.0)), 11, 22), Color(InkArt.INK, 0.9), 0, 78.0)
	if words == "MISSING":
		ink.draw_circle(Vector2(39, 52), 18.0, dark)
		ink.draw_circle(Vector2(39, 54), 13.0, Color(0.45, 0.3, 0.22))
		ink.draw_rect(Rect2(25, 66, 28, 9), Color(0.95, 0.76, 0.22))
	else:
		ink.draw_colored_polygon(PackedVector2Array([Vector2(14, 78), Vector2(28, 36), Vector2(42, 60), Vector2(54, 32), Vector2(66, 78)]), dark)
	if not is_torn:
		for i: int in 2:
			ink.draw_line(Vector2(10, 86 + i * 9), Vector2(68 - i * 16, 86 + i * 9), Color(dark, 0.8), 3.5)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


static func drainpipe(ink: InkBatch, x: float, top: float, bottom: float, color: Color) -> void:
	ink.draw_line(Vector2(x, top), Vector2(x, bottom), InkArt.INK, 17.0)
	ink.draw_line(Vector2(x, top), Vector2(x, bottom), color, 10.0)
	ink.draw_line(Vector2(x - 3, top), Vector2(x - 3, bottom), color.lightened(0.2), 2.5)
	var y: float = top + 40.0
	while y < bottom:
		InkArt.box(ink, Rect2(x - 11, y, 22, 9), color.darkened(0.15), 3.0)
		y += 118.0
	ink.draw_line(Vector2(x, bottom), Vector2(x + 18, bottom + 8), InkArt.INK, 15.0)
	ink.draw_line(Vector2(x, bottom), Vector2(x + 17, bottom + 7), color, 9.0)


## Slack wire between two points, with an optional row of lamps.
static func cable(ink: InkBatch, from: Vector2, to: Vector2, sag: float, width: float = 3.5) -> void:
	var line: PackedVector2Array = []
	for i: int in 9:
		var t: float = i / 8.0
		line.append(from.lerp(to, t) + Vector2(0, sag * 4.0 * t * (1.0 - t)))
	ink.draw_polyline(line, InkArt.INK, width)


static func meter_box(ink: InkBatch, at: Vector2) -> void:
	InkArt.box(ink, Rect2(at, Vector2(40, 54)), Color(0.42, 0.45, 0.48), 4.0)
	ink.draw_circle(at + Vector2(20, 20), 10.0, Color(0.85, 0.86, 0.8))
	ink.draw_line(at + Vector2(20, 20), at + Vector2(26, 13), InkArt.INK, 2.5)
	ink.draw_line(at + Vector2(8, 42), at + Vector2(32, 42), InkArt.INK, 3.0)
	ink.draw_line(at + Vector2(20, 54), at + Vector2(20, 90), InkArt.INK, 5.0)


static func vent(ink: InkBatch, rect: Rect2, color: Color) -> void:
	InkArt.box(ink, rect, color, 4.0)
	var y: float = rect.position.y + 9.0
	while y < rect.end.y - 5.0:
		ink.draw_line(Vector2(rect.position.x + 7, y), Vector2(rect.end.x - 7, y), Color(InkArt.INK, 0.75), 3.5)
		y += 9.0

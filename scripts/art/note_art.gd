class_name NoteArt
extends RefCounted
## Pictures for the hidden notes: papers with a face or a thing on them, and Nia's crayon drawings.
## Every picture is designed on a square page. What spills over its edge is covered by whoever draws the frame.

const PAGE: float = 620.0
const PATH: String = "res://data/missions/notes.json"
const RED: Color = Color(0.85, 0.25, 0.25)
const BLUE: Color = Color(0.25, 0.4, 0.8)
const YELLOW: Color = Color(0.96, 0.74, 0.16)
const GREEN: Color = Color(0.3, 0.62, 0.32)
const DARK: Color = Color(0.2, 0.2, 0.28)
const BROWN: Color = Color(0.45, 0.29, 0.2)

static var _specs: Dictionary = {}


static func get_spec(id: String) -> Dictionary:
	if _specs.is_empty():
		_specs = (load(PATH) as JSON).data
	return _specs.get(id, {})


static func draw(canvas: InkBatch, page: Transform2D, id: String, time: float) -> void:
	var spec: Dictionary = get_spec(id)
	canvas.draw_set_transform_matrix(page)
	if spec.has("crayon"):
		canvas.draw_rect(Rect2(0, 0, PAGE, PAGE), Color(0.97, 0.95, 0.88))
		for i: int in 9:
			canvas.draw_line(Vector2(0, 60 + i * 62), Vector2(PAGE, 60 + i * 62), Color(0.55, 0.65, 0.85, 0.22), 2.5)
		_crayon(canvas, spec.crayon, time)
	else:
		_paper(canvas, page, spec)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _paper(canvas: InkBatch, page: Transform2D, spec: Dictionary) -> void:
	var tint: Color = Color(spec.get("tint", "#d8cdb0"))
	canvas.draw_rect(Rect2(0, 0, PAGE, PAGE), tint.darkened(0.32))
	# Rays and dots, as in cheap print.
	for i: int in 12:
		var way: float = TAU * i / 12.0
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(310, 330), Vector2(310, 330) + Vector2.from_angle(way) * 620.0, Vector2(310, 330) + Vector2.from_angle(way + 0.26) * 620.0]), Color(tint, 0.55))
	for y: int in 7:
		for x: int in 7:
			canvas.draw_circle(Vector2(20 + x * 34, 600 - y * 34), 9.0 - (x + y) * 0.75, Color(InkArt.INK, 0.16))
	if spec.has("prop"):
		canvas.draw_set_transform_matrix(page)
		canvas.draw_colored_polygon(FigureArt._oval(Vector2(310, 520), Vector2(250, 34)), Color(InkArt.INK, 0.3))
		PropArt.paint(canvas, page * Transform2D(0.0, Vector2.ONE * float(spec.prop[1]), 0.0, Vector2(310, 510)), spec.prop[0], false)
	if spec.has("bust"):
		ComicArt._bust(canvas, page, StringName(spec.bust[0]), Vector2(300, 270), Vector2(150, 150), StringName(spec.bust[1]))
	canvas.draw_set_transform_matrix(page)
	if spec.has("seal"):
		# The Covenant's closed eye, pressed into wax.
		var wax: PackedVector2Array = []
		for i: int in 18:
			wax.append(Vector2(310, 330) + Vector2.from_angle(TAU * i / 18.0) * (176.0 + 14.0 * sin(i * 2.7)))
		InkArt.shape(canvas, wax, Color(0.62, 0.1, 0.13), 9.0)
		canvas.draw_arc(Vector2(310, 270), 108.0, 0.14 * PI, 0.86 * PI, 20, Color(0.95, 0.55, 0.45), 15.0)
		for i: int in 5:
			canvas.draw_line(Vector2(232 + i * 39, 366 + (13 if i in [1, 2, 3] else 0)), Vector2(218 + i * 46, 414 + (10 if i in [1, 2, 3] else 0)), Color(0.95, 0.55, 0.45), 11.0)
	if spec.get("crossed", false):
		canvas.draw_line(Vector2(90, 130), Vector2(530, 500), RED, 20.0)
		canvas.draw_line(Vector2(530, 130), Vector2(90, 500), RED, 20.0)
	if spec.has("stamp"):
		canvas.draw_set_transform_matrix(page * Transform2D(-0.16, Vector2(330, 96)))
		var width: float = 90.0 + String(spec.stamp).length() * 33.0
		canvas.draw_rect(Rect2(-width * 0.5, -52, width, 96), Color(0.97, 0.94, 0.86, 0.92))
		canvas.draw_rect(Rect2(-width * 0.5, -52, width, 96), RED, false, 9.0)
		InkArt.text(canvas, Vector2(0, 18), spec.stamp, 58, RED, 0, 620.0)


## In a child's hand: thick lines, wrong sizes, the right idea.
static func _crayon(canvas: InkBatch, what: String, _time: float) -> void:
	match what:
		"driver":
			_ring(canvas, Vector2(300, 270), 150.0, DARK)
			for x: float in [250.0, 350.0]:
				canvas.draw_circle(Vector2(x, 220), 13.0, DARK)
			_line(canvas, [Vector2(320, 240), Vector2(500, 300), Vector2(460, 345), Vector2(320, 320)], RED)
			_line(canvas, [Vector2(230, 350), Vector2(290, 368), Vector2(350, 356)], DARK)
			for i: int in 3:
				InkArt.text(canvas, Vector2(450 + i * 48, 170 - i * 44), "Z", 44 + i * 16, BLUE, 0, 120.0)
			InkArt.text(canvas, Vector2(300, 530), "HE SNORES", 72, RED, 0, 600.0)
		"crane":
			_line(canvas, [Vector2(180, 560), Vector2(190, 380), Vector2(330, 380), Vector2(340, 560)], YELLOW)
			_line(canvas, [Vector2(320, 385), Vector2(420, 130), Vector2(520, 120), Vector2(530, 165), Vector2(440, 185), Vector2(360, 395)], YELLOW)
			for at: Vector2 in [Vector2(230, 430), Vector2(290, 480), Vector2(370, 300), Vector2(400, 230)]:
				canvas.draw_circle(at, 17.0, BROWN)
			canvas.draw_circle(Vector2(478, 143), 8.0, DARK)
			canvas.draw_arc(Vector2(505, 140), 20.0, 0.2, 2.2, 8, RED, 7.0)
			for i: int in 2:
				var x: float = 384.0 + i * 108.0
				_line(canvas, [Vector2(x, 560), Vector2(x, 470), Vector2(x + 86, 470), Vector2(x + 86, 560), Vector2(x, 560)], BLUE)
				canvas.draw_arc(Vector2(x + 43, 545), 20.0, PI * 1.15, PI * 1.85, 8, DARK, 6.0)
		"crowd":
			for i: int in 17:
				var at: Vector2 = Vector2(70 + (i % 6) * 96 + (i / 6) * 18, 180 + int(i / 6.0) * 150)
				_ring(canvas, at, 38.0, [DARK, BLUE, GREEN, BROWN][i % 4])
				canvas.draw_circle(at + Vector2(0, 12), 13.0, RED)
				for x: float in [-13.0, 13.0]:
					canvas.draw_circle(at + Vector2(x, -10), 5.0, DARK)
				if i == 8:
					canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-30, 40), at + Vector2(30, 40), at + Vector2(62, 118), at + Vector2(-62, 118)]), RED)
		"smoke":
			for i: int in 5:
				var x: float = 70.0 + i * 104.0
				_line(canvas, [Vector2(x, 570), Vector2(x + 8, 390 - (i % 2) * 40), Vector2(x + 52, 390 - (i % 2) * 40), Vector2(x + 60, 570)], BROWN)
				_line(canvas, [Vector2(x + 30, 370 - (i % 2) * 40), Vector2(x + 10, 320), Vector2(x + 50, 280), Vector2(x + 30, 240)], DARK)
			for part: Array in [[Vector2(210, 160), 60.0], [Vector2(300, 130), 76.0], [Vector2(395, 160), 60.0]]:
				canvas.draw_circle(part[0], part[1], Color(0.62, 0.64, 0.72))
			for x: float in [270.0, 335.0]:
				canvas.draw_circle(Vector2(x, 130), 8.0, DARK)
			canvas.draw_arc(Vector2(302, 190), 30.0, PI * 1.15, PI * 1.85, 10, DARK, 8.0)
		"policeman":
			_ring(canvas, Vector2(300, 220), 74.0, BROWN)
			_line(canvas, [Vector2(180, 160), Vector2(420, 160), Vector2(380, 80), Vector2(220, 80), Vector2(190, 160)], BLUE)
			_line(canvas, [Vector2(230, 300), Vector2(210, 480), Vector2(390, 480), Vector2(370, 300), Vector2(230, 300)], BLUE)
			_star(canvas, Vector2(270, 360), 30.0, YELLOW)
			for x: float in [250.0, 350.0]:
				canvas.draw_line(Vector2(x, 480), Vector2(x, 580), BLUE, 15.0)
			for i: int in 6:
				canvas.draw_rect(Rect2(410 + (i % 3) * 52, 440 + int(i / 3.0) * 60 + (i % 2) * 14, 44, 24), GREEN)
		"roof":
			for i: int in 9:
				canvas.draw_rect(Rect2(20 + i * 66, 480 - (i * 37 % 60), 46, 130), [BLUE, DARK, BROWN][i % 3])
			_line(canvas, [Vector2(330, 400), Vector2(600, 400)], RED)
			_line(canvas, [Vector2(360, 400), Vector2(360, 610)], RED)
			_ring(canvas, Vector2(440, 250), 36.0, BROWN)
			canvas.draw_line(Vector2(440, 290), Vector2(440, 360), YELLOW, 40.0)
			for side: float in [-1.0, 1.0]:
				canvas.draw_line(Vector2(440, 360), Vector2(440 + side * 20, 400), DARK, 11.0)
				canvas.draw_line(Vector2(440, 305), Vector2(440 + side * 56, 270), YELLOW, 12.0)
			canvas.draw_arc(Vector2(446, 256), 14.0, 0.2, 2.6, 8, RED, 6.0)
			_star(canvas, Vector2(150, 130), 34.0, YELLOW)
			_star(canvas, Vector2(260, 80), 22.0, YELLOW)
		"bananas":
			for i: int in 3:
				canvas.draw_arc(Vector2(300 + i * 26, 130 + i * 20), 170.0 + i * 22.0, 0.35, 2.3, 18, YELLOW.darkened(i * 0.09), 40.0)
			canvas.draw_line(Vector2(452, 200), Vector2(486, 150), BROWN, 20.0)
			_line(canvas, [Vector2(90, 420), Vector2(90, 580), Vector2(530, 580), Vector2(530, 420)], BROWN)
			_line(canvas, [Vector2(90, 500), Vector2(530, 500)], BROWN)
		"waves":
			for row: int in 3:
				for i: int in 5:
					canvas.draw_arc(Vector2(60 + i * 128 + row * 24, 300 + row * 130), 62.0, PI, TAU, 14, BLUE, 12.0)
			for i: int in 3:
				var at: Vector2 = Vector2(150 + i * 165, 235 + i * 125 - (i % 2) * 40)
				canvas.draw_colored_polygon(FigureArt._oval(at, Vector2(58, 30)), YELLOW)
				canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-50, 0), at + Vector2(-92, -28), at + Vector2(-92, 28)]), GREEN)
				canvas.draw_circle(at + Vector2(38, -6), 6.0, DARK)
				if i == 1:
					canvas.draw_line(at + Vector2(58, 14), at + Vector2(96, -34), RED, 9.0)
			_ring(canvas, Vector2(510, 100), 46.0, YELLOW)
		"cards":
			for i: int in 3:
				var place: Transform2D = canvas._place
				canvas.draw_set_transform_matrix(place * Transform2D((i - 1) * 0.16, Vector2(130 + i * 180, 330 + absi(i - 1) * 24)))
				canvas.draw_rect(Rect2(-78, -170, 156, 330), Color.WHITE)
				canvas.draw_rect(Rect2(-78, -170, 156, 330), DARK, false, 9.0)
				_ring(canvas, Vector2(0, -30), 42.0, BROWN)
				if i < 2:
					_line(canvas, [Vector2(-40, -78), Vector2(-34, -116), Vector2(-14, -90), Vector2(0, -122), Vector2(14, -90), Vector2(34, -116), Vector2(40, -78)], YELLOW)
					canvas.draw_line(Vector2(0, 20), Vector2(0, 110), DARK if i == 0 else RED, 60.0)
				else:
					_line(canvas, [Vector2(-40, -66), Vector2(-60, -120), Vector2(0, -80), Vector2(60, -120), Vector2(40, -66)], RED)
					for k: int in 3:
						_ring(canvas, Vector2(-40 + k * 40, 80), 15.0, BLUE)
				canvas.draw_set_transform_matrix(place)
		"peas":
			canvas.draw_colored_polygon(FigureArt._oval(Vector2(300, 360), Vector2(240, 120)), Color.WHITE)
			_line(canvas, [Vector2(60, 360), Vector2(130, 270), Vector2(300, 240), Vector2(470, 270), Vector2(540, 360), Vector2(470, 450), Vector2(300, 480), Vector2(130, 450), Vector2(60, 360)], DARK)
			for i: int in 17:
				canvas.draw_circle(Vector2(230 + (i % 6) * 32 + (i / 6) * 9, 320 + int(i / 6.0) * 34), 16.0, GREEN)
			InkArt.text(canvas, Vector2(300, 170), "NO!", 120, RED, 0, 500.0)
		"suns":
			for i: int in 9:
				var at: Vector2 = Vector2(110 + (i % 3) * 195, 100 + int(i / 3.0) * 150)
				var size: float = 42.0 if i < 8 else 60.0
				canvas.draw_circle(at, size * 0.8, YELLOW)
				for k: int in 9:
					canvas.draw_line(at + Vector2.from_angle(TAU * k / 9.0) * size, at + Vector2.from_angle(TAU * k / 9.0) * size * 1.45, YELLOW, 8.0)
				if i < 8:
					canvas.draw_line(at + Vector2(-34, 30), at + Vector2(34, -30), RED, 9.0)
			InkArt.text(canvas, Vector2(300, 575), "NEARLY HERE", 62, RED, 0, 600.0)
		"boys":
			_line(canvas, [Vector2(20, 360), Vector2(600, 360)], BROWN)
			for x: float in [80.0, 520.0]:
				canvas.draw_line(Vector2(x, 360), Vector2(x, 600), BROWN, 20.0)
			for i: int in 3:
				canvas.draw_arc(Vector2(160 + i * 140, 560), 52.0, PI, TAU, 14, BLUE, 12.0)
			for i: int in 2:
				var at: Vector2 = Vector2(240 + i * 130, 170)
				_ring(canvas, at, 40.0, BROWN)
				canvas.draw_line(at + Vector2(0, 42), at + Vector2(0, 126), [RED, GREEN][i], 38.0)
				for side: float in [-1.0, 1.0]:
					canvas.draw_line(at + Vector2(0, 126), at + Vector2(side * 24, 188), DARK, 12.0)
			canvas.draw_line(Vector2(256, 240), Vector2(354, 240), BROWN, 13.0)
		"list":
			for i: int in 3:
				var y: float = 200.0 + i * 130.0
				InkArt.text(canvas, Vector2(80, y + 20), str(i + 1), 84, RED, 0, 120.0)
				canvas.draw_rect(Rect2(480, y - 46, 74, 74), DARK, false, 9.0)
			InkArt.text(canvas, Vector2(290, 90), "WHEN DAD COMES", 50, BLUE, 0, 620.0)
			# A hug, a cake, a question.
			for x: float in [210.0, 290.0]:
				_ring(canvas, Vector2(x, 180), 28.0, BROWN)
			canvas.draw_line(Vector2(200, 226), Vector2(300, 226), YELLOW, 24.0)
			_line(canvas, [Vector2(180, 370), Vector2(180, 310), Vector2(330, 310), Vector2(330, 370), Vector2(180, 370)], RED)
			for i: int in 3:
				canvas.draw_line(Vector2(210 + i * 45, 306), Vector2(210 + i * 45, 278), YELLOW, 9.0)
			InkArt.text(canvas, Vector2(255, 500), "?", 130, BLUE, 0, 200.0)


static func _line(canvas: InkBatch, points: Array, color: Color) -> void:
	canvas.draw_polyline(PackedVector2Array(points), color, 14.0)


static func _ring(canvas: InkBatch, at: Vector2, radius: float, color: Color) -> void:
	canvas.draw_arc(at, radius, 0.0, TAU, 22, color, 12.0)


static func _star(canvas: InkBatch, at: Vector2, radius: float, color: Color) -> void:
	var points: PackedVector2Array = []
	for i: int in 10:
		points.append(at + Vector2.from_angle(TAU * i / 10.0 - PI * 0.5) * radius * (1.0 if i % 2 == 0 else 0.45))
	canvas.draw_colored_polygon(points, color)

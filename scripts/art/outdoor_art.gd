class_name OutdoorArt
extends SceneryBlock
## Outdoor places other than the shopping streets. The skyline behind stays visible where there is no wall.

@export_enum("rail", "factory", "refinery", "highway", "old_town", "roof", "dock", "deck", "compound", "bridge", "shaft") var theme: String = "factory"


func _paint() -> void:
	call("_paint_" + theme)


func _puddles(count: int, color: Color) -> void:
	for i: int in count:
		var at: Vector2 = Vector2(_rng.randf_range(60, width - 60), _rng.randf_range(700, 1040))
		ink.draw_colored_polygon(FigureArt._oval(at, Vector2(_rng.randf_range(50, 150), _rng.randf_range(7, 15))), Color(color, 0.14))


## Under the elevated railway.
func _paint_rail() -> void:
	ink.draw_rect(Rect2(0, 420, width, BACK_EDGE - 420), Color(0.2, 0.17, 0.24))
	for i: int in 5:
		_poster(Vector2(70 + i * 320, 460), Color.from_hsv(_rng.randf(), 0.5, 0.6))
		ink.draw_line(Vector2(180 + i * 320, 590), Vector2(300 + i * 320, 470 + _rng.randf_range(0, 50)), Color.from_hsv(_rng.randf(), 0.7, 0.85, 0.6), 11.0)
	_floor(Color(0.29, 0.27, 0.32), 190.0)
	InkArt.box(ink, Rect2(-4, 60, width + 8, 96), Color(0.32, 0.36, 0.42), 7.0)
	for i: int in int(width / 90.0) + 1:
		ink.draw_line(Vector2(i * 90.0, 64), Vector2(i * 90.0 + 45, 152), InkArt.INK, 7.0)
		ink.draw_line(Vector2(i * 90.0 + 90, 64), Vector2(i * 90.0 + 45, 152), InkArt.INK, 7.0)
	InkArt.box(ink, Rect2(-4, 28, width + 8, 36), Color(0.42, 0.3, 0.24), 6.0)
	for x: float in [width * 0.12, width * 0.62]:
		InkArt.box(ink, Rect2(x, 150, 64, BACK_EDGE - 100), Color(0.36, 0.4, 0.46), 7.0)
		for i: int in 8:
			ink.draw_circle(Vector2(x + 14 + (i % 2) * 36, 180 + int(i / 2.0) * 110), 6.0, InkArt.INK)
		ink.draw_rect(Rect2(x, 150, 20, BACK_EDGE - 100), Color(InkArt.INK, 0.3))
	_puddles(6, Color(0.6, 0.7, 1.0))
	InkArt.glow(ink, Vector2(width * 0.4, 200), 150.0, Color(1.0, 0.75, 0.4, 0.4))


func _paint_factory() -> void:
	var x: float = 0.0
	while x < width - 50.0:
		var size: float = minf(_rng.randf_range(420, 620), width - x)
		var top: float = _rng.randf_range(150, 270)
		var wall: Color = Color(0.4, 0.28, 0.24).lerp(Color(0.3, 0.32, 0.34), _rng.randf())
		if _rng.randf() < 0.7:
			var stack: float = x + size * _rng.randf_range(0.2, 0.7)
			InkArt.box(ink, Rect2(stack, -200, 64, top + 220), wall.darkened(0.2), 6.0)
			for i: int in 4:
				ink.draw_circle(Vector2(stack + 40 + i * 26, -230 - i * 34), 40.0 + i * 14.0, Color(0.6, 0.55, 0.55, 0.28))
		InkArt.box(ink, Rect2(x, top, size, BACK_EDGE - top), wall, 6.0)
		for i: int in int(size / 130.0):
			InkArt.shape(ink, PackedVector2Array([Vector2(x + i * 130, top), Vector2(x + i * 130, top - 74), Vector2(x + 130 + i * 130, top)]), wall.lightened(0.08), 5.0)
			InkArt.box(ink, Rect2(x + 22 + i * 130, top + 40, 86, 74), Color(1.0, 0.65, 0.25) if _rng.randf() < 0.5 else Color(0.16, 0.16, 0.22), 5.0)
			ink.draw_line(Vector2(x + 65 + i * 130, top + 40), Vector2(x + 65 + i * 130, top + 114), InkArt.INK, 4.0)
		InkArt.box(ink, Rect2(x + size * 0.25, 420, size * 0.5, BACK_EDGE - 420), wall.darkened(0.4), 6.0)
		x += size
	_sign(Vector2(width * 0.5, 390), ["RIVERSIDE STEEL", "PLANT %d" % (variant % 5 + 1), "NO NAKED FLAMES"][variant % 3], 42, Color(1.0, 0.75, 0.35), Color(0.18, 0.14, 0.14))
	_floor(Color(0.34, 0.3, 0.29), 240.0)
	_puddles(6, Color(1.0, 0.6, 0.3))


func _paint_refinery() -> void:
	for i: int in 3:
		var x: float = 210.0 + i * width / 3.0
		ink.draw_circle(Vector2(x, 370), 170.0, InkArt.INK)
		ink.draw_circle(Vector2(x, 370), 162.0, Color(0.55, 0.52, 0.48).darkened(0.15 * (i % 2)))
		ink.draw_rect(Rect2(x - 162, 370, 324, BACK_EDGE - 370), Color(0.48, 0.45, 0.42).darkened(0.15 * (i % 2)))
		for y: float in [370.0, 480.0]:
			ink.draw_line(Vector2(x - 164, y), Vector2(x + 164, y), InkArt.INK, 7.0)
		ink.draw_line(Vector2(x + 210, 616), Vector2(x + 210, 40), InkArt.INK, 34.0)
		ink.draw_line(Vector2(x + 210, 616), Vector2(x + 210, 40), Color(0.62, 0.36, 0.2), 24.0)
		if i == 1:
			InkArt.glow(ink, Vector2(x + 210, 0), 130.0, Color(1.0, 0.5, 0.15, 0.8))
			InkArt.shape(ink, PackedVector2Array([Vector2(x + 190, 40), Vector2(x + 180, -30), Vector2(x + 214, -100), Vector2(x + 238, -24), Vector2(x + 230, 40)]), Color(1.0, 0.7, 0.2), 0.0)
	_pipes(540, Color(0.5, 0.5, 0.42))
	_floor(Color(0.36, 0.32, 0.3), 200.0)
	_puddles(7, Color(1.0, 0.6, 0.3))


## Passes behind a moving lorry, so it has no floor detail that would look frozen.
func _paint_highway() -> void:
	ink.draw_rect(Rect2(0, 380, width, 120), Color(0.2, 0.18, 0.26))
	for i: int in 5:
		var x: float = i * width / 5.0
		var height: float = _rng.randf_range(120, 260)
		InkArt.box(ink, Rect2(x, 430 - height, width / 5.0 - 50, height + 60), Color(0.24, 0.2, 0.3), 5.0)
		for k: int in 5:
			ink.draw_rect(Rect2(x + 24 + k * 46, 460 - height, 22, 26), Color(1.0, 0.75, 0.4, 0.75))
	InkArt.box(ink, Rect2(0, 480, width, 80), Color(0.5, 0.48, 0.5), 6.0)
	for i: int in int(width / 100.0):
		InkArt.box(ink, Rect2(i * 100.0, 495, 46, 26), Color(0.9, 0.7, 0.25), 3.0)
	ink.draw_rect(Rect2(0, 560, width, 920), Color(0.2, 0.19, 0.25))
	for i: int in 4:
		ink.draw_rect(Rect2(i * width / 4.0, 1046, 220, 16), Color(0.92, 0.85, 0.6))
	for x: float in [width * 0.1, width * 0.6]:
		InkArt.box(ink, Rect2(x, 60, 18, 430), Color(0.3, 0.3, 0.38), 5.0)
		InkArt.glow(ink, Vector2(x + 60, 74), 110.0, Color(1.0, 0.8, 0.5, 0.6))
		ink.draw_line(Vector2(x + 9, 66), Vector2(x + 80, 66), InkArt.INK, 12.0)


## Mabullet's old neighbourhood: boarded windows and a wall for the dead.
func _paint_old_town() -> void:
	var x: float = 0.0
	while x < width - 50.0:
		var size: float = minf(_rng.randf_range(330, 470), width - x)
		var top: float = _rng.randf_range(40, 190)
		var wall: Color = [Color(0.4, 0.27, 0.25), Color(0.32, 0.31, 0.3), Color(0.36, 0.33, 0.25)][_rng.randi() % 3]
		InkArt.box(ink, Rect2(x, top, size, BACK_EDGE - top), wall, 6.0)
		ink.draw_rect(Rect2(x, top, size * 0.18, BACK_EDGE - top), Color(InkArt.INK, 0.25))
		for row: int in 3:
			for column: int in 3:
				var rect: Rect2 = Rect2(x + size * (column + 0.5) / 3.0 - 33, top + 40 + row * 125, 66, 84)
				if rect.end.y > 440.0:
					continue
				InkArt.box(ink, rect, Color(0.09, 0.09, 0.13), 5.0)
				if _rng.randf() < 0.6:
					for k: int in 2:
						ink.draw_line(rect.position + Vector2(-6, 14 + k * 38), rect.position + Vector2(72, 30 + k * 34), InkArt.INK, 22.0)
						ink.draw_line(rect.position + Vector2(-6, 14 + k * 38), rect.position + Vector2(72, 30 + k * 34), Color(0.55, 0.42, 0.28), 14.0)
		InkArt.shape(ink, PackedVector2Array([Vector2(x + size * 0.36, 616), Vector2(x + size * 0.36, 470), Vector2(x + size * 0.64, 470), Vector2(x + size * 0.64, 616)]), wall.darkened(0.5), 6.0)
		for i: int in 3:
			InkArt.box(ink, Rect2(x + size * 0.3 - i * 9, 590 + i * 14, size * 0.4 + i * 18, 14), Color(0.5, 0.48, 0.5), 4.0)
		ink.draw_polyline(PackedVector2Array([Vector2(x + 26, 590), Vector2(x + 50, 520), Vector2(x + 72, 585), Vector2(x + 96, 516), Vector2(x + 104, 590)]), Color(0.92, 0.15, 0.22, 0.75), 9.0)
		x += size
	_floor(Color(0.3, 0.29, 0.32), 150.0)
	# Candles for people who did not come home.
	var shrine: float = width * _rng.randf_range(0.3, 0.7)
	for i: int in 7:
		var at: Vector2 = Vector2(shrine + (i - 3) * 24, 640 + (i % 2) * 9)
		InkArt.box(ink, Rect2(at.x - 6, at.y - 22, 12, 22), Color(0.92, 0.88, 0.78), 2.5)
		InkArt.glow(ink, at + Vector2(0, -32), 26.0, Color(1.0, 0.75, 0.3, 0.8))
	_puddles(4, Color(0.6, 0.7, 0.9))


func _paint_roof() -> void:
	InkArt.box(ink, Rect2(-4, 540, width + 8, BACK_EDGE - 540), Color(0.4, 0.33, 0.36), 6.0)
	InkArt.box(ink, Rect2(-10, 522, width + 20, 26), Color(0.52, 0.45, 0.47), 5.0)
	_floor(Color(0.3, 0.29, 0.36), 260.0)
	match variant % 3:
		0:
			var x: float = width * 0.5
			for leg: float in [-90.0, 90.0]:
				ink.draw_line(Vector2(x + leg, 530), Vector2(x + leg * 0.8, 250), InkArt.INK, 18.0)
			InkArt.box(ink, Rect2(x - 130, 40, 260, 220), Color(0.5, 0.32, 0.22), 7.0)
			for i: int in 5:
				ink.draw_line(Vector2(x - 130, 70 + i * 42), Vector2(x + 130, 70 + i * 42), InkArt.INK, 5.0)
			InkArt.shape(ink, PackedVector2Array([Vector2(x - 150, 44), Vector2(x, -70), Vector2(x + 150, 44)]), Color(0.42, 0.26, 0.2), 7.0)
		1:
			InkArt.box(ink, Rect2(width * 0.25, 330, 300, 214), Color(0.46, 0.38, 0.38), 6.0)
			InkArt.box(ink, Rect2(width * 0.25 + 100, 390, 100, 154), Color(0.24, 0.2, 0.24), 6.0)
			for i: int in 3:
				ink.draw_line(Vector2(width * 0.7 + i * 50, 526), Vector2(width * 0.7 + i * 50, 300 - i * 40), InkArt.INK, 7.0)
				ink.draw_line(Vector2(width * 0.7 - 30 + i * 50, 340 - i * 40), Vector2(width * 0.7 + 30 + i * 50, 340 - i * 40), InkArt.INK, 5.0)
		2:
			var board: Rect2 = Rect2(width * 0.2, 130, width * 0.55, 270)
			for i: int in 4:
				ink.draw_line(Vector2(board.position.x + 40 + i * board.size.x * 0.3, 400), Vector2(board.position.x + 40 + i * board.size.x * 0.3, 530), InkArt.INK, 13.0)
			InkArt.glow(ink, board.get_center(), 420.0, Color(1.0, 0.35, 0.5, 0.25))
			InkArt.box(ink, board, Color(0.2, 0.08, 0.2), 8.0)
			InkArt.text(ink, board.get_center() + Vector2(0, 26), ["SLEEP IS FOR", "THE HONEST"][variant % 2], 76, Color(1.0, 0.5, 0.6), 0, board.size.x)
	for i: int in 3:
		var x: float = _rng.randf_range(40, width - 160)
		InkArt.box(ink, Rect2(x, 560, 110, 66), Color(0.56, 0.58, 0.64), 5.0)
		ink.draw_circle(Vector2(x + 55, 593), 22.0, Color(0.3, 0.32, 0.38))
	_puddles(5, Color(1.0, 0.5, 0.7))


func _paint_dock() -> void:
	ink.draw_rect(Rect2(0, 330, width, BACK_EDGE - 330), Color(0.12, 0.24, 0.34))
	for i: int in 16:
		var at: Vector2 = Vector2(_rng.randf_range(0, width - 120), _rng.randf_range(350, 520))
		ink.draw_line(at, at + Vector2(_rng.randf_range(40, 130), 0), Color(0.5, 0.75, 0.85, 0.35), 4.0)
	var crane: float = width * 0.72
	for leg: float in [-80.0, 80.0]:
		ink.draw_line(Vector2(crane + leg, 616), Vector2(crane + leg * 0.4, 60), InkArt.INK, 28.0)
		ink.draw_line(Vector2(crane + leg, 616), Vector2(crane + leg * 0.4, 60), Color(0.85, 0.6, 0.18), 18.0)
	for y: float in [200.0, 340.0, 470.0]:
		ink.draw_line(Vector2(crane - 60, y), Vector2(crane + 60, y), InkArt.INK, 11.0)
	ink.draw_line(Vector2(crane - 430, 40), Vector2(crane + 200, 60), InkArt.INK, 34.0)
	ink.draw_line(Vector2(crane - 430, 40), Vector2(crane + 200, 60), Color(0.85, 0.6, 0.18), 23.0)
	ink.draw_line(Vector2(crane - 350, 50), Vector2(crane - 350, 210), InkArt.INK, 5.0)
	for i: int in 3:
		for row: int in 1 + _rng.randi() % 2:
			var color: Color = [Color(0.72, 0.3, 0.2), Color(0.2, 0.45, 0.55), Color(0.75, 0.6, 0.22), Color(0.35, 0.5, 0.35)][_rng.randi() % 4]
			var rect: Rect2 = Rect2(30 + i * 350, BACK_EDGE - 150 - row * 150, 320, 150)
			InkArt.box(ink, rect, color, 6.0)
			for k: int in 13:
				ink.draw_line(rect.position + Vector2(18 + k * 24, 10), rect.position + Vector2(18 + k * 24, 140), Color(InkArt.INK, 0.3), 5.0)
	_floor(Color(0.36, 0.32, 0.3), 80.0)
	_puddles(7, Color(0.5, 0.85, 1.0))


func _paint_deck() -> void:
	ink.draw_rect(Rect2(0, 420, width, BACK_EDGE - 420), Color(0.1, 0.2, 0.3))
	InkArt.box(ink, Rect2(width * 0.12, 80, width * 0.42, BACK_EDGE - 80), Color(0.8, 0.8, 0.78), 7.0)
	ink.draw_rect(Rect2(width * 0.12, 80, width * 0.06, BACK_EDGE - 80), Color(0.52, 0.53, 0.6))
	for row: int in 3:
		for i: int in 5:
			ink.draw_circle(Vector2(width * 0.2 + i * 100, 170 + row * 130), 34.0, InkArt.INK)
			ink.draw_circle(Vector2(width * 0.2 + i * 100, 170 + row * 130), 26.0, Color(1.0, 0.82, 0.5) if _rng.randf() < 0.45 else Color(0.2, 0.3, 0.4))
	InkArt.box(ink, Rect2(width * 0.64, 120, 150, 330), Color(0.65, 0.18, 0.16), 7.0)
	InkArt.box(ink, Rect2(width * 0.64, 160, 150, 50), Color(0.92, 0.9, 0.86), 5.0)
	for i: int in int(width / 110.0) + 1:
		ink.draw_line(Vector2(i * 110.0, 470), Vector2(i * 110.0, 612), InkArt.INK, 9.0)
	for y: float in [476.0, 540.0]:
		ink.draw_line(Vector2(0, y), Vector2(width, y), InkArt.INK, 9.0)
		ink.draw_line(Vector2(0, y), Vector2(width, y), Color(0.85, 0.86, 0.9), 4.0)
	_floor(Color(0.34, 0.42, 0.42), 120.0)
	_puddles(6, Color(0.6, 0.85, 1.0))


func _paint_compound() -> void:
	InkArt.box(ink, Rect2(-4, 200, width + 8, BACK_EDGE - 200), Color(0.34, 0.36, 0.36), 7.0)
	for i: int in int(width / 200.0) + 1:
		ink.draw_line(Vector2(i * 200.0, 204), Vector2(i * 200.0, 612), Color(InkArt.INK, 0.45), 5.0)
	for i: int in int(width / 34.0) + 1:
		ink.draw_arc(Vector2(i * 34.0, 184), 22.0, 0.0, TAU, 12, Color(0.65, 0.68, 0.74), 3.0)
	var tower: float = width * (0.25 if variant % 2 == 0 else 0.7)
	InkArt.box(ink, Rect2(tower - 70, 60, 140, BACK_EDGE - 60), Color(0.28, 0.3, 0.31), 7.0)
	InkArt.box(ink, Rect2(tower - 110, -60, 220, 130), Color(0.38, 0.4, 0.4), 7.0)
	InkArt.box(ink, Rect2(tower - 86, -36, 172, 60), Color(1.0, 0.9, 0.55), 5.0)
	ink.draw_colored_polygon(PackedVector2Array([Vector2(tower - 40, 0), Vector2(tower + 40, 0), Vector2(tower + 420, 900), Vector2(tower - 60, 900)]), Color(1.0, 0.95, 0.7, 0.07))
	_sign(Vector2(width * 0.48, 380), ["KEEP OUT", "ARMED RESPONSE", "NO WAY BACK"][variant % 3], 46, Color(0.98, 0.85, 0.3), Color(0.14, 0.13, 0.14))
	_floor(Color(0.29, 0.31, 0.32), 210.0)
	_puddles(6, Color(0.9, 0.9, 0.7))


func _paint_bridge() -> void:
	ink.draw_rect(Rect2(0, 440, width, BACK_EDGE - 440), Color(0.1, 0.16, 0.26))
	for i: int in 3:
		var x: float = i * width / 2.0
		InkArt.box(ink, Rect2(x - 32, -400, 64, BACK_EDGE + 400), Color(0.5, 0.22, 0.22), 7.0)
	for i: int in 9:
		var t: float = i / 8.0
		var sag: float = 60.0 + 340.0 * (1.0 - pow(absf(fmod(t * 2.0, 1.0) * 2.0 - 1.0), 2.0))
		ink.draw_line(Vector2(t * width, sag), Vector2(t * width, 520), Color(InkArt.INK, 0.9), 6.0)
	for half: int in 2:
		var points: PackedVector2Array = []
		for i: int in 13:
			var t: float = i / 12.0
			points.append(Vector2((half + t) * width * 0.5, 60.0 + 340.0 * (1.0 - pow(absf(t * 2.0 - 1.0), 2.0))))
		ink.draw_polyline(points, InkArt.INK, 20.0)
		ink.draw_polyline(points, Color(0.62, 0.28, 0.27), 11.0)
	InkArt.box(ink, Rect2(-4, 520, width + 8, 22), Color(0.5, 0.22, 0.22), 5.0)
	for i: int in int(width / 60.0) + 1:
		ink.draw_line(Vector2(i * 60.0, 540), Vector2(i * 60.0, 612), InkArt.INK, 8.0)
	_floor(Color(0.24, 0.24, 0.3), 0.0)
	for i: int in int(width / 320.0):
		ink.draw_rect(Rect2(i * 320 + 60, 836, 170, 14), Color(0.85, 0.78, 0.5, 0.6))
	_puddles(8, Color(0.7, 0.8, 1.0))


## Slides past the lift. Its height is one period of the loop.
func _paint_shaft() -> void:
	ink.draw_rect(Rect2(0, 0, width, 1200), Color(0.13, 0.13, 0.18))
	for row: int in 3:
		var y: float = row * 400.0
		InkArt.box(ink, Rect2(-4, y, width + 8, 46), Color(0.3, 0.3, 0.36), 6.0)
		for i: int in 5:
			var x: float = 60.0 + i * width / 5.0
			InkArt.box(ink, Rect2(x, y + 110, 180, 220), Color(0.22, 0.23, 0.3), 5.0)
			ink.draw_circle(Vector2(x + 90, y + 84), 11.0, Color(1.0, 0.75, 0.35))
	for x: float in [width * 0.06, width * 0.5, width * 0.94]:
		ink.draw_line(Vector2(x, 0), Vector2(x, 1200), InkArt.INK, 34.0)
		ink.draw_line(Vector2(x, 0), Vector2(x, 1200), Color(0.45, 0.47, 0.54), 20.0)

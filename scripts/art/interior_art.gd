class_name InteriorArt
extends SceneryBlock
## Rooms. Every theme has its own walls, furniture, light and floor.

@export_enum(
	"pawnshop", "warehouse", "cells", "club_hall", "ring", "foundry", "records", "corridor", "casino", "vault", "lounge", "bunker",
	"garage", "lobby", "penthouse"
) var theme: String = "warehouse"
## Burning rooms glow, with flames along the wall.
@export var is_burning: bool = false:
	set(value):
		is_burning = value
		queue_redraw()


func _paint() -> void:
	call("_paint_" + theme)
	if is_burning:
		_fire()


func _paint_pawnshop() -> void:
	_wall(Color(0.34, 0.3, 0.24), 70.0)
	_floor(Color(0.36, 0.26, 0.2), 90.0)
	_skirting(Color(0.24, 0.17, 0.13))
	for row: int in 3:
		var y: float = 190.0 + row * 120.0
		InkArt.box(ink, Rect2(60, y, width - 420, 14), Color(0.5, 0.34, 0.22), 4.0)
		var x: float = 80.0
		while x < width - 430.0:
			var size: Vector2 = Vector2(_rng.randf_range(28, 76), _rng.randf_range(30, 88))
			var color: Color = Color.from_hsv(_rng.randf(), 0.45, 0.6)
			match _rng.randi() % 4:
				0:
					ink.draw_circle(Vector2(x + size.x * 0.5, y - 30), 28.0, InkArt.INK)
					ink.draw_circle(Vector2(x + size.x * 0.5, y - 30), 23.0, Color(0.9, 0.86, 0.74))
					ink.draw_line(Vector2(x + size.x * 0.5, y - 30), Vector2(x + size.x * 0.5 + 11, y - 40), InkArt.INK, 4.0)
				1:
					InkArt.box(ink, Rect2(x, y - size.y * 0.7, size.x, size.y * 0.7), color, 4.0)
					ink.draw_circle(Vector2(x + size.x * 0.5, y - size.y * 0.35), size.y * 0.2, color.darkened(0.4))
				_:
					InkArt.box(ink, Rect2(x, y - size.y, size.x, size.y), color, 4.0)
			x += size.x + _rng.randf_range(12, 40)
	InkArt.box(ink, Rect2(width - 330, 180, 230, 330), Color(0.12, 0.14, 0.22), 7.0)
	for i: int in 7:
		ink.draw_line(Vector2(width - 310 + i * 32, 184), Vector2(width - 310 + i * 32, 506), Color(0.6, 0.62, 0.7), 7.0)
	_sign(Vector2(width - 215, 150), "MOREAU LOANS", 32, Color(1.0, 0.8, 0.35))
	_hanging_lamp(500, 60, Color(1.0, 0.85, 0.55))
	_hanging_lamp(1150, 60, Color(1.0, 0.85, 0.55))


func _paint_warehouse() -> void:
	_wall(Color(0.2, 0.24, 0.3), 46.0)
	_floor(Color(0.3, 0.31, 0.34), 260.0)
	for x: float in [30.0, width * 0.5 - 20.0]:
		InkArt.box(ink, Rect2(x, -400, 40, BACK_EDGE + 400), Color(0.55, 0.35, 0.18), 5.0)
	for bay: int in 2:
		var left: float = 110.0 + bay * width * 0.5
		var size: float = width * 0.5 - 200.0
		for row: int in 3:
			var y: float = 250.0 + row * 122.0
			var x: float = left + 10.0
			while x < left + size - 90.0:
				var box: Vector2 = Vector2(_rng.randf_range(70, 130), _rng.randf_range(50, 92))
				if _rng.randf() < 0.8:
					InkArt.box(ink, Rect2(x, y - box.y, box.x, box.y), Color(0.62, 0.46, 0.3).darkened(_rng.randf_range(0.0, 0.35)), 4.0)
					ink.draw_line(Vector2(x + box.x * 0.5, y - box.y), Vector2(x + box.x * 0.5, y), Color(0.8, 0.66, 0.45, 0.6), 9.0)
				x += box.x + 10.0
			InkArt.box(ink, Rect2(left, y, size, 16), Color(0.8, 0.45, 0.16), 4.0)
		for x: float in [left, left + size]:
			InkArt.box(ink, Rect2(x - 9, 130, 18, BACK_EDGE - 130), Color(0.25, 0.35, 0.55), 4.0)
	_sign(Vector2(width * 0.5, 70), "BAY %d" % (variant % 9 + 1), 48, Color(0.95, 0.85, 0.5), Color(0.2, 0.22, 0.28))
	for i: int in int(width / 90.0):
		ink.draw_colored_polygon(PackedVector2Array([Vector2(i * 90, 1040), Vector2(i * 90 + 45, 1040), Vector2(i * 90 + 25, 1062), Vector2(i * 90 - 20, 1062)]), Color(0.9, 0.72, 0.2, 0.6))
	_hanging_lamp(width * 0.27, 20, Color(0.75, 0.9, 1.0))
	_hanging_lamp(width * 0.76, 20, Color(0.75, 0.9, 1.0))


func _paint_cells() -> void:
	_wall(Color(0.24, 0.27, 0.27), 60.0)
	_floor(Color(0.27, 0.28, 0.3), 200.0)
	_pipes(70, Color(0.45, 0.4, 0.35))
	for i: int in 3:
		var x: float = 90.0 + i * width / 3.0
		InkArt.box(ink, Rect2(x, 220, 330, BACK_EDGE - 220), Color(0.1, 0.11, 0.15), 8.0)
		InkArt.box(ink, Rect2(x + 40, 510, 170, 30), Color(0.35, 0.36, 0.42), 4.0)
		for bar: int in 9:
			ink.draw_line(Vector2(x + 20 + bar * 36, 224), Vector2(x + 20 + bar * 36, 612), InkArt.INK, 15.0)
			ink.draw_line(Vector2(x + 20 + bar * 36, 224), Vector2(x + 20 + bar * 36, 612), Color(0.5, 0.53, 0.58), 8.0)
		InkArt.box(ink, Rect2(x + 260, 400, 50, 46), Color(0.6, 0.5, 0.28), 4.0)
		_sign(Vector2(x + 165, 196), "%02d" % (variant * 3 + i), 34, Color(0.9, 0.9, 0.85), Color(0.3, 0.12, 0.12))
	_hanging_lamp(width * 0.5, 40, Color(1.0, 0.75, 0.5))


func _paint_club_hall() -> void:
	_wall(Color(0.28, 0.13, 0.17), 80.0)
	_floor(Color(0.2, 0.16, 0.2), 130.0)
	_pipes(40, Color(0.35, 0.3, 0.36))
	for i: int in 5:
		_poster(Vector2(90 + i * 310 + _rng.randf_range(-20, 20), 190), Color.from_hsv(_rng.randf(), 0.55, 0.7))
	for i: int in 6:
		var x: float = 60.0 + i * width / 6.0
		if (i + variant) % 3 == 0:
			InkArt.box(ink, Rect2(x, 330, 180, BACK_EDGE - 330), Color(0.12, 0.08, 0.1), 7.0)
			InkArt.glow(ink, Vector2(x + 90, 340), 120.0, Color(1.0, 0.25, 0.3, 0.4))
		else:
			for k: int in 3:
				InkArt.box(ink, Rect2(x + k * 66, 370, 66, BACK_EDGE - 370), Color(0.3, 0.36, 0.44), 5.0)
				for line: int in 3:
					ink.draw_line(Vector2(x + 14 + k * 66, 392 + line * 10), Vector2(x + 52 + k * 66, 392 + line * 10), InkArt.INK, 3.0)
	_sign(Vector2(width * 0.5, 160), "THE PIT  >>", 46, Color(1.0, 0.4, 0.4))
	_hanging_lamp(width * 0.3, -10, Color(1.0, 0.4, 0.4))
	_hanging_lamp(width * 0.8, -10, Color(1.0, 0.7, 0.4))


## The crowd stands behind the cage.
func _paint_ring() -> void:
	_wall(Color(0.1, 0.07, 0.12))
	for row: int in 3:
		var y: float = 330.0 + row * 95.0
		for i: int in int(width / 74.0) + 1:
			var at: Vector2 = Vector2(i * 74.0 + (37.0 if row % 2 == 1 else 0.0) + _rng.randf_range(-9, 9), y + _rng.randf_range(-14, 14))
			var color: Color = Color.from_hsv(_rng.randf(), 0.35, 0.2 + row * 0.09)
			ink.draw_colored_polygon(PackedVector2Array([at + Vector2(-36, 110), at + Vector2(-28, 30), at + Vector2(28, 30), at + Vector2(36, 110)]), color)
			ink.draw_circle(at, 25.0, Color(0.42, 0.3, 0.24).darkened(0.45 - row * 0.1))
			if _rng.randf() < 0.35:
				ink.draw_line(at + Vector2(24, 40), at + Vector2(38, -46), color, 15.0)
				ink.draw_circle(at + Vector2(38, -50), 10.0, Color(0.42, 0.3, 0.24).darkened(0.45 - row * 0.1))
	for i: int in int(width / 46.0) + 1:
		ink.draw_line(Vector2(i * 46.0, 180), Vector2(i * 46.0 + 46, 612), Color(0.75, 0.78, 0.85, 0.35), 3.0)
		ink.draw_line(Vector2(i * 46.0 + 46, 180), Vector2(i * 46.0, 612), Color(0.75, 0.78, 0.85, 0.35), 3.0)
	for i: int in 5:
		InkArt.box(ink, Rect2(i * width / 4.0 - 10, 160, 20, BACK_EDGE - 160), Color(0.7, 0.16, 0.18), 5.0)
	InkArt.box(ink, Rect2(-4, 160, width + 8, 18), Color(0.7, 0.16, 0.18), 5.0)
	_floor(Color(0.56, 0.5, 0.42), 0.0)
	ink.draw_arc(Vector2(width * 0.5, 840), 300.0, 0.0, TAU, 40, Color(0.6, 0.12, 0.14, 0.35), 16.0)
	for i: int in 9:
		ink.draw_colored_polygon(FigureArt._oval(Vector2(_rng.randf_range(0, width), _rng.randf_range(680, 1030)), Vector2(_rng.randf_range(20, 70), 9)), Color(0.35, 0.12, 0.1, 0.35))
	for x: float in [width * 0.2, width * 0.5, width * 0.8]:
		ink.draw_colored_polygon(PackedVector2Array([Vector2(x - 24, -400), Vector2(x + 24, -400), Vector2(x + 250, 900), Vector2(x - 250, 900)]), Color(1.0, 0.92, 0.7, 0.08))


func _paint_foundry() -> void:
	_wall(Color(0.27, 0.16, 0.14), 64.0)
	_floor(Color(0.24, 0.2, 0.21), 150.0)
	_pipes(60, Color(0.5, 0.32, 0.2))
	for i: int in 2:
		var x: float = 160.0 + i * width * 0.5
		InkArt.glow(ink, Vector2(x + 200, 430), 330.0, Color(1.0, 0.45, 0.1, 0.55))
		InkArt.box(ink, Rect2(x, 220, 400, BACK_EDGE - 220), Color(0.32, 0.3, 0.33), 7.0)
		InkArt.shape(ink, PackedVector2Array([Vector2(x + 70, 560), Vector2(x + 70, 400), Vector2(x + 130, 330), Vector2(x + 270, 330), Vector2(x + 330, 400), Vector2(x + 330, 560)]), Color(1.0, 0.55, 0.12), 7.0)
		ink.draw_colored_polygon(PackedVector2Array([Vector2(x + 110, 556), Vector2(x + 120, 440), Vector2(x + 190, 380), Vector2(x + 285, 450), Vector2(x + 290, 556)]), Color(1.0, 0.88, 0.4))
		ink.draw_line(Vector2(x + 200, 220), Vector2(x + 200, -400), InkArt.INK, 66.0)
		ink.draw_line(Vector2(x + 200, 220), Vector2(x + 200, -400), Color(0.4, 0.36, 0.38), 52.0)
	for i: int in 6:
		ink.draw_colored_polygon(FigureArt._oval(Vector2(_rng.randf_range(80, width - 80), _rng.randf_range(690, 1040)), Vector2(110, 14)), Color(1.0, 0.5, 0.15, 0.13))


func _paint_records() -> void:
	_wall(Color(0.36, 0.42, 0.42), 100.0)
	_floor(Color(0.32, 0.36, 0.4), 110.0)
	_skirting(Color(0.22, 0.27, 0.3))
	var x: float = 40.0
	while x < width - 100.0:
		if _rng.randf() < 0.7:
			for k: int in 3:
				PropArt.paint(ink, Transform2D(0.0, Vector2(1.15, 1.15), 0.0, Vector2(x + 60 + k * 112, 606)), "cabinet", _rng.randf() < 0.5)
			ink.draw_set_transform_matrix(Transform2D.IDENTITY)
			x += 380.0
		else:
			InkArt.box(ink, Rect2(x + 20, 190, 260, 190), Color(0.14, 0.2, 0.3), 7.0)
			for i: int in 6:
				ink.draw_line(Vector2(x + 24, 210 + i * 30), Vector2(x + 276, 210 + i * 30), Color(0.6, 0.68, 0.74, 0.7), 8.0)
			x += 320.0
	_sign(Vector2(width * 0.5, 120), "RECORDS %s" % ["A-F", "G-M", "N-S", "T-Z"][variant % 4], 40, Color(0.95, 0.95, 0.9), Color(0.15, 0.22, 0.4))
	_hanging_lamp(width * 0.22, 10, Color(0.85, 0.95, 1.0))
	_hanging_lamp(width * 0.78, 10, Color(0.85, 0.95, 1.0))


func _paint_corridor() -> void:
	_wall(Color(0.22, 0.27, 0.4), 120.0)
	ink.draw_rect(Rect2(0, 360, width, 90), Color(0.13, 0.18, 0.32))
	ink.draw_line(Vector2(0, 360), Vector2(width, 360), Color(0.85, 0.75, 0.35), 8.0)
	_floor(Color(0.4, 0.42, 0.47), 120.0)
	_skirting(Color(0.12, 0.15, 0.25))
	for i: int in 3:
		var x: float = 130.0 + i * width / 3.0
		InkArt.box(ink, Rect2(x, 250, 200, BACK_EDGE - 250), Color(0.45, 0.35, 0.28), 6.0)
		InkArt.box(ink, Rect2(x + 36, 285, 128, 100), Color(0.65, 0.8, 0.88), 5.0)
		ink.draw_circle(Vector2(x + 172, 450), 9.0, Color(0.9, 0.78, 0.4))
		_sign(Vector2(x + 100, 236), ["HOMICIDE", "EVIDENCE", "BRIEFING", "ARMOURY"][(variant + i) % 4], 26, Color(0.92, 0.92, 0.9), Color(0.1, 0.13, 0.25))
	for x: float in [width * 0.18, width * 0.5, width * 0.82]:
		InkArt.box(ink, Rect2(x - 100, 60, 200, 22), Color(0.95, 1.0, 1.0), 4.0)
		InkArt.glow(ink, Vector2(x, 72), 150.0, Color(0.8, 0.95, 1.0, 0.35))


func _paint_casino() -> void:
	_wall(Color(0.36, 0.08, 0.14), 90.0)
	_floor(Color(0.42, 0.1, 0.18), 0.0)
	for i: int in int(width / 160.0):
		for row: int in 3:
			InkArt.shape(ink, FigureArt._oval(Vector2(i * 160.0 + row * 60, 700 + row * 130), Vector2(44 + row * 8, 14 + row * 3)), Color(0.85, 0.65, 0.25, 0.4), 0.0)
	for i: int in 4:
		var x: float = i * width / 4.0
		InkArt.box(ink, Rect2(x - 26, -400, 52, BACK_EDGE + 400), Color(0.85, 0.68, 0.32), 5.0)
		ink.draw_rect(Rect2(x - 26, -400, 15, BACK_EDGE + 400), Color(0.6, 0.42, 0.2))
		if (i + variant) % 2 == 0:
			for k: int in 3:
				_slot_machine(Vector2(x + 60 + k * 105, 612))
		else:
			InkArt.box(ink, Rect2(x + 60, 200, 290, 230), Color(0.2, 0.06, 0.12), 8.0)
			InkArt.box(ink, Rect2(x + 78, 218, 254, 194), Color.from_hsv(_rng.randf(), 0.4, 0.5), 4.0)
			ink.draw_circle(Vector2(x + 205, 330), 60.0, Color(0.95, 0.8, 0.4, 0.5))
	for x: float in [width * 0.3, width * 0.75]:
		for i: int in 9:
			var at: Vector2 = Vector2(x + (i - 4) * 26, 70 + (4 - absi(i - 4)) * 13)
			InkArt.glow(ink, at, 26.0, Color(1.0, 0.9, 0.6, 0.6))
			ink.draw_circle(at, 6.0, Color(1.0, 0.97, 0.85))
		InkArt.glow(ink, Vector2(x, 90), 220.0, Color(1.0, 0.85, 0.5, 0.35))


func _slot_machine(at: Vector2) -> void:
	InkArt.box(ink, Rect2(at.x - 44, at.y - 230, 88, 230), Color.from_hsv(_rng.randf(), 0.65, 0.65), 5.0)
	InkArt.box(ink, Rect2(at.x - 34, at.y - 190, 68, 54), Color(0.95, 0.94, 0.88), 4.0)
	for i: int in 3:
		ink.draw_circle(Vector2(at.x - 21 + i * 21, at.y - 163), 8.0, [Color(0.9, 0.2, 0.2), Color(0.95, 0.75, 0.2), Color(0.25, 0.65, 0.35)][_rng.randi() % 3])
	ink.draw_circle(Vector2(at.x, at.y - 212), 9.0, Color(1.0, 0.9, 0.4))
	ink.draw_line(at + Vector2(48, -150), at + Vector2(58, -190), InkArt.INK, 7.0)


func _paint_vault() -> void:
	_wall(Color(0.3, 0.32, 0.38), 0.0)
	_floor(Color(0.38, 0.39, 0.44), 100.0)
	for column: int in int(width / 66.0):
		for row: int in 7:
			var x: float = column * 66.0
			if x > width * 0.36 and x < width * 0.62:
				continue
			InkArt.box(ink, Rect2(x + 4, 120 + row * 68, 58, 60), Color(0.55, 0.52, 0.42).darkened(_rng.randf_range(0, 0.25)), 3.0)
			ink.draw_circle(Vector2(x + 33, 150 + row * 68), 6.0, InkArt.INK)
	var middle: Vector2 = Vector2(width * 0.5, 380)
	ink.draw_circle(middle, 226.0, InkArt.INK)
	ink.draw_circle(middle, 216.0, Color(0.5, 0.53, 0.6))
	ink.draw_circle(middle, 160.0, Color(0.42, 0.45, 0.52))
	for i: int in 12:
		ink.draw_circle(middle + Vector2.from_angle(TAU * i / 12.0) * 188.0, 13.0, Color(0.82, 0.68, 0.35))
	for i: int in 5:
		ink.draw_line(middle, middle + Vector2.from_angle(TAU * i / 5.0) * 104.0, InkArt.INK, 22.0)
		ink.draw_line(middle, middle + Vector2.from_angle(TAU * i / 5.0) * 100.0, Color(0.8, 0.82, 0.88), 12.0)


func _paint_lounge() -> void:
	_wall(Color(0.16, 0.13, 0.26), 0.0)
	for i: int in 3:
		var x: float = 60.0 + i * width / 3.0
		InkArt.box(ink, Rect2(x, 120, 400, 330), Color(0.1, 0.1, 0.24), 8.0)
		for k: int in 9:
			var height: float = _rng.randf_range(70, 250)
			ink.draw_rect(Rect2(x + 6 + k * 43, 446 - height, 40, height), Color(0.2, 0.17, 0.36))
			ink.draw_rect(Rect2(x + 16 + k * 43, 466 - height, 8, 12), Color(1.0, 0.82, 0.45))
		for side: float in [x - 24.0, x + 374.0]:
			InkArt.box(ink, Rect2(side, 90, 50, 420), Color(0.45, 0.12, 0.24), 5.0)
	_floor(Color(0.28, 0.14, 0.26), 0.0)
	_skirting(Color(0.7, 0.54, 0.28))
	_sign(Vector2(width * 0.5, 66), "PRIVATE TABLES", 34, Color(1.0, 0.82, 0.4), Color(0.2, 0.07, 0.16))


func _paint_bunker() -> void:
	_wall(Color(0.27, 0.3, 0.29), 0.0)
	for row: int in 5:
		ink.draw_line(Vector2(0, 60 + row * 125), Vector2(width, 60 + row * 125), Color(InkArt.INK, 0.4), 4.0)
		for i: int in 6:
			var x: float = i * width / 5.0 + (width * 0.1 if row % 2 == 1 else 0.0)
			ink.draw_line(Vector2(x, 60 + row * 125), Vector2(x, 185 + row * 125), Color(InkArt.INK, 0.4), 4.0)
	_floor(Color(0.29, 0.31, 0.32), 180.0)
	_pipes(20, Color(0.36, 0.42, 0.38))
	for x: float in [width * 0.2, width * 0.7]:
		InkArt.box(ink, Rect2(x, 230, 240, BACK_EDGE - 230), Color(0.36, 0.4, 0.38), 8.0)
		ink.draw_line(Vector2(x + 120, 236), Vector2(x + 120, 610), InkArt.INK, 5.0)
		for i: int in 7:
			ink.draw_colored_polygon(PackedVector2Array([Vector2(x + i * 36, 580), Vector2(x + 18 + i * 36, 580), Vector2(x + 6 + i * 36, 612), Vector2(x + maxf(i * 36 - 12, 0), 612)]), Color(0.95, 0.78, 0.2))
		ink.draw_circle(Vector2(x + 120, 200), 15.0, InkArt.INK)
		ink.draw_circle(Vector2(x + 120, 200), 11.0, Color(0.95, 0.25, 0.2))
		InkArt.glow(ink, Vector2(x + 120, 200), 110.0, Color(1.0, 0.2, 0.15, 0.4))
	_sign(Vector2(width * 0.5, 330), "SECTOR %d" % (variant % 7 + 1), 44, Color(0.85, 0.95, 0.85), Color(0.16, 0.2, 0.18))


## Where Mabullet and Victor began.
func _paint_garage() -> void:
	_wall(Color(0.42, 0.29, 0.2), 0.0)
	for i: int in 50:
		ink.draw_rect(Rect2(_rng.randf_range(0, width - 40), _rng.randf_range(-100, 580), 44, 15), Color(0.5, 0.35, 0.25, 0.7))
	_floor(Color(0.32, 0.3, 0.3), 220.0)
	for i: int in 2:
		var x: float = 90.0 + i * width * 0.5
		InkArt.box(ink, Rect2(x, 190, 470, BACK_EDGE - 190), Color(0.5, 0.53, 0.56), 7.0)
		for k: int in 9:
			ink.draw_line(Vector2(x, 235 + k * 42), Vector2(x + 470, 235 + k * 42), Color(InkArt.INK, 0.6), 5.0)
		InkArt.box(ink, Rect2(x + 520, 260, 200, 190), Color(0.36, 0.24, 0.18), 5.0)
		for k: int in 6:
			var tool_x: float = x + 540 + k * 30
			ink.draw_line(Vector2(tool_x, 285), Vector2(tool_x, 350 + (k * 17) % 50), InkArt.INK, 12.0)
			ink.draw_line(Vector2(tool_x, 285), Vector2(tool_x, 350 + (k * 17) % 50), Color(0.72, 0.74, 0.8), 6.0)
		InkArt.box(ink, Rect2(x + 500, 500, 240, 116), Color(0.62, 0.2, 0.16), 6.0)
		for k: int in 3:
			ink.draw_line(Vector2(x + 510, 530 + k * 28), Vector2(x + 730, 530 + k * 28), InkArt.INK, 4.0)
	_sign(Vector2(width * 0.5, 150), "CROSS & M.  AUTO REPAIR", 44, Color(0.95, 0.85, 0.6), Color(0.35, 0.12, 0.12))
	_hanging_lamp(width * 0.25, 10, Color(1.0, 0.8, 0.5))
	_hanging_lamp(width * 0.75, 10, Color(1.0, 0.8, 0.5))
	for i: int in 4:
		ink.draw_colored_polygon(FigureArt._oval(Vector2(_rng.randf_range(100, width - 100), _rng.randf_range(700, 1030)), Vector2(_rng.randf_range(50, 110), 16)), Color(0.08, 0.07, 0.1, 0.55))


func _paint_lobby() -> void:
	_wall(Color(0.6, 0.58, 0.56), 0.0)
	_floor(Color(0.52, 0.5, 0.52), 0.0)
	for i: int in int(width / 200.0):
		for row: int in 3:
			if (i + row) % 2 == 0:
				var y: float = 640.0 + row * 140.0
				ink.draw_colored_polygon(PackedVector2Array([Vector2(i * 200 - row * 60, y), Vector2(i * 200 + 200 - row * 60, y), Vector2(i * 200 + 140 - row * 60, y + 140), Vector2(i * 200 - 60 - row * 60, y + 140)]), Color(0.2, 0.18, 0.22, 0.45))
	for i: int in 4:
		var x: float = 40.0 + i * width / 4.0
		InkArt.box(ink, Rect2(x, -400, 74, BACK_EDGE + 400), Color(0.78, 0.75, 0.7), 6.0)
		ink.draw_rect(Rect2(x, -400, 22, BACK_EDGE + 400), Color(0.52, 0.47, 0.5))
		InkArt.box(ink, Rect2(x - 14, 560, 102, 56), Color(0.68, 0.64, 0.6), 5.0)
		if i % 2 == 0:
			InkArt.box(ink, Rect2(x + 130, 210, 210, 400), Color(0.7, 0.55, 0.28), 7.0)
			ink.draw_line(Vector2(x + 235, 214), Vector2(x + 235, 608), InkArt.INK, 6.0)
			InkArt.box(ink, Rect2(x + 190, 168, 90, 30), Color(0.12, 0.1, 0.12), 4.0)
			InkArt.text(ink, Vector2(x + 235, 194), str(30 + _rng.randi() % 20), 26, Color(1.0, 0.4, 0.3), 0, 90.0)
		else:
			InkArt.box(ink, Rect2(x + 130, 160, 210, 270), Color(0.55, 0.1, 0.15), 6.0)
			ink.draw_arc(Vector2(x + 235, 280), 52.0, 0.15 * PI, 0.85 * PI, 16, Color(0.95, 0.85, 0.7), 11.0)
			for k: int in 3:
				ink.draw_line(Vector2(x + 205 + k * 30, 334 + (8 if k == 1 else 0)), Vector2(x + 197 + k * 38, 366 + (8 if k == 1 else 0)), Color(0.95, 0.85, 0.7), 9.0)


func _paint_penthouse() -> void:
	ink.draw_rect(Rect2(0, -400, width, BACK_EDGE + 400), Color(0.13, 0.12, 0.27))
	for layer: int in 2:
		var x: float = 0.0
		while x < width:
			var size: float = minf(_rng.randf_range(80, 170), width - x)
			var top: float = _rng.randf_range(250, 420) + layer * 90.0
			ink.draw_rect(Rect2(x, top, size + 1.0, BACK_EDGE - top), Color(0.24, 0.18, 0.36) if layer == 0 else Color(0.16, 0.12, 0.24))
			for i: int in 5:
				ink.draw_rect(Rect2(x + 10 + _rng.randf() * maxf(size - 30, 1.0), top + 16 + _rng.randi_range(0, 6) * 26, 9, 13), Color(1.0, 0.8, 0.45, 0.6))
			x += size
	for i: int in 5:
		InkArt.box(ink, Rect2(i * width / 4.0 - 14, -400, 28, BACK_EDGE + 400), Color(0.8, 0.64, 0.34), 5.0)
	InkArt.box(ink, Rect2(-4, 40, width + 8, 26), Color(0.8, 0.64, 0.34), 5.0)
	_floor(Color(0.5, 0.36, 0.3), 100.0)
	_skirting(Color(0.88, 0.85, 0.78))
	var rug: Rect2 = Rect2(width * 0.12, 760, width * 0.76, 200)
	InkArt.shape(ink, PackedVector2Array([rug.position + Vector2(50, 0), Vector2(rug.end.x, rug.position.y), rug.end - Vector2(50, 0), Vector2(rug.position.x, rug.end.y)]), Color(0.55, 0.1, 0.16), 6.0)
	for at: float in [width * 0.12, width * 0.62]:
		InkArt.box(ink, Rect2(at, 430, 130, 186), Color(0.88, 0.85, 0.8), 5.0)
		InkArt.shape(ink, FigureArt._oval(Vector2(at + 65, 390), Vector2(36, 46)), Color(0.92, 0.9, 0.86), 5.0)


func _fire() -> void:
	ink.draw_rect(Rect2(0, -400, width, 1880), Color(0.75, 0.18, 0.02, 0.2))
	var x: float = 0.0
	while x < width:
		var size: float = _rng.randf_range(60, 130)
		var height: float = _rng.randf_range(90, 330)
		for step: Array in [[1.0, Color(0.95, 0.3, 0.08, 0.9)], [0.66, Color(1.0, 0.6, 0.12, 0.95)], [0.34, Color(1.0, 0.92, 0.5)]]:
			var part: float = step[0]
			ink.draw_colored_polygon(PackedVector2Array([
				Vector2(x + size * 0.5 * (1.0 - part), 622), Vector2(x + size * (0.5 - 0.42 * part), 622 - height * 0.4 * part),
				Vector2(x + size * 0.42, 622 - height * part), Vector2(x + size * (0.5 + 0.36 * part), 622 - height * 0.45 * part), Vector2(x + size * 0.5 * (1.0 + part), 622),
			]), step[1])
		x += size * _rng.randf_range(0.8, 2.2)

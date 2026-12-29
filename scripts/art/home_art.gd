class_name HomeArt
extends Node2D
## Mabullet and Nia's flat, 2400 pixels wide. `ruined` shows it after the break-in.

const WIDTH: float = 2400.0

var ink: InkBatch = InkBatch.new()

@export var ruined: bool = false:
	set(value):
		ruined = value
		queue_redraw()


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var wall: Color = Color(0.55, 0.38, 0.33) if not ruined else Color(0.24, 0.23, 0.36)
	var floor_color: Color = Color(0.48, 0.31, 0.2) if not ruined else Color(0.24, 0.19, 0.24)
	ink.draw_rect(Rect2(-600, -500, WIDTH + 1200, 1116), wall)
	for i: int in 40:
		ink.draw_rect(Rect2(i * 60.0, 0, 26, 520), Color(1, 1, 1, 0.03))
	ink.draw_rect(Rect2(-600, 520, WIDTH + 1200, 96), wall.darkened(0.3))
	ink.draw_line(Vector2(-600, 520), Vector2(WIDTH + 600, 520), InkArt.INK, 5.0)
	ink.draw_rect(Rect2(-600, 616, WIDTH + 1200, 900), floor_color)
	ink.draw_line(Vector2(-600, 616), Vector2(WIDTH + 600, 616), InkArt.INK, 7.0)
	for i: int in 9:
		var y: float = 650 + i * i * 6.0
		ink.draw_line(Vector2(-600, y), Vector2(WIDTH + 600, y), Color(InkArt.INK, 0.35), 3.0)
	for x: float in [-40.0, WIDTH]:
		InkArt.box(ink, Rect2(x, -500, 40, 1600), wall.darkened(0.45), 5.0)
	_window(320)
	_kitchen(70)
	_bunting()
	_drawings(1180)
	_shelf(1480)
	_sofa(1720)
	_door(2130)
	if ruined:
		ink.draw_rect(Rect2(-600, -500, WIDTH + 1200, 2000), Color(0.05, 0.06, 0.2, 0.28))
		ink.draw_colored_polygon(PackedVector2Array([Vector2(2140, 260), Vector2(2280, 260), Vector2(2150, 1080), Vector2(1560, 1080)]), Color(0.6, 0.75, 1.0, 0.13))
	else:
		ink.draw_line(Vector2(860, -200), Vector2(860, 170), InkArt.INK, 5.0)
		InkArt.shape(ink, PackedVector2Array([Vector2(820, 170), Vector2(900, 170), Vector2(950, 236), Vector2(770, 236)]), Color(0.9, 0.62, 0.3), 5.0)
		ink.draw_colored_polygon(PackedVector2Array([Vector2(775, 238), Vector2(945, 238), Vector2(1220, 900), Vector2(500, 900)]), Color(1.0, 0.86, 0.5, 0.09))
		InkArt.glow(ink, Vector2(860, 240), 170.0, Color(1.0, 0.85, 0.5, 0.5))


func _window(x: float) -> void:
	var rect: Rect2 = Rect2(x, 130, 330, 260)
	InkArt.box(ink, rect, Color(0.12, 0.13, 0.28), 8.0)
	for i: int in 6:
		var height: float = [110, 160, 90, 180, 120, 150][i]
		ink.draw_rect(Rect2(x + 8 + i * 53, 388 - height, 50, height), Color(0.2, 0.18, 0.34))
		ink.draw_rect(Rect2(x + 22 + i * 53, 410 - height, 9, 13), Color(1.0, 0.82, 0.5))
	ink.draw_circle(Vector2(x + 260, 186), 26, Color(0.93, 0.92, 0.85))
	ink.draw_line(Vector2(x + 165, 130), Vector2(x + 165, 390), InkArt.INK, 7.0)
	for side: float in [x - 40, x + 290]:
		InkArt.shape(ink, PackedVector2Array([Vector2(side, 105), Vector2(side + 80, 105), Vector2(side + 66, 440), Vector2(side + 6, 440)]), Color(0.75, 0.3, 0.28) if not ruined else Color(0.35, 0.2, 0.32), 5.0)


func _kitchen(x: float) -> void:
	InkArt.box(ink, Rect2(x, 470, 210, 146), Color(0.35, 0.5, 0.5) if not ruined else Color(0.2, 0.28, 0.36), 6.0)
	InkArt.box(ink, Rect2(x - 8, 455, 226, 20), Color(0.85, 0.8, 0.72) if not ruined else Color(0.45, 0.45, 0.55), 5.0)
	ink.draw_line(Vector2(x + 105, 480), Vector2(x + 105, 612), InkArt.INK, 4.0)
	InkArt.box(ink, Rect2(x + 30, 405, 70, 50), Color(0.8, 0.35, 0.3), 5.0)
	ink.draw_line(Vector2(x + 100, 420), Vector2(x + 135, 412), InkArt.INK, 9.0)


func _bunting() -> void:
	var colors: Array[Color] = [Color(0.95, 0.75, 0.25), Color(0.4, 0.75, 0.8), Color(0.9, 0.4, 0.4)]
	var before: Vector2 = Vector2(720, 60)
	for i: int in 9:
		var t: float = (i + 1) / 9.0
		var next: Vector2 = Vector2(720 + t * 560, 60 + sin(t * PI) * 60)
		if ruined and i > 4:
			break
		ink.draw_line(before, next, InkArt.INK, 3.0)
		InkArt.shape(ink, PackedVector2Array([before + Vector2(8, 2), next - Vector2(8, -2), (before + next) * 0.5 + Vector2(0, 44)]), colors[i % 3], 3.0)
		before = next


func _drawings(x: float) -> void:
	for i: int in 3:
		var tilt: float = [-0.06, 0.05, -0.03][i] + (0.5 if ruined and i == 1 else 0.0)
		ink.draw_set_transform(Vector2(x + i * 96, 300 + (i % 2) * 34), tilt)
		InkArt.box(ink, Rect2(-38, -48, 76, 96), Color(0.95, 0.93, 0.86), 4.0)
		ink.draw_circle(Vector2(-12, -10), 11, Color(0.4, 0.26, 0.18))
		ink.draw_line(Vector2(-12, 0), Vector2(-12, 30), Color(0.2, 0.22, 0.3), 9.0)
		ink.draw_circle(Vector2(14, 6), 8, Color(0.45, 0.3, 0.2))
		ink.draw_line(Vector2(14, 14), Vector2(14, 32), Color(0.95, 0.75, 0.2), 8.0)
		ink.draw_circle(Vector2(20, -32), 8, Color(0.98, 0.8, 0.25))
	ink.draw_set_transform(Vector2.ZERO)


func _shelf(x: float) -> void:
	InkArt.box(ink, Rect2(x, 250, 170, 366), Color(0.42, 0.27, 0.18) if not ruined else Color(0.24, 0.18, 0.24), 6.0)
	for row: int in 3:
		ink.draw_rect(Rect2(x + 10, 264 + row * 112, 150, 96), InkArt.INK.lightened(0.12))
		for i: int in 7:
			if ruined and (i + row) % 3 == 0:
				continue
			var height: float = 54.0 + (i * 13 + row * 7) % 28
			ink.draw_rect(Rect2(x + 16 + i * 20, 360 + row * 112 - height, 16, height), [Color(0.75, 0.35, 0.3), Color(0.35, 0.55, 0.6), Color(0.85, 0.7, 0.4), Color(0.45, 0.4, 0.6)][(i + row) % 4])
	# Amara's photograph.
	InkArt.box(ink, Rect2(x + 45, 176, 76, 74), Color(0.85, 0.7, 0.4), 5.0)
	ink.draw_rect(Rect2(x + 53, 184, 60, 58), Color(0.55, 0.45, 0.5))
	FigureArt.draw_head(ink, Transform2D(0.0, Vector2(19, 19), 0.0, Vector2(x + 82, 216)), Cast.get_look(&"amara"), &"tender")
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


func _sofa(x: float) -> void:
	var color: Color = Color(0.3, 0.48, 0.46) if not ruined else Color(0.2, 0.27, 0.36)
	InkArt.box(ink, Rect2(x, 470, 300, 110), color, 6.0)
	InkArt.box(ink, Rect2(x - 22, 510, 48, 108), color.lightened(0.08), 6.0)
	InkArt.box(ink, Rect2(x + 274, 510, 48, 108), color.lightened(0.08), 6.0)
	InkArt.box(ink, Rect2(x + 26, 556, 248, 50), color.lightened(0.14), 5.0)


func _door(x: float) -> void:
	InkArt.box(ink, Rect2(x - 14, 236, 188, 380), Color(0.3, 0.2, 0.16), 6.0)
	if not ruined:
		InkArt.box(ink, Rect2(x, 250, 160, 366), Color(0.62, 0.42, 0.28), 5.0)
		InkArt.box(ink, Rect2(x + 24, 280, 112, 120), Color(0.55, 0.36, 0.24), 4.0)
		ink.draw_circle(Vector2(x + 140, 440), 9, Color(0.9, 0.75, 0.35))
		return
	ink.draw_rect(Rect2(x, 250, 160, 366), Color(0.12, 0.15, 0.3))
	InkArt.glow(ink, Vector2(x + 80, 400), 150.0, Color(0.5, 0.7, 1.0, 0.35))
	InkArt.shape(ink, PackedVector2Array([Vector2(x - 150, 640), Vector2(x + 60, 560), Vector2(x + 190, 640), Vector2(x - 10, 736)]), Color(0.45, 0.3, 0.26), 6.0)
	for i: int in 7:
		var at: Vector2 = Vector2(x - 220 + i * 56, 690 + (i * 37) % 70)
		InkArt.shape(ink, PackedVector2Array([at, at + Vector2(26, -8), at + Vector2(16, 12)]), Color(0.6, 0.42, 0.3), 3.0)

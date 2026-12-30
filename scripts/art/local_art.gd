class_name LocalArt
extends SceneryBlock
## Places beside the main road of the story: where people of this city wash, eat, pray and travel. Used by the districts.

@export_enum("tunnel", "kitchen", "arcade", "clinic", "chapel", "laundry", "carriage", "greenhouse", "backstage") var theme: String = "tunnel"


func _paint() -> void:
	call("_paint_" + theme)
	_near_shade()


func paint_front(front: InkBatch) -> void:
	super(front)
	if has_method("_front_" + theme):
		call("_front_" + theme, front)


func _put(front: InkBatch, rows: Array) -> void:
	for row: Array in rows:
		var x: float = width * float(row[1])
		if is_free(x, 60.0):
			set_piece(front, row[0], x, row[2] if row.size() > 2 else {"y": 640.0})


## Tiles in rows, some of them gone.
func _tiles(area: Rect2, size: Vector2, color: Color, missing: float) -> void:
	for y: int in int(area.size.y / size.y) + 1:
		ink.draw_line(Vector2(area.position.x, area.position.y + y * size.y), Vector2(area.end.x, area.position.y + y * size.y), Color(InkArt.INK, 0.16), 2.0)
	for x: int in int(area.size.x / size.x) + 1:
		ink.draw_line(Vector2(area.position.x + x * size.x, area.position.y), Vector2(area.position.x + x * size.x, area.end.y), Color(InkArt.INK, 0.16), 2.0)
	for i: int in int(area.size.x * area.size.y / (size.x * size.y) * 0.12):
		var at: Vector2 = area.position + Vector2(_rng.randi() % maxi(int(area.size.x / size.x), 1), _rng.randi() % maxi(int(area.size.y / size.y), 1)) * size
		ink.draw_rect(Rect2(at, size), Color(InkArt.INK, 0.45) if _rng.randf() < missing else Color(color.lightened(0.25), 0.4))


func _checked_floor(light: Color, dark: Color) -> void:
	_floor(light, 0.0)
	for row: int in 4:
		for i: int in int(width / 110.0) + 1:
			if (i + row) % 2 == 0:
				var y: float = [622.0, 690.0, 790.0, 930.0][row]
				var end: float = [690.0, 790.0, 930.0, 1080.0][row]
				ink.draw_colored_polygon(PackedVector2Array([Vector2(i * 110 - (y - 616) * 0.3, y), Vector2(i * 110 + 110 - (y - 616) * 0.3, y), Vector2(i * 110 + 110 - (end - 616) * 0.3, end), Vector2(i * 110 - (end - 616) * 0.3, end)]), dark)


# --- Under the street: an old station and the tunnel beyond it

func _paint_tunnel() -> void:
	var base: Color = Color(0.17, 0.2, 0.24)
	_wall(base)
	_tiles(Rect2(0, 180, width, 300), Vector2(40, 24), Color(0.42, 0.46, 0.44), 0.4 + style.decay)
	ink.draw_rect(Rect2(0, 180, width, 300), Color(0.5, 0.56, 0.52, 0.28))
	ink.draw_rect(Rect2(0, 236, width, 34), Color(0.62, 0.24, 0.2))
	for i: int in 4:
		var x: float = width * (i + 0.5) / 4.0
		InkArt.shape(ink, PackedVector2Array([Vector2(x - 34, 616), Vector2(x - 26, 120), Vector2(x - 74, 30), Vector2(x + 74, 30), Vector2(x + 26, 120), Vector2(x + 34, 616)]), Color(0.26, 0.29, 0.33), 6.0)
		for k: int in 6:
			ink.draw_circle(Vector2(x - 14, 180 + k * 66), 4.0, InkArt.INK)
			ink.draw_circle(Vector2(x + 14, 180 + k * 66), 4.0, InkArt.INK)
	for i: int in 3:
		WallMarks.poster(ink, _rng, Vector2(width * (i + 0.5) / 3.0 + 110, 330), style.posters[(variant + i) % style.posters.size()], _rng.randf() < 0.5)
	WallMarks.streaks(ink, _rng, Vector2(0, 90), width, 14, Color(0.05, 0.08, 0.1, 0.4))
	WallMarks.cable(ink, Vector2(0, 100), Vector2(width * 0.5, 100), 26.0)
	WallMarks.cable(ink, Vector2(width * 0.5, 100), Vector2(width, 100), 32.0)
	_finish(1.0)
	_sign(Vector2(width * 0.5, 262), ["FLOOD STREET", "CENTRAL", "RIVERSIDE", "MERIDIAN"][variant % 4], 34, Color(0.95, 0.95, 0.9), Color(0.1, 0.13, 0.2))
	if variant % 2 == 0:
		WallMarks.graffiti(ink, _rng, Vector2(width * 0.24, 430), style.graffiti[variant % style.graffiti.size()], 54, Color(style.neons[variant % style.neons.size()], 0.8))
	_floor(Color(0.23, 0.24, 0.27), 0.0)
	# Rails, sleepers and a yellow line nobody stands behind.
	ink.draw_rect(Rect2(0, 640, width, 12), Color(0.86, 0.7, 0.25, 0.75))
	for i: int in int(width / 70.0):
		ink.draw_colored_polygon(PackedVector2Array([Vector2(i * 70, 890), Vector2(i * 70 + 34, 890), Vector2(i * 70 - 8, 1040), Vector2(i * 70 - 46, 1040)]), Color(0.28, 0.2, 0.17))
	for y: float in [908.0, 1012.0]:
		ink.draw_line(Vector2(0, y), Vector2(width, y), InkArt.INK, 15.0)
		ink.draw_line(Vector2(0, y - 2), Vector2(width, y - 2), Color(0.62, 0.65, 0.7), 6.0)
	_puddles(5, Color(0.6, 0.8, 0.9))
	_wear(8, Color(0.08, 0.08, 0.1, 0.5))


func _front_tunnel(front: InkBatch) -> void:
	for i: int in 3:
		life.append(["lamp", Vector2(width * (i + 0.5) / 3.0, 96), Color(0.8, 0.95, 0.85), i == variant % 3])
	_put(front, [["bench", 0.16, {"y": 668.0}], ["vending", 0.42, {"y": 662.0}], ["bin", 0.56, {"y": 668.0}], ["newspaper", 0.7, {"y": 666.0}], ["bags", 0.86, {"y": 672.0}]] if variant % 2 == 0 else [["phone_booth", 0.12, {"y": 662.0}], ["barrier", 0.4, {"y": 668.0}], ["shrine", 0.62, {"y": 668.0}], ["bench", 0.84, {"y": 668.0}]])


func _finish(strength: float = 0.8) -> void:
	_veil(strength)
	ink.flush()


# --- A big kitchen

func _paint_kitchen() -> void:
	_wall(Color(0.42, 0.44, 0.42))
	_tiles(Rect2(0, 110, width, 500), Vector2(48, 48), Color(0.76, 0.8, 0.76), 0.15)
	ink.draw_rect(Rect2(0, 110, width, 500), Color(0.8, 0.84, 0.78, 0.2))
	# A hood over everything, with pans along its edge.
	InkArt.shape(ink, PackedVector2Array([Vector2(60, 60), Vector2(width - 60, 60), Vector2(width - 10, 200), Vector2(10, 200)]), Color(0.52, 0.56, 0.6), 7.0)
	for i: int in int(width / 95.0):
		var x: float = 60.0 + i * 95.0
		var size: float = _rng.randf_range(20, 36)
		ink.draw_line(Vector2(x, 200), Vector2(x, 236), InkArt.INK, 5.0)
		if i % 4 == 3:
			InkArt.shape(ink, PackedVector2Array([Vector2(x - 9, 236), Vector2(x + 11, 236), Vector2(x + 15, 318), Vector2(x - 6, 306)]), Color(0.8, 0.84, 0.88), 3.5)
			continue
		ink.draw_circle(Vector2(x, 240 + size), size + 4.0, InkArt.INK)
		ink.draw_circle(Vector2(x, 240 + size), size, [Color(0.66, 0.38, 0.22), Color(0.36, 0.38, 0.42), Color(0.7, 0.72, 0.76)][i % 3])
		ink.draw_circle(Vector2(x - size * 0.2, 234 + size), size * 0.6, Color(1, 1, 1, 0.12))
	_finish(0.7)
	_sign(Vector2(width * 0.5, 160), ["ORDERS", "NO SMOKING", "WASH YOUR HANDS"][variant % 3], 30, Color(0.95, 0.9, 0.8), Color(0.5, 0.14, 0.14))
	_checked_floor(Color(0.52, 0.52, 0.5), Color(0.32, 0.32, 0.34, 0.6))
	_skirting(Color(0.3, 0.32, 0.34))
	_wear(9, Color(0.4, 0.26, 0.1, 0.35))


func _front_kitchen(front: InkBatch) -> void:
	# Stoves in a row, with flames under the pots.
	for i: int in 2:
		var x: float = width * (0.27 + i * 0.5)
		InkArt.box(front, Rect2(x - 170, 516, 340, 142), Color(0.56, 0.6, 0.64), 6.5)
		for k: int in 3:
			InkArt.box(front, Rect2(x - 154 + k * 106, 566, 94, 72), Color(0.2, 0.22, 0.26), 4.5)
			front.draw_circle(Vector2(x - 107 + k * 106, 542), 9.0, InkArt.INK)
			if (k + variant) % 3 != 0:
				InkArt.box(front, Rect2(x - 148 + k * 106, 452, 80, 58), [Color(0.66, 0.68, 0.72), Color(0.62, 0.34, 0.2)][k % 2], 5.0)
				life.append(["steam", Vector2(x - 108 + k * 106, 446), 0.5])
		life.append(["fire", Vector2(x - 2, 516), 0.35, true])
		_taken.append(Vector2(x - 180, x + 180))
	_put(front, [["meat", 0.52, {"y": 640.0}], ["boxes", 0.06, {"y": 664.0}], ["shelf", 0.94, {"y": 640.0}]])
	life.append(["lamp", Vector2(width * 0.5, 80), Color(1.0, 0.9, 0.7), false])


# --- Lights that blink for coins

func _paint_arcade() -> void:
	_wall(Color(0.16, 0.1, 0.26))
	for i: int in 26:
		var at: Vector2 = Vector2(_rng.randf() * width, _rng.randf_range(40, 560))
		var color: Color = Color(style.neons[i % style.neons.size()], 0.42)
		match i % 3:
			0:
				ink.draw_arc(at, _rng.randf_range(16, 40), 0.0, TAU, 20, color, 6.0)
			1:
				ink.draw_line(at, at + Vector2(_rng.randf_range(40, 90), _rng.randf_range(-40, 40)), color, 7.0)
			2:
				ink.draw_polyline(PackedVector2Array([at, at + Vector2(20, -30), at + Vector2(40, 0), at + Vector2(60, -30), at + Vector2(80, 0)]), color, 6.0)
	_finish(0.9)
	_floor(Color(0.2, 0.14, 0.3), 0.0)
	for i: int in 40:
		var at: Vector2 = Vector2(_rng.randf() * width, _rng.randf_range(640, 1050))
		ink.draw_circle(at, _rng.randf_range(4, 11), Color(style.neons[i % style.neons.size()], 0.2))
	_skirting(Color(0.4, 0.16, 0.44))


func _front_arcade(front: InkBatch) -> void:
	var words: String = ["LUCKY STARS", "INSERT COIN", "PLAY AGAIN", "GAME ON"][variant % 4]
	var neon: Color = style.neons[variant % style.neons.size()]
	life.append(["neon", Rect2(width * 0.5 - 240, 96, 480, 110), neon, true])
	InkArt.box(front, Rect2(width * 0.5 - 250, 88, 500, 126), Color(0.08, 0.05, 0.14), 6.0)
	InkArt.text(front, Vector2(width * 0.5, 172), words, 64, neon.lightened(0.35), 8, 480.0)
	for i: int in 6:
		var x: float = width * (i + 0.5) / 6.0
		if (i + variant) % 5 == 4:
			_put(front, [["roulette" if variant % 2 == 0 else "speakers", (i + 0.5) / 6.0, {"y": 650.0}]])
			continue
		BreakableArt.paint_cabinet(front, Vector2(x, 652), i + variant, 1.35)
		life.append(["tv", Rect2(x - 52, 430, 94, 74), float(i)])


# --- A back-street clinic

func _paint_clinic() -> void:
	_wall(Color(0.5, 0.6, 0.6))
	ink.draw_rect(Rect2(0, 360, width, 256), Color(0.3, 0.46, 0.48))
	ink.draw_line(Vector2(0, 360), Vector2(width, 360), Color(0.86, 0.9, 0.88), 9.0)
	for i: int in 3:
		var x: float = width * (i + 0.5) / 3.0
		# A bay with a curtain, a lamp and somebody's chart.
		ink.draw_line(Vector2(x - 210, 190), Vector2(x + 210, 190), InkArt.INK, 9.0)
		var closed: bool = _rng.randf() < 0.4
		for k: int in 9 if closed else 3:
			InkArt.shape(ink, PackedVector2Array([Vector2(x - 204 + k * 44, 194), Vector2(x - 162 + k * 44, 194), Vector2(x - 166 + k * 44, 574), Vector2(x - 208 + k * 44, 580)]), Color(0.72, 0.86, 0.82).darkened((k % 2) * 0.1), 4.0)
		if not closed:
			InkArt.box(ink, Rect2(x + 60, 236, 130, 104), Color(0.12, 0.17, 0.2), 5.0)
			var line: PackedVector2Array = []
			for k: int in 12:
				line.append(Vector2(x + 68 + k * 10, 290 - (30 if k == 5 else (-14 if k == 6 else 0))))
			ink.draw_polyline(line, Color(0.4, 1.0, 0.6), 4.0)
	_finish(0.7)
	_sign(Vector2(width * 0.5, 128), ["FREE CLINIC", "WARD 2", "DR. OSEI", "PHARMACY"][variant % 4], 36, Color(0.95, 0.98, 0.96), Color(0.66, 0.16, 0.18))
	_checked_floor(Color(0.66, 0.7, 0.68), Color(0.42, 0.52, 0.52, 0.5))
	_skirting(Color(0.22, 0.32, 0.34))
	_wear(5, Color(0.4, 0.08, 0.08, 0.35))


func _front_clinic(front: InkBatch) -> void:
	_put(front, [["gurney", 0.2, {"y": 660.0}], ["sink", 0.4, {"y": 640.0}], ["gurney", 0.62, {"y": 660.0, "flip": true}], ["cooler", 0.78, {"y": 640.0}], ["chair", 0.88, {"y": 648.0}], ["papers", 0.5, {"y": 716.0}]])
	for i: int in 2:
		life.append(["lamp", Vector2(width * (0.25 + i * 0.5), 60), Color(0.88, 1.0, 1.0), i == variant % 2 and style.decay > 0.2])


# --- Stone, coloured glass and candles

func _paint_chapel() -> void:
	_wall(Color(0.3, 0.28, 0.33))
	WallMarks.panels(ink, Rect2(0, 0, width, 616), Color(0.3, 0.28, 0.33), Vector2(130, 78))
	for i: int in 3:
		var x: float = width * (i + 0.5) / 3.0
		var arch: PackedVector2Array = [Vector2(x - 92, 480), Vector2(x - 92, 200)]
		for k: int in 9:
			var angle: float = PI + PI * k / 8.0
			arch.append(Vector2(x + cos(angle) * 92.0, 200 + sin(angle) * 130.0))
		arch.append(Vector2(x + 92, 480))
		InkArt.shape(ink, arch, Color(0.14, 0.13, 0.22), 9.0)
		for row: int in 6:
			for column: int in 4:
				var at: Vector2 = Vector2(x - 80 + column * 41, 150 + row * 54)
				if row == 0 and column in [0, 3]:
					continue
				InkArt.box(ink, Rect2(at, Vector2(36, 48)), [Color(0.78, 0.24, 0.26), Color(0.26, 0.42, 0.78), Color(0.92, 0.72, 0.28), Color(0.3, 0.62, 0.46), Color(0.56, 0.32, 0.66)][(row * 3 + column * 2 + i + variant) % 5], 4.0)
		ink.draw_circle(Vector2(x, 250), 34.0, InkArt.INK)
		ink.draw_circle(Vector2(x, 250), 28.0, Color(1.0, 0.86, 0.5))
	for i: int in 4:
		var x: float = width * i / 3.0
		InkArt.box(ink, Rect2(x - 36, -40, 72, 656), Color(0.4, 0.37, 0.42), 7.0)
		InkArt.box(ink, Rect2(x - 50, 20, 100, 44), Color(0.46, 0.43, 0.48), 6.0)
	_finish(0.7)
	_floor(Color(0.34, 0.31, 0.35), 180.0)
	for i: int in 3:
		var x: float = width * (i + 0.5) / 3.0
		ink.draw_colored_polygon(PackedVector2Array([Vector2(x - 80, 660), Vector2(x + 80, 660), Vector2(x - 60, 980), Vector2(x - 280, 980)]), Color([Color(0.9, 0.3, 0.3), Color(0.35, 0.5, 0.95), Color(1.0, 0.8, 0.35)][(i + variant) % 3], 0.12))
	_wear(7, Color(0.1, 0.08, 0.12, 0.4))
	_skirting(Color(0.24, 0.22, 0.27))


func _front_chapel(front: InkBatch) -> void:
	for i: int in 3:
		var x: float = width * (i + 1.0) / 3.0 - 260.0
		InkArt.box(front, Rect2(x - 58, 572, 116, 88), Color(0.36, 0.23, 0.18), 5.5)
		for k: int in 5:
			var top: Vector2 = Vector2(x - 44 + k * 22, 556 - (k * 7) % 12)
			InkArt.box(front, Rect2(top.x - 5, top.y, 10, 572 - top.y), Color(0.95, 0.92, 0.82), 2.5)
			life.append(["candle", top + Vector2(0, -6)])
		_taken.append(Vector2(x - 70, x + 70))
	_put(front, [["banner", 0.33, {"y": 150.0}], ["bookcase", 0.94, {"y": 640.0}], ["shrine", 0.04, {"y": 668.0}]])


# --- Steam and other people's sheets

func _paint_laundry() -> void:
	_wall(Color(0.34, 0.42, 0.46), 60.0)
	_tiles(Rect2(0, 300, width, 316), Vector2(44, 44), Color(0.72, 0.82, 0.84), 0.2)
	_pipes(90, Color(0.66, 0.42, 0.3))
	for i: int in 7:
		var x: float = 60.0 + i * width / 7.0
		var tall: float = _rng.randf_range(120, 210)
		InkArt.shape(ink, PackedVector2Array([Vector2(x, 176), Vector2(x + 150, 176), Vector2(x + 146, 176 + tall), Vector2(x + 74, 190 + tall), Vector2(x + 4, 172 + tall)]), [Color(0.92, 0.92, 0.88), Color(0.76, 0.84, 0.9), Color(0.9, 0.78, 0.74)][i % 3], 4.5)
		ink.draw_line(Vector2(x + 50, 180), Vector2(x + 46, 168 + tall), Color(InkArt.INK, 0.2), 4.0)
	ink.draw_line(Vector2(0, 176), Vector2(width, 176), InkArt.INK, 5.0)
	_finish(0.8)
	_sign(Vector2(width * 0.5, 74), ["NITE OWL LAUNDRY", "PRESSING", "DELIVERIES"][variant % 3], 32, Color(0.98, 0.92, 0.7), Color(0.14, 0.26, 0.36))
	_checked_floor(Color(0.5, 0.56, 0.58), Color(0.3, 0.38, 0.42, 0.55))
	_puddles(4, Color(0.8, 0.95, 1.0))
	_skirting(Color(0.22, 0.28, 0.32))


func _front_laundry(front: InkBatch) -> void:
	for i: int in 5:
		var x: float = width * (0.08 + i * 0.115)
		BreakableArt._dryer(front, Vector2(x, 654))
	_taken.append(Vector2(0, width * 0.6))
	life.append(["steam", Vector2(width * 0.16, 480), 0.9])
	life.append(["steam", Vector2(width * 0.72, 470), 1.2])
	_put(front, [["press", 0.76, {"y": 646.0}], ["clothes_rack", 0.92, {"y": 664.0}]])
	for i: int in 2:
		life.append(["lamp", Vector2(width * (0.25 + i * 0.5), 60), Color(0.95, 0.98, 0.9), false])


# --- Inside a train that does not stop

func _paint_carriage() -> void:
	_wall(Color(0.42, 0.46, 0.5))
	ink.draw_rect(Rect2(0, 70, width, 90), Color(0.6, 0.63, 0.66))
	for i: int in 5:
		var x: float = width * (i + 0.5) / 5.0
		if i == 2:
			# Doors.
			InkArt.box(ink, Rect2(x - 104, 160, 208, 456), Color(0.62, 0.3, 0.22), 7.0)
			ink.draw_line(Vector2(x, 164), Vector2(x, 612), InkArt.INK, 6.0)
			for side: float in [-1.0, 1.0]:
				InkArt.box(ink, Rect2(x + side * 52 - 34, 200, 68, 210), Color(0.1, 0.12, 0.2), 5.0)
			continue
		InkArt.box(ink, Rect2(x - 128, 196, 256, 180), Color(0.1, 0.12, 0.2), 7.0)
		ink.draw_line(Vector2(x - 90, 366), Vector2(x - 20, 206), Color(1, 1, 1, 0.12), 16.0)
	for i: int in 6:
		InkArt.box(ink, Rect2(40 + i * width / 6.0, 84, 170, 60), [Color(0.95, 0.75, 0.3), Color(0.8, 0.9, 0.92), Color(0.86, 0.4, 0.34)][(i + variant) % 3], 4.0)
	_finish(0.6)
	_floor(Color(0.3, 0.31, 0.34), 0.0)
	for y: float in [700.0, 760.0, 830.0, 920.0]:
		ink.draw_line(Vector2(0, y), Vector2(width, y), Color(1, 1, 1, 0.05), 5.0)
	_wear(4, Color(0.1, 0.1, 0.12, 0.4))


func _front_carriage(front: InkBatch) -> void:
	for i: int in 5:
		var x: float = width * (i + 0.5) / 5.0
		if i != 2:
			InkArt.box(front, Rect2(x - 132, 556, 264, 34), Color(0.2, 0.42, 0.56), 5.0)
			InkArt.box(front, Rect2(x - 132, 462, 264, 88), Color(0.24, 0.48, 0.62), 5.5)
			for k: int in 2:
				InkArt.box(front, Rect2(x - 110 + k * 200, 590, 16, 66), Color(0.36, 0.38, 0.42), 4.0)
			# Lights of the tunnel run past outside.
			life.append(["rushing", Rect2(x - 122, 202, 244, 168), 1.0 + (i % 2) * 0.2])
		front.draw_line(Vector2(x + 150, 70), Vector2(x + 150, 656), InkArt.INK, 14.0)
		front.draw_line(Vector2(x + 150, 70), Vector2(x + 150, 652), Color(0.9, 0.76, 0.3), 7.0)
	front.draw_line(Vector2(0, 176), Vector2(width, 176), InkArt.INK, 11.0)
	front.draw_line(Vector2(0, 176), Vector2(width, 176), Color(0.9, 0.76, 0.3), 5.0)
	life.append(["lamp", Vector2(width * 0.3, 74), Color(0.95, 1.0, 0.95), variant % 2 == 0])


# --- Glass, leaves and warm air

func _paint_greenhouse() -> void:
	_wall(Color(0.16, 0.26, 0.28))
	for i: int in int(width / 130.0) + 1:
		for row: int in 4:
			ink.draw_rect(Rect2(i * 130 + 6, row * 148 + 6, 118, 136), Color(0.5, 0.74, 0.74, _rng.randf_range(0.1, 0.26)))
		ink.draw_line(Vector2(i * 130, -100), Vector2(i * 130, 616), Color(0.78, 0.84, 0.82), 7.0)
	for row: int in 5:
		ink.draw_line(Vector2(0, row * 148), Vector2(width, row * 148), Color(0.78, 0.84, 0.82), 7.0)
	for i: int in 16:
		_plant(Vector2(_rng.randf() * width, 616), _rng.randf_range(150, 360), i)
	_finish(0.6)
	_floor(Color(0.36, 0.32, 0.27), 150.0)
	for i: int in 14:
		ink.draw_circle(Vector2(_rng.randf() * width, _rng.randf_range(650, 1040)), _rng.randf_range(4, 9), Color(0.3, 0.5, 0.28, 0.6))


func _plant(at: Vector2, tall: float, seed_: int) -> void:
	var green: Color = [Color(0.2, 0.46, 0.3), Color(0.3, 0.54, 0.28), Color(0.14, 0.38, 0.32)][seed_ % 3]
	for i: int in 7:
		var way: Vector2 = Vector2.from_angle(-PI * 0.5 + (i - 3) * 0.24) * tall * (1.0 - absf(i - 3) * 0.1)
		var tip: Vector2 = at + way + Vector2((i - 3) * 14.0, absf(i - 3) * 24.0)
		var side: Vector2 = way.orthogonal().normalized() * tall * 0.07
		InkArt.shape(ink, InkArt.smooth(PackedVector2Array([at, at + way * 0.5 + side, tip, at + way * 0.5 - side])), green.lightened((i % 2) * 0.08), 4.0)
	if seed_ % 4 == 0:
		for i: int in 3:
			ink.draw_circle(at + Vector2((i - 1) * 26, -tall * (0.7 + i * 0.1)), 15.0, InkArt.INK)
			ink.draw_circle(at + Vector2((i - 1) * 26, -tall * (0.7 + i * 0.1)), 11.0, Color(0.95, 0.5, 0.56))


func _front_greenhouse(front: InkBatch) -> void:
	_put(front, [["planter", 0.1, {"y": 672.0}], ["planter", 0.3, {"y": 672.0}], ["statue", 0.5, {"y": 648.0, "scale": 0.9}], ["planter", 0.7, {"y": 672.0}], ["bench", 0.88, {"y": 668.0}]])
	life.append(["steam", Vector2(width * 0.4, 600), 0.8])
	life.append(["lamp", Vector2(width * 0.25, 130), Color(1.0, 0.85, 0.95), false])
	life.append(["lamp", Vector2(width * 0.75, 130), Color(1.0, 0.85, 0.95), false])


# --- Behind a stage

func _paint_backstage() -> void:
	_wall(Color(0.22, 0.15, 0.17))
	WallMarks.bricks(ink, _rng, Rect2(0, 60, width, 540), Color(0.3, 0.2, 0.2))
	for i: int in 3:
		var x: float = width * (i + 0.5) / 3.0
		if (i + variant) % 2 == 0:
			# A painted sky, seen from behind.
			InkArt.box(ink, Rect2(x - 200, 120, 400, 470), Color(0.72, 0.62, 0.46), 7.0)
			ink.draw_line(Vector2(x - 196, 124), Vector2(x + 196, 586), Color(0.46, 0.34, 0.24), 14.0)
			ink.draw_line(Vector2(x + 196, 124), Vector2(x - 196, 586), Color(0.46, 0.34, 0.24), 14.0)
			InkArt.text(ink, Vector2(x, 200), ["ACT II", "SKY", "CITY"][i], 34, Color(0.3, 0.2, 0.16), 0, 300.0)
		else:
			for k: int in 8:
				InkArt.shape(ink, PackedVector2Array([Vector2(x - 210 + k * 52, -60), Vector2(x - 160 + k * 52, -60), Vector2(x - 166 + k * 52, 600), Vector2(x - 214 + k * 52, 606)]), Color(0.56, 0.12, 0.17).darkened((k % 2) * 0.22), 4.5)
	for i: int in 9:
		ink.draw_line(Vector2(_rng.randf() * width, -100), Vector2(_rng.randf() * width, 330), Color(0.62, 0.52, 0.36, 0.8), 5.0)
	_finish(0.9)
	_floor(Color(0.35, 0.25, 0.19), 100.0)
	_wear(6, Color(0.14, 0.09, 0.07, 0.45))
	_skirting(Color(0.18, 0.12, 0.12))


func _front_backstage(front: InkBatch) -> void:
	_put(front, [["clothes_rack", 0.12, {"y": 664.0}], ["speakers", 0.32, {"y": 650.0}], ["ladder", 0.5, {"y": 664.0}], ["boxes", 0.66, {"y": 668.0}], ["piano", 0.86, {"y": 652.0}]])
	for i: int in 3:
		life.append(["lamp", Vector2(width * (i + 0.5) / 3.0, 90), Color(1.0, 0.78, 0.5), i == 1])

class_name OutdoorArt
extends SceneryBlock
## Outdoor places other than the shopping streets. The skyline behind stays visible where there is no wall.

@export_enum("rail", "factory", "refinery", "highway", "old_town", "roof", "dock", "deck", "compound", "bridge", "shaft") var theme: String = "factory"

const BOX_COLORS: Array[Color] = [Color(0.6, 0.26, 0.19), Color(0.18, 0.38, 0.47), Color(0.62, 0.48, 0.19), Color(0.3, 0.42, 0.31), Color(0.44, 0.44, 0.48)]


func _paint() -> void:
	call("_paint_" + theme)


func paint_front(front: InkBatch) -> void:
	super(front)
	if has_method("_front_" + theme):
		call("_front_" + theme, front)


## Puts pieces from a list wherever there is still room.
func _scatter(front: InkBatch, kinds: Array, count: int, from: float = 664.0, to: float = 704.0, options: Dictionary = {}) -> void:
	var first: int = _rng.randi() % kinds.size()
	for i: int in count:
		var x: float = width * (i + 0.5) / count + _rng.randf_range(-50, 50)
		var kind: String = kinds[(first + i) % kinds.size()]
		var half: float = VehicleArt.get_size(kind).x + 20.0 if kind in VehicleArt.KINDS else 70.0
		if is_free(x, half):
			set_piece(front, kind, x, options.merged({"y": KERB if kind in VehicleArt.KINDS else _rng.randf_range(from, to), "flip": _rng.randf() < 0.5, "fallen": _rng.randf() < style.decay * 0.6}))


func _lamp_at(front: InkBatch, x: float, kind: String = "lamp") -> void:
	StreetKit.paint(front, Vector2(x, 644), kind, variant, style, {"broken": _rng.randf() < 0.15 + style.decay * 0.4}, life)


# --- Under the elevated railway

func _paint_rail() -> void:
	# Low arches behind, each used for something else.
	var brick: Color = style.walls[0].darkened(0.1)
	ink.draw_rect(Rect2(0, 250, width, BACK_EDGE - 250), brick)
	WallMarks.bricks(ink, _rng, Rect2(0, 260, width, 340), brick)
	for i: int in 4:
		var x: float = width * (i + 0.5) / 4.0
		var arch: PackedVector2Array = [Vector2(x - 140, BACK_EDGE)]
		for k: int in 9:
			arch.append(Vector2(x, 420) + Vector2.from_angle(PI + PI * k / 8.0) * Vector2(140, 118))
		arch.append(Vector2(x + 140, BACK_EDGE))
		InkArt.shape(ink, arch, brick.lightened(0.14), 14.0)
		InkArt.shape(ink, Transform2D(0.0, Vector2(0.9, 0.93), 0.0, Vector2(x * 0.1, BACK_EDGE * 0.07)) * arch, Color(0.07, 0.06, 0.12), 5.0)
		match (i + variant) % 4:
			0:
				ShopArt.shutter(ink, _rng, style, Rect2(x - 108, 436, 216, 180), style.neons[_rng.randi() % style.neons.size()])
				InkArt.text(ink, Vector2(x, 408), ["GARAGE", "SCRAP", "TYRES"][_rng.randi() % 3], 30, Color(0.95, 0.82, 0.5), 5, 240)
			1:
				StreetKit.paint(ink, Vector2(x + 10, BACK_EDGE), "drum_fire", variant, style, {}, life)
				StreetKit.paint(ink, Vector2(x - 74, BACK_EDGE), "boxes", variant, style, {"scale": 0.8}, life)
			2:
				InkArt.box(ink, Rect2(x - 108, 452, 216, 164), Color(0.95, 0.74, 0.42).darkened(0.25), 5.0)
				InteriorKit.paint(ink, Vector2(x, BACK_EDGE), "bar", variant, {"width": 200.0, "scale": 0.72}, life)
			3:
				WallMarks.graffiti(ink, _rng, Vector2(x, 540), style.graffiti[_rng.randi() % style.graffiti.size()], 36, style.neons[_rng.randi() % style.neons.size()])
		WallMarks.poster(ink, _rng, Vector2(x + 158, 470), style.posters[_rng.randi() % style.posters.size()], _rng.randf() < 0.5)
	_veil()
	ink.flush()
	_floor(Color(0.29, 0.27, 0.32), 190.0)
	# The track above: sleepers, lattice girders, signal lamps.
	for i: int in int(width / 52.0) + 1:
		InkArt.box(ink, Rect2(i * 52.0, 14, 26, 20), Color(0.33, 0.24, 0.2), 3.0)
	InkArt.box(ink, Rect2(-4, 30, width + 8, 38), Color(0.4, 0.29, 0.25), 6.0)
	InkArt.box(ink, Rect2(-4, 66, width + 8, 92), Color(0.24, 0.29, 0.35), 7.0)
	for i: int in int(width / 90.0) + 1:
		for line: Array in [[Vector2(i * 90.0, 72), Vector2(i * 90.0 + 45, 152)], [Vector2(i * 90.0 + 90, 72), Vector2(i * 90.0 + 45, 152)]]:
			ink.draw_line(line[0], line[1], InkArt.INK, 13.0)
			ink.draw_line(line[0], line[1], Color(0.38, 0.43, 0.5), 6.0)
		ink.draw_circle(Vector2(i * 90.0 + 45, 146), 5.0, Color(0.55, 0.58, 0.62))
	WallMarks.streaks(ink, _rng, Vector2(0, 158), width, 12, Color(0.5, 0.3, 0.18, 0.22))
	_puddles(6, Color(0.6, 0.7, 1.0))
	_wear(12, Color(0.12, 0.1, 0.14, 0.4))
	_near_shade()


func _front_rail(front: InkBatch) -> void:
	for x: float in [width * 0.12, width * 0.62]:
		InkArt.box(front, Rect2(x, 152, 62, 500), Color(0.3, 0.35, 0.41), 7.0)
		front.draw_rect(Rect2(x + 3, 156, 17, 492), Color(InkArt.INK, 0.35))
		for i: int in 12:
			front.draw_circle(Vector2(x + 13 + (i % 2) * 36, 182 + int(i / 2.0) * 78), 5.0, InkArt.INK)
		InkArt.shape(front, PackedVector2Array([Vector2(x - 34, 156), Vector2(x + 96, 156), Vector2(x + 62, 214), Vector2(x, 214)]), Color(0.26, 0.31, 0.37), 5.0)
		InkArt.box(front, Rect2(x - 20, 636, 102, 28), Color(0.5, 0.48, 0.5), 5.0)
		for i: int in 5:
			front.draw_colored_polygon(PackedVector2Array([Vector2(x + 3, 560 + i * 16), Vector2(x + 59, 548 + i * 16), Vector2(x + 59, 556 + i * 16), Vector2(x + 3, 568 + i * 16)]), Color(0.9, 0.72, 0.2, 0.85))
		_taken.append(Vector2(x - 40, x + 100))
	life.append(["swing", Vector2(width * 0.38, 152), 70.0, "lamp", Color(1.0, 0.78, 0.45)])
	life.append(["swing", Vector2(width * 0.88, 152), 70.0, "lamp", Color(1.0, 0.78, 0.45)])
	life.append(["drip", Vector2(width * 0.3, 160), 520.0])
	life.append(["drip", Vector2(width * 0.72, 160), 520.0])
	_scatter(front, ["cart", "bags", "tyres", "wreck", "bin", "bicycle", "pallets", "hatch"], 6)


# --- Steelworks from outside

func _paint_factory() -> void:
	var x: float = 0.0
	var index: int = 0
	while x < width - 50.0:
		var size: float = minf(_rng.randf_range(430, 620), width - x)
		if width - x - size < 260.0:
			size = width - x
		var wall: Color = style.walls[(variant + index) % style.walls.size()]
		match (variant + index) % 3:
			0:
				_sawtooth_hall(x, size, wall)
			1:
				_furnace_tower(x, size, wall)
			2:
				_silos(x, size, wall)
		x += size
		index += 1
	# A pipe bridge ties everything together.
	for x_: float in [width * 0.2, width * 0.55, width * 0.9]:
		ink.draw_line(Vector2(x_, 350), Vector2(x_, BACK_EDGE), InkArt.INK, 15.0)
		ink.draw_line(Vector2(x_, 350), Vector2(x_, BACK_EDGE), Color(0.36, 0.33, 0.34), 8.0)
	_pipes(322, Color(0.55, 0.36, 0.25))
	_veil()
	ink.flush()
	_sign(Vector2(width * 0.5, 444), ["RIVERSIDE STEEL", "PLANT %d" % (variant % 5 + 1), "NO NAKED FLAMES"][variant % 3], 40, Color(1.0, 0.75, 0.35), Color(0.18, 0.14, 0.14))
	_floor(Color(0.33, 0.28, 0.27), 240.0)
	# Rails sunk into the yard.
	for y: float in [700.0, 726.0]:
		ink.draw_line(Vector2(0, y), Vector2(width, y), InkArt.INK, 9.0)
		ink.draw_line(Vector2(0, y - 2), Vector2(width, y - 2), Color(0.62, 0.56, 0.54), 3.0)
	for i: int in int(width / 46.0):
		ink.draw_line(Vector2(i * 46, 694), Vector2(i * 46 - 12, 734), Color(0.2, 0.15, 0.15, 0.7), 11.0)
	_puddles(5, Color(1.0, 0.6, 0.3))
	_wear(14, Color(0.12, 0.08, 0.08, 0.45), 750.0)
	_near_shade()


func _sawtooth_hall(x: float, size: float, wall: Color) -> void:
	var top: float = _rng.randf_range(196, 260)
	InkArt.box(ink, Rect2(x, top, size, BACK_EDGE - top), wall, 6.0)
	WallMarks.bricks(ink, _rng, Rect2(x + 8, top + 20, size - 16, 320), wall)
	var bays: int = int(size / 130.0)
	for i: int in bays:
		var left: float = x + i * size / bays
		InkArt.shape(ink, PackedVector2Array([Vector2(left, top), Vector2(left, top - 82), Vector2(left + size / bays, top)]), wall.lightened(0.08), 5.0)
		InkArt.shape(ink, PackedVector2Array([Vector2(left + 10, top - 8), Vector2(left + 10, top - 60), Vector2(left + size / bays * 0.6, top - 8)]), Color(1.0, 0.66, 0.28) if _rng.randf() < 0.6 else Color(0.2, 0.2, 0.26), 3.5)
		var pane: Rect2 = Rect2(left + 22, top + 32, size / bays - 44, 76)
		InkArt.box(ink, pane, Color(1.0, 0.62, 0.24) if _rng.randf() < style.lit else Color(0.13, 0.12, 0.17), 4.5)
		for k: int in 3:
			ink.draw_line(Vector2(pane.position.x + pane.size.x * (k + 1) / 4.0, pane.position.y), Vector2(pane.position.x + pane.size.x * (k + 1) / 4.0, pane.end.y), InkArt.INK, 3.5)
		ink.draw_line(Vector2(pane.position.x, pane.get_center().y), Vector2(pane.end.x, pane.get_center().y), InkArt.INK, 3.5)
	InkArt.box(ink, Rect2(x + size * 0.28, 436, size * 0.44, BACK_EDGE - 436), Color(0.1, 0.06, 0.08), 6.0)
	life.append(["flood", Vector2(x + size * 0.5, 540), Color(1.0, 0.42, 0.12, 0.75)])
	life.append(["smoke", Vector2(x + size * 0.8, top - 60), 1.5])


func _furnace_tower(x: float, size: float, wall: Color) -> void:
	var middle: float = x + size * 0.45
	for i: int in 2:
		var stack: float = x + size * (0.16 + i * 0.62)
		InkArt.shape(ink, PackedVector2Array([Vector2(stack - 24, -220 + i * 70), Vector2(stack + 24, -220 + i * 70), Vector2(stack + 40, BACK_EDGE), Vector2(stack - 40, BACK_EDGE)]), wall.darkened(0.12), 6.0)
		for k: int in 3:
			ink.draw_line(Vector2(stack - 29, -120 + k * 34 + i * 70), Vector2(stack + 29, -120 + k * 34 + i * 70), Color(0.82, 0.78, 0.72, 0.7) if k % 2 == 0 else Color(0.62, 0.2, 0.16, 0.8), 20.0)
	life.append(["smoke", Vector2(x + size * 0.78, -146), 2.2])
	InkArt.shape(ink, PackedVector2Array([Vector2(middle - 60, 60), Vector2(middle + 60, 60), Vector2(middle + 118, 300), Vector2(middle + 92, BACK_EDGE), Vector2(middle - 92, BACK_EDGE), Vector2(middle - 118, 300)]), Color(0.27, 0.24, 0.26), 7.0)
	for y: float in [120.0, 220.0, 320.0, 420.0]:
		ink.draw_line(Vector2(middle - 116, y), Vector2(middle + 116, y), InkArt.INK, 9.0)
		ink.draw_line(Vector2(middle - 116, y - 4), Vector2(middle + 116, y - 4), Color(0.55, 0.35, 0.26), 3.0)
	ink.draw_line(Vector2(middle + 60, 80), Vector2(middle + 230, 330), InkArt.INK, 42.0)
	ink.draw_line(Vector2(middle + 60, 80), Vector2(middle + 230, 330), Color(0.4, 0.3, 0.28), 30.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(middle - 46, BACK_EDGE), Vector2(middle - 46, 520), Vector2(middle, 486), Vector2(middle + 46, 520), Vector2(middle + 46, BACK_EDGE)]), Color(1.0, 0.6, 0.18), 6.0)
	life.append(["flood", Vector2(middle, 550), Color(1.0, 0.5, 0.15)])
	life.append(["blink", Vector2(middle, 52), Color(1.0, 0.25, 0.2)])


func _silos(x: float, size: float, wall: Color) -> void:
	for i: int in 3:
		var left: float = x + 14 + i * size / 3.0
		var wide: float = size / 3.0 - 20.0
		var top: float = 150.0 + (i % 2) * 54.0
		var tone: Color = wall.lerp(Color(0.5, 0.48, 0.48), 0.5)
		InkArt.shape(ink, PackedVector2Array([Vector2(left, top), Vector2(left + wide * 0.5, top - 62), Vector2(left + wide, top)]), tone.darkened(0.2), 5.0)
		InkArt.box(ink, Rect2(left, top, wide, BACK_EDGE - top), tone, 6.0)
		ink.draw_rect(Rect2(left + 4, top + 4, wide * 0.22, BACK_EDGE - top - 8), Color(InkArt.INK, 0.28))
		ink.draw_rect(Rect2(left + wide * 0.66, top + 4, 9, BACK_EDGE - top - 8), Color(1, 1, 1, 0.09))
		for y: float in [top + 70, top + 160, top + 250, top + 340]:
			ink.draw_line(Vector2(left, y), Vector2(left + wide, y), Color(InkArt.INK, 0.55), 4.5)
		WallMarks.streaks(ink, _rng, Vector2(left + 8, top + 72), wide - 20, 4, Color(0.55, 0.28, 0.14, 0.4))
		InkArt.text(ink, Vector2(left + wide * 0.5, top + 226), str(i + 1), 60, Color(0.94, 0.9, 0.82, 0.5), 0, wide)
	StreetKit.paint(ink, Vector2(x + size * 0.36, BACK_EDGE), "ladder", variant, style, {"height": 420.0})


func _front_factory(front: InkBatch) -> void:
	_lamp_at(front, width * 0.36)
	_lamp_at(front, width * 0.86)
	_scatter(front, ["forklift", "pallets", "cable_reel", "truck", "generator", "tyres", "barrier", "pickup", "crates"], 5)


# --- Refinery

func _paint_refinery() -> void:
	for i: int in 3:
		var x: float = 210.0 + i * width / 3.0
		var tone: Color = Color(0.5, 0.45, 0.42).darkened(0.12 * (i % 2)).lerp(style.walls[i % style.walls.size()], 0.3)
		if (i + variant) % 3 == 2:
			_column(x, tone)
			continue
		ink.draw_circle(Vector2(x, 340), 172.0, InkArt.INK)
		ink.draw_circle(Vector2(x, 340), 164.0, tone)
		ink.draw_rect(Rect2(x - 164, 340, 328, BACK_EDGE - 340), tone)
		ink.draw_rect(Rect2(x - 164, 330, 58, BACK_EDGE - 330), Color(InkArt.INK, 0.24))
		for y: float in [340.0, 430.0, 520.0]:
			ink.draw_line(Vector2(x - 166, y), Vector2(x + 166, y), InkArt.INK, 6.0)
			ink.draw_line(Vector2(x - 160, y - 22), Vector2(x + 160, y - 22), Color(0.75, 0.7, 0.62, 0.8), 3.0)
			for k: int in 9:
				ink.draw_line(Vector2(x - 160 + k * 40, y - 22), Vector2(x - 160 + k * 40, y), Color(0.75, 0.7, 0.62, 0.7), 2.5)
		InkArt.shape(ink, PackedVector2Array([Vector2(x, 236), Vector2(x + 44, 284), Vector2(x, 332), Vector2(x - 44, 284)]), Color(0.9, 0.42, 0.16), 5.0)
		InkArt.text(ink, Vector2(x, 298), "33", 38, InkArt.INK, 0, 80)
		WallMarks.streaks(ink, _rng, Vector2(x - 140, 346), 280, 6, Color(0.45, 0.24, 0.13, 0.45))
	# The flare stack burns day and night.
	var flare: float = 210.0 + width / 3.0 + 226.0
	ink.draw_line(Vector2(flare, 616), Vector2(flare, 30), InkArt.INK, 30.0)
	ink.draw_line(Vector2(flare, 616), Vector2(flare, 30), Color(0.6, 0.34, 0.2), 20.0)
	life.append(["fire", Vector2(flare, 34), 1.9])
	_pipes(528, Color(0.5, 0.48, 0.4))
	for i: int in 4:
		var valve: Vector2 = Vector2(width * (0.12 + i * 0.25), 540)
		ink.draw_arc(valve, 21.0, 0.0, TAU, 16, InkArt.INK, 12.0)
		ink.draw_arc(valve, 21.0, 0.0, TAU, 16, Color(0.8, 0.24, 0.18), 6.0)
		ink.draw_line(valve - Vector2(20, 0), valve + Vector2(20, 0), InkArt.INK, 5.0)
	life.append(["steam", Vector2(width * 0.37, 536), 1.2])
	_veil()
	_floor(Color(0.34, 0.3, 0.29), 200.0)
	for i: int in int(width / 84.0):
		ink.draw_colored_polygon(PackedVector2Array([Vector2(i * 84, 650), Vector2(i * 84 + 42, 650), Vector2(i * 84 + 32, 666), Vector2(i * 84 - 10, 666)]), Color(0.9, 0.68, 0.18, 0.6))
	_puddles(7, Color(1.0, 0.6, 0.3))
	_wear(12, Color(0.08, 0.06, 0.08, 0.5))
	_near_shade()


## A distillation column wrapped in stairs and pipes.
func _column(x: float, tone: Color) -> void:
	for part: Array in [[-96.0, 78.0, -60.0], [16.0, 98.0, 40.0]]:
		InkArt.box(ink, Rect2(x + part[0], part[2], part[1], BACK_EDGE - part[2]), tone, 6.0)
		ink.draw_rect(Rect2(x + part[0] + 4, part[2] + 4, part[1] * 0.24, BACK_EDGE - part[2] - 8), Color(InkArt.INK, 0.28))
		for k: int in 6:
			InkArt.box(ink, Rect2(x + part[0] - 12, part[2] + 60 + k * 94, part[1] + 24, 10), Color(0.62, 0.5, 0.3), 3.0)
			for r: int in 5:
				ink.draw_line(Vector2(x + part[0] - 10 + r * (part[1] + 20) / 4.0, part[2] + 34 + k * 94), Vector2(x + part[0] - 10 + r * (part[1] + 20) / 4.0, part[2] + 60 + k * 94), InkArt.INK, 3.0)
	life.append(["steam", Vector2(x - 58, -60), 1.4])
	life.append(["blink", Vector2(x + 64, 34), Color(1.0, 0.25, 0.2)])


func _front_refinery(front: InkBatch) -> void:
	_lamp_at(front, width * 0.08)
	_lamp_at(front, width * 0.6)
	_scatter(front, ["cable_reel", "barrier", "pallets", "generator", "cone", "truck"], 5)


# --- The road beside a moving lorry. Nothing here may look frozen, so the floor stays plain.

func _paint_highway() -> void:
	ink.draw_rect(Rect2(0, 380, width, 120), Color(0.2, 0.17, 0.24))
	for i: int in 6:
		var x: float = i * width / 6.0
		var height: float = _rng.randf_range(90, 270)
		var tone: Color = Color(0.24, 0.19, 0.27).lightened(_rng.randf() * 0.06)
		InkArt.box(ink, Rect2(x, 430 - height, width / 6.0 - 34, height + 60), tone, 5.0)
		for k: int in 4:
			for row: int in int(height / 52.0):
				if _rng.randf() < 0.6:
					ink.draw_rect(Rect2(x + 22 + k * 48, 452 - height + row * 50, 24, 26), Color(1.0, 0.75, 0.4, 0.75))
		if i % 2 == 0:
			FacadeArt.water_tank(ink, Vector2(x + 90, 430 - height), 0.5)
	StreetKit.paint(ink, Vector2(width * 0.44, 500), "billboard", variant, style, {"width": 380.0, "height": 150.0, "legs": 220.0, "words": "YOU ARE LEAVING|THE CITY", "color": "16382e", "ink": "f0ead8"}, life)
	InkArt.box(ink, Rect2(0, 480, width, 80), Color(0.46, 0.43, 0.45), 6.0)
	for i: int in int(width / 100.0):
		InkArt.box(ink, Rect2(i * 100.0, 495, 46, 26), Color(0.9, 0.7, 0.25), 3.0)
		ink.draw_line(Vector2(i * 100.0 + 72, 486), Vector2(i * 100.0 + 72, 556), Color(InkArt.INK, 0.4), 4.0)
	ink.draw_rect(Rect2(0, 560, width, 920), Color(0.2, 0.18, 0.23))
	for i: int in 4:
		ink.draw_rect(Rect2(i * width / 4.0, 1046, 220, 16), Color(0.92, 0.85, 0.6))
	for x: float in [width * 0.1, width * 0.6]:
		InkArt.box(ink, Rect2(x, 60, 18, 430), Color(0.3, 0.3, 0.38), 5.0)
		InkArt.glow(ink, Vector2(x + 60, 74), 110.0, Color(1.0, 0.8, 0.5, 0.6))
		ink.draw_line(Vector2(x + 9, 66), Vector2(x + 80, 66), InkArt.INK, 12.0)


# --- Mabullet's old neighbourhood: boarded windows, burnt cars, and a wall for the dead

func _paint_old_town() -> void:
	var x: float = 0.0
	var index: int = 0
	while x < width - 50.0:
		var size: float = minf(_rng.randf_range(320, 470), width - x)
		if width - x - size < 260.0:
			size = width - x
		if (variant + index) % 5 == 3:
			_ruin_gap(x, size)
		else:
			var top: float = [30.0, 190.0, 100.0, -40.0, 230.0][(variant + index * 2) % 5]
			FacadeArt.building(ink, _rng, style, life, x, size, "ruin" if (variant + index) % 2 == 0 else "brick", top)
			if _rng.randf() < 0.55:
				ShopArt.entrance(ink, _rng, style, life, x, size, style.walls[_rng.randi() % style.walls.size()])
			else:
				ShopArt.front(ink, _rng, style, life, x + 14, size - 28, style.walls[_rng.randi() % style.walls.size()], style.signs[_rng.randi() % style.signs.size()])
		if _rng.randf() < 0.5:
			WallMarks.tag(ink, Vector2(x + size * 0.18, 500), 1, Color(0.85, 0.24, 0.26))
		x += size
		index += 1
	_veil()
	ink.flush()
	_floor(Color(0.29, 0.27, 0.31), 150.0)
	# Rubble along the walls and craters in the street.
	for i: int in 26:
		var at: Vector2 = Vector2(_rng.randf_range(0, width - 40), _rng.randf_range(622, 652))
		InkArt.shape(ink, PackedVector2Array([at, at + Vector2(9, -15), at + Vector2(28, -11), at + Vector2(33, 5), at + Vector2(6, 9)]), style.walls[i % style.walls.size()].darkened(_rng.randf() * 0.25), 3.0)
	for i: int in 2:
		var hole: Vector2 = Vector2(width * (0.3 + i * 0.42) + _rng.randf_range(-60, 60), 950)
		ink.draw_colored_polygon(FigureArt._oval(hole, Vector2(130, 30)), Color(InkArt.INK, 0.6))
		ink.draw_colored_polygon(FigureArt._oval(hole + Vector2(0, 6), Vector2(104, 20)), Color(0.14, 0.13, 0.17))
		for k: int in 6:
			ink.draw_line(hole + Vector2.from_angle(k * 1.05) * Vector2(120, 27), hole + Vector2.from_angle(k * 1.05) * Vector2(180, 43), Color(InkArt.INK, 0.5), 4.0)
	_puddles(4, Color(0.6, 0.6, 0.85))
	_wear(22, Color(0.1, 0.08, 0.12, 0.45))
	_near_shade()


## A house that is not there any more. Its staircase still is.
func _ruin_gap(x: float, size: float) -> void:
	var wall: Color = style.walls[_rng.randi() % style.walls.size()]
	InkArt.shape(ink, PackedVector2Array([Vector2(x, BACK_EDGE), Vector2(x, 260), Vector2(x + 40, 300), Vector2(x + 58, 380), Vector2(x + 96, 420), Vector2(x + 104, 520), Vector2(x + 150, BACK_EDGE)]), wall, 6.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(x + size, BACK_EDGE), Vector2(x + size, 340), Vector2(x + size - 50, 400), Vector2(x + size - 70, 520), Vector2(x + size - 120, BACK_EDGE)]), wall.darkened(0.12), 6.0)
	for i: int in 6:
		InkArt.box(ink, Rect2(x + size * 0.42 + i * 22, BACK_EDGE - 26 - i * 24, 34, 14), Color(0.42, 0.34, 0.32), 3.5)
	for i: int in 3:
		ink.draw_line(Vector2(x + 92 + i * 14, 430 + i * 32), Vector2(x + 146 + i * 20, 396 + i * 26), InkArt.INK, 5.0)
	life.append(["smoke", Vector2(x + size * 0.5, BACK_EDGE - 12), 1.7])


func _front_old_town(front: InkBatch) -> void:
	_lamp_at(front, width * 0.2, "old_lamp")
	_lamp_at(front, width * 0.72, "old_lamp")
	var shrine: float = width * _rng.randf_range(0.36, 0.6)
	if variant % 2 == 0 and is_free(shrine, 120.0):
		set_piece(front, "shrine", shrine, {"words": ["FOR ELIAS", "FOR THE FLOOD STREET NINE", "SHE SANG HERE"][variant % 3], "y": 668.0})
	_scatter(front, ["wreck", "bags", "drum_fire", "suitcases", "barrier", "cart", "wreck", "dumpster", "tree"], 6, 664.0, 700.0, {"bare": true, "concrete": true})


# --- Rooftops

func _paint_roof() -> void:
	# Neighbouring roofs a little lower, then the parapet of this one.
	for i: int in 4:
		var left: float = i * width / 4.0 + _rng.randf_range(-20, 20)
		var top: float = _rng.randf_range(380, 470)
		InkArt.box(ink, Rect2(left, top, width / 4.0 - 30, BACK_EDGE - top), style.walls[i % style.walls.size()].darkened(0.3), 5.0)
		InkArt.box(ink, Rect2(left - 6, top - 10, width / 4.0 - 18, 14), style.walls[i % style.walls.size()].darkened(0.15), 4.0)
		for k: int in 3:
			if _rng.randf() < style.lit:
				ink.draw_rect(Rect2(left + 40 + k * 90, top + 34, 34, 42), Color(style.lights[0], 0.75))
	_veil(1.2)
	InkArt.box(ink, Rect2(-4, 546, width + 8, BACK_EDGE - 546), Color(0.38, 0.31, 0.35), 6.0)
	WallMarks.bricks(ink, _rng, Rect2(0, 556, width, 100), Color(0.38, 0.31, 0.35))
	InkArt.box(ink, Rect2(-10, 526, width + 20, 26), Color(0.5, 0.43, 0.46), 5.0)
	ink.flush()
	_floor(Color(0.29, 0.27, 0.35), 0.0)
	# Tar paper in long strips, mended here and there.
	for i: int in int(width / 170.0) + 1:
		ink.draw_line(Vector2(i * 170.0, BACK_EDGE), Vector2(i * 170.0 - 130.0, 1080), Color(InkArt.INK, 0.35), 5.0)
	for i: int in 5:
		var at: Vector2 = Vector2(_rng.randf_range(40, width - 260), _rng.randf_range(650, 1000))
		ink.draw_colored_polygon(PackedVector2Array([at, at + Vector2(180, 0), at + Vector2(160, 40), at + Vector2(-20, 40)]), Color(0.18, 0.16, 0.22, 0.7))
	_puddles(5, Color(1.0, 0.5, 0.7))
	_wear(10, Color(0.1, 0.09, 0.13, 0.45))
	_near_shade()


func _front_roof(front: InkBatch) -> void:
	match variant % 4:
		0:
			FacadeArt.water_tank(front, Vector2(width * 0.46, 634), 2.0)
		1:
			_stairhouse(front, width * 0.28)
			for i: int in 3:
				FacadeArt._aerial(front, Vector2(width * 0.72 + i * 60, 540 - (i % 2) * 6))
		2:
			_roof_sign(front)
		3:
			_greenhouse(front, width * 0.34)
			# Pigeon loft.
			InkArt.box(front, Rect2(width * 0.7, 480, 190, 150), Color(0.44, 0.34, 0.26), 5.0)
			for i: int in 6:
				InkArt.box(front, Rect2(width * 0.7 + 14 + (i % 3) * 58, 496 + int(i / 3.0) * 62, 44, 46), Color(0.1, 0.08, 0.12), 3.5)
			for i: int in 5:
				life.append(["bird", Vector2(width * 0.7 + 20 + i * 38, 478)])
	for i: int in 3:
		var x: float = width * (0.12 + i * 0.36)
		if not is_free(x, 80.0):
			continue
		InkArt.box(front, Rect2(x - 62, 572, 124, 74), Color(0.52, 0.54, 0.6), 5.0)
		front.draw_rect(Rect2(x - 58, 576, 26, 66), Color(InkArt.INK, 0.25))
		life.append(["big_fan", Vector2(x + 14, 609), 25.0])
		_taken.append(Vector2(x - 80, x + 80))
	WallMarks.cable(front, Vector2(-20, 210), Vector2(width * 0.5, 300), 60.0)
	WallMarks.cable(front, Vector2(width * 0.5, 300), Vector2(width + 20, 220), 60.0)
	life.append(["steam", Vector2(width * 0.94, 612), 1.2])
	_scatter(front, ["crates", "ladder", "pallets", "bags", "table_set", "cable_reel"], 5, 660.0, 700.0, {"height": 170.0})


func _stairhouse(front: InkBatch, x: float) -> void:
	InkArt.box(front, Rect2(x, 330, 300, 310), Color(0.42, 0.34, 0.36), 6.0)
	WallMarks.bricks(front, _rng, Rect2(x + 8, 350, 284, 270), Color(0.42, 0.34, 0.36))
	InkArt.shape(front, PackedVector2Array([Vector2(x - 14, 336), Vector2(x - 14, 316), Vector2(x + 314, 296), Vector2(x + 314, 336)]), Color(0.3, 0.26, 0.31), 5.0)
	InkArt.box(front, Rect2(x + 100, 420, 100, 220), Color(0.2, 0.28, 0.32), 6.0)
	front.draw_circle(Vector2(x + 184, 536), 6.0, Color(0.86, 0.7, 0.36))
	life.append(["lamp", Vector2(x + 150, 394), Color(1.0, 0.82, 0.5), true])
	WallMarks.graffiti(front, _rng, Vector2(x + 250, 520), "UP", 40, style.neons[0])
	_taken.append(Vector2(x - 20, x + 320))


## A great neon sign seen from behind the letters' lamps.
func _roof_sign(front: InkBatch) -> void:
	var board: Rect2 = Rect2(width * 0.16, 110, width * 0.62, 280)
	for i: int in 5:
		var x: float = board.position.x + 30 + i * (board.size.x - 60) / 4.0
		front.draw_line(Vector2(x, 396), Vector2(x, 634), InkArt.INK, 15.0)
		front.draw_line(Vector2(x, 396), Vector2(x, 634), Color(0.32, 0.3, 0.38), 7.0)
		if i < 4:
			front.draw_line(Vector2(x, 634), Vector2(x + (board.size.x - 60) / 4.0, 400), InkArt.INK, 7.0)
	InkArt.box(front, board, Color(0.17, 0.07, 0.18), 8.0)
	for i: int in 9:
		front.draw_line(Vector2(board.position.x + 6, board.position.y + 28 + i * 28), Vector2(board.end.x - 6, board.position.y + 28 + i * 28), Color(InkArt.INK, 0.4), 4.0)
	var words: String = ["SLEEP IS FOR", "THE HONEST"][int(variant / 4.0) % 2]
	InkArt.text(front, board.get_center() + Vector2(0, 26), words, 84, Color(1.0, 0.62, 0.7), 10, board.size.x)
	life.append(["neon", board.grow(-14.0), Color(1.0, 0.35, 0.5), true])
	life.append(["flood", board.get_center(), Color(1.0, 0.35, 0.5, 0.5)])
	_taken.append(Vector2(board.position.x, board.end.x))


func _greenhouse(front: InkBatch, x: float) -> void:
	for i: int in 9:
		front.draw_line(Vector2(x + 20 + i * 36, 636), Vector2(x + 20 + i * 36 + _rng.randf_range(-20, 20), _rng.randf_range(500, 566)), Color(0.24, 0.42, 0.28), 9.0)
	InkArt.shape(front, PackedVector2Array([Vector2(x, 640), Vector2(x, 470), Vector2(x + 170, 400), Vector2(x + 340, 470), Vector2(x + 340, 640)]), Color(0.62, 0.82, 0.84, 0.3), 5.0)
	for i: int in 5:
		front.draw_line(Vector2(x + i * 85, 470 - (70.0 - absf(i - 2) * 35.0)), Vector2(x + i * 85, 640), InkArt.INK, 5.0)
	life.append(["flood", Vector2(x + 170, 540), Color(0.8, 1.0, 0.6, 0.4)])
	_taken.append(Vector2(x - 20, x + 360))


# --- Harbour

func _paint_dock() -> void:
	ink.draw_polygon(PackedVector2Array([Vector2(0, 330), Vector2(width, 330), Vector2(width, BACK_EDGE), Vector2(0, BACK_EDGE)]), PackedColorArray([Color(0.1, 0.2, 0.3), Color(0.1, 0.2, 0.3), Color(0.07, 0.15, 0.22), Color(0.07, 0.15, 0.22)]))
	for i: int in 18:
		var at: Vector2 = Vector2(_rng.randf_range(0, width - 120), _rng.randf_range(346, 540))
		ink.draw_line(at, at + Vector2(_rng.randf_range(30, 120), 0), Color(0.5, 0.75, 0.85, 0.3), 3.5)
	if variant % 3 != 1:
		_ship(width * 0.28, 430.0)
	_crane(width * 0.74, variant % 2 == 0)
	_veil(0.8)
	for i: int in 4:
		if (i + variant) % 4 == 2:
			continue
		for row: int in 1 + _rng.randi() % 3:
			_box(Rect2(20 + i * width / 4.0, BACK_EDGE - 128 - row * 128, width / 4.0 - 40, 128), BOX_COLORS[_rng.randi() % BOX_COLORS.size()].darkened(0.1))
	_veil(0.6)
	ink.flush()
	_floor(Color(0.35, 0.31, 0.29), 80.0)
	# Planks are nailed, cracked and patched.
	for i: int in 30:
		ink.draw_circle(Vector2(_rng.randi_range(0, int(width / 80.0)) * 80.0 - 24, 652 + _rng.randi_range(0, 3) * 100), 3.5, Color(InkArt.INK, 0.6))
	for y: float in [702.0]:
		ink.draw_line(Vector2(0, y), Vector2(width, y), InkArt.INK, 10.0)
		ink.draw_line(Vector2(0, y - 2), Vector2(width, y - 2), Color(0.55, 0.56, 0.6), 4.0)
	_puddles(7, Color(0.5, 0.85, 1.0))
	_wear(10, Color(0.1, 0.12, 0.14, 0.45))
	_near_shade()


func _box(rect: Rect2, color: Color) -> void:
	InkArt.box(ink, rect, color, 6.0)
	ink.draw_rect(Rect2(rect.position + Vector2(3, 3), Vector2(rect.size.x * 0.12, rect.size.y - 6)), Color(InkArt.INK, 0.26))
	for k: int in int(rect.size.x / 25.0):
		ink.draw_line(rect.position + Vector2(16 + k * 25, 12), rect.position + Vector2(16 + k * 25, rect.size.y - 12), Color(InkArt.INK, 0.27), 5.0)
	for corner: Vector2 in [rect.position, Vector2(rect.end.x - 16, rect.position.y), Vector2(rect.position.x, rect.end.y - 12), rect.end - Vector2(16, 12)]:
		ink.draw_rect(Rect2(corner, Vector2(16, 12)), color.lightened(0.25))
	var words: String = ["NORDSUND", "MERIDIAN", "ALBA LINE", "HALE", "KINGS OVERSEAS"][_rng.randi() % 5]
	InkArt.text(ink, rect.get_center() + Vector2(0, 14), words, int(minf(rect.size.x / words.length() * 1.2, 44)), Color(0.96, 0.94, 0.88, 0.7), 0, rect.size.x)
	WallMarks.streaks(ink, _rng, rect.position + Vector2(10, 5), rect.size.x - 30, 3, Color(0.4, 0.22, 0.14, 0.45))


func _ship(x: float, y: float) -> void:
	InkArt.shape(ink, PackedVector2Array([Vector2(x - 420, y - 60), Vector2(x + 430, y - 76), Vector2(x + 380, y + 74), Vector2(x - 350, y + 74)]), Color(0.18, 0.2, 0.27), 6.0)
	ink.draw_line(Vector2(x - 366, y + 38), Vector2(x + 396, y + 34), Color(0.55, 0.22, 0.18), 17.0)
	InkArt.box(ink, Rect2(x - 340, y - 214, 176, 152), Color(0.66, 0.67, 0.66), 5.5)
	for i: int in 8:
		ink.draw_rect(Rect2(x - 326 + (i % 4) * 40, y - 198 + int(i / 4.0) * 52, 26, 24), Color(1.0, 0.85, 0.5) if _rng.randf() < 0.6 else Color(0.2, 0.28, 0.36))
	InkArt.box(ink, Rect2(x - 284, y - 286, 52, 74), Color(0.6, 0.2, 0.17), 5.0)
	life.append(["smoke", Vector2(x - 256, y - 288), 1.3])
	for i: int in 5:
		InkArt.box(ink, Rect2(x - 130 + i * 96, y - 128, 90, 56), BOX_COLORS[(i + variant) % 5].darkened(0.3), 4.0)
	life.append(["blink", Vector2(x + 400, y - 92), Color(0.4, 1.0, 0.6)])


func _crane(crane: float, is_left: bool) -> void:
	var yellow: Color = Color(0.74, 0.52, 0.18)
	var way: float = -1.0 if is_left else 1.0
	for leg: float in [-86.0, 86.0]:
		ink.draw_line(Vector2(crane + leg, 616), Vector2(crane + leg * 0.4, 60), InkArt.INK, 28.0)
		ink.draw_line(Vector2(crane + leg, 616), Vector2(crane + leg * 0.4, 60), yellow, 18.0)
	for y: float in [170.0, 270.0, 370.0, 470.0]:
		var half: float = lerpf(38.0, 84.0, (y - 60.0) / 556.0)
		ink.draw_line(Vector2(crane - half, y), Vector2(crane + half, y), InkArt.INK, 9.0)
		ink.draw_line(Vector2(crane - half, y), Vector2(crane + half + 8, y + 98), InkArt.INK, 6.0)
	ink.draw_line(Vector2(crane + 430 * way, 40), Vector2(crane - 200 * way, 60), InkArt.INK, 36.0)
	ink.draw_line(Vector2(crane + 430 * way, 40), Vector2(crane - 200 * way, 60), yellow, 25.0)
	for i: int in 12:
		ink.draw_line(Vector2(crane + (410 - i * 48) * way, 30), Vector2(crane + (386 - i * 48) * way, 56), InkArt.INK, 4.0)
	InkArt.box(ink, Rect2(crane - 48, 60, 96, 74), Color(0.62, 0.64, 0.66), 5.0)
	InkArt.box(ink, Rect2(crane - 36, 74, 72, 34), Color(0.9, 0.85, 0.6), 4.0)
	life.append(["swing", Vector2(crane + 350 * way, 50), 170.0, "hook", Color.WHITE])
	life.append(["blink", Vector2(crane + 430 * way, 22), Color(1.0, 0.25, 0.2)])


func _front_dock(front: InkBatch) -> void:
	for i: int in 4:
		var x: float = width * (0.09 + i * 0.27)
		if is_free(x, 40.0):
			InkArt.shape(front, PackedVector2Array([Vector2(x - 24, 664), Vector2(x - 17, 632), Vector2(x - 28, 620), Vector2(x + 28, 620), Vector2(x + 17, 632), Vector2(x + 24, 664)]), Color(0.2, 0.21, 0.26), 4.5)
			front.draw_line(Vector2(x - 20, 646), Vector2(x + 21, 640), Color(0.7, 0.6, 0.42), 9.0)
	_lamp_at(front, width * 0.42)
	for i: int in 3:
		life.append(["bird", Vector2(width * 0.42 + i * 30 - 20, 250.0 - 2.0)] if i == 0 else ["bird", Vector2(width * 0.55 + i * 40, 668)])
	_scatter(front, ["crates", "cable_reel", "forklift", "pallets", "tyres", "boxes", "truck", "bags"], 5, 676.0, 706.0)


# --- On board

func _paint_deck() -> void:
	ink.draw_rect(Rect2(0, 420, width, BACK_EDGE - 420), Color(0.08, 0.17, 0.26))
	for i: int in 12:
		var at: Vector2 = Vector2(_rng.randf_range(0, width - 120), _rng.randf_range(434, 600))
		ink.draw_line(at, at + Vector2(_rng.randf_range(40, 130), 0), Color(0.5, 0.75, 0.85, 0.3), 4.0)
	# The superstructure, storey by storey.
	var white: Color = Color(0.66, 0.67, 0.66)
	var left: float = width * 0.1
	var size: float = width * 0.46
	for row: int in 3:
		var inset: float = row * 34.0
		var y: float = 436.0 - row * 150.0
		InkArt.box(ink, Rect2(left + inset, y, size - inset * 2.0, 184), white.darkened(row * 0.05), 6.0)
		ink.draw_rect(Rect2(left + inset + 4, y + 4, 60, 176), Color(InkArt.INK, 0.2))
		InkArt.box(ink, Rect2(left + inset - 14, y - 10, size - inset * 2.0 + 28, 14), white.lightened(0.14), 4.0)
		for i: int in int((size - inset * 2.0 - 60) / 92.0):
			var at: Vector2 = Vector2(left + inset + 86 + i * 92, y + 66)
			ink.draw_circle(at, 29.0, InkArt.INK)
			ink.draw_circle(at, 24.0, Color(0.7, 0.55, 0.3))
			ink.draw_circle(at, 18.0, Color(1.0, 0.82, 0.5) if _rng.randf() < 0.45 else Color(0.16, 0.25, 0.34))
		for i: int in 12:
			ink.draw_line(Vector2(left + inset + i * (size - inset * 2.0) / 11.0, y - 42), Vector2(left + inset + i * (size - inset * 2.0) / 11.0, y - 8), InkArt.INK, 3.0)
		ink.draw_line(Vector2(left + inset, y - 42), Vector2(left + size - inset, y - 42), InkArt.INK, 5.0)
	WallMarks.streaks(ink, _rng, Vector2(left, 446), size, 12, Color(0.55, 0.3, 0.17, 0.5))
	var funnel: float = width * 0.68
	InkArt.shape(ink, PackedVector2Array([Vector2(funnel, 470), Vector2(funnel + 24, 70), Vector2(funnel + 164, 70), Vector2(funnel + 176, 470)]), Color(0.58, 0.18, 0.16), 7.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(funnel + 17, 180), Vector2(funnel + 21, 122), Vector2(funnel + 165, 122), Vector2(funnel + 168, 180)]), Color(0.9, 0.88, 0.84), 5.0)
	life.append(["smoke", Vector2(funnel + 94, 64), 2.4])
	# A lifeboat under its cover.
	InkArt.shape(ink, InkArt.smooth(PackedVector2Array([Vector2(width * 0.86, 420), Vector2(width * 0.99, 420), Vector2(width * 0.97, 474), Vector2(width * 0.88, 474)])), Color(0.82, 0.42, 0.18), 5.0)
	ink.draw_polyline(PackedVector2Array([Vector2(width * 0.87, 600), Vector2(width * 0.87, 340), Vector2(width * 0.9, 320), Vector2(width * 0.9, 420)]), InkArt.INK, 11.0)
	_veil()
	for i: int in int(width / 110.0) + 1:
		ink.draw_line(Vector2(i * 110.0, 470), Vector2(i * 110.0, 612), InkArt.INK, 9.0)
	for y: float in [476.0, 526.0, 572.0]:
		ink.draw_line(Vector2(0, y), Vector2(width, y), InkArt.INK, 9.0)
		ink.draw_line(Vector2(0, y), Vector2(width, y), Color(0.78, 0.8, 0.84), 4.0)
	for x: float in [width * 0.22, width * 0.78]:
		ink.draw_arc(Vector2(x, 528), 33.0, 0.0, TAU, 24, InkArt.INK, 21.0)
		ink.draw_arc(Vector2(x, 528), 33.0, 0.0, TAU, 24, Color(0.9, 0.88, 0.84), 14.0)
		for i: int in 4:
			ink.draw_arc(Vector2(x, 528), 33.0, i * PI * 0.5, i * PI * 0.5 + 0.5, 6, Color(0.84, 0.36, 0.2), 14.0)
	ink.flush()
	_floor(Color(0.31, 0.38, 0.39), 120.0)
	for i: int in int(width / 120.0):
		for y: float in [668.0, 744.0, 850.0, 990.0]:
			ink.draw_circle(Vector2(i * 120.0 + 14, y + 9), 3.0, Color(InkArt.INK, 0.5))
	_puddles(6, Color(0.6, 0.85, 1.0))
	_wear(12, Color(0.42, 0.24, 0.15, 0.35))
	_near_shade()


func _front_deck(front: InkBatch) -> void:
	for x: float in [width * 0.14, width * 0.84]:
		# Air scoops.
		if is_free(x, 60.0):
			InkArt.box(front, Rect2(x - 21, 560, 42, 100), Color(0.72, 0.73, 0.72), 5.0)
			InkArt.shape(front, InkArt.smooth(PackedVector2Array([Vector2(x - 24, 566), Vector2(x - 30, 508), Vector2(x + 10, 484), Vector2(x + 48, 496), Vector2(x + 44, 548), Vector2(x + 22, 566)])), Color(0.72, 0.73, 0.72), 5.0)
			front.draw_circle(Vector2(x + 38, 521), 23.0, Color(0.5, 0.16, 0.16))
			_taken.append(Vector2(x - 60, x + 60))
	_scatter(front, ["cable_reel", "crates", "pallets", "sandbags", "boxes"], 5, 670.0, 704.0)


# --- Behind the wire

func _paint_compound() -> void:
	var stone: Color = style.walls[0]
	InkArt.box(ink, Rect2(-4, 214, width + 8, BACK_EDGE - 214), stone, 7.0)
	WallMarks.panels(ink, Rect2(0, 220, width, 390), stone, Vector2(200, 130))
	WallMarks.streaks(ink, _rng, Vector2(0, 222), width, 16, Color(InkArt.INK, 0.2))
	for i: int in int(width / 100.0):
		ink.draw_circle(Vector2(i * 100.0 + 20, 244), 4.5, Color(InkArt.INK, 0.6))
	InkArt.box(ink, Rect2(-6, 204, width + 12, 18), stone.lightened(0.16), 5.0)
	for i: int in int(width / 34.0) + 1:
		ink.draw_arc(Vector2(i * 34.0, 186), 22.0, 0.0, TAU, 12, Color(0.6, 0.63, 0.69), 3.0)
	for i: int in int(width / 160.0) + 1:
		ink.draw_line(Vector2(i * 160.0, 210), Vector2(i * 160.0 + 26, 150), InkArt.INK, 7.0)
	match variant % 4:
		0:
			_gate(width * 0.6)
		1:
			for i: int in 5:
				var pane: Rect2 = Rect2(width * 0.1 + i * 170, 300, 110, 46)
				InkArt.box(ink, pane, Color(1.0, 0.9, 0.58) if _rng.randf() < 0.4 else Color(0.09, 0.1, 0.15), 5.0)
				for k: int in 4:
					ink.draw_line(Vector2(pane.position.x + 18 + k * 25, pane.position.y), Vector2(pane.position.x + 18 + k * 25, pane.end.y), InkArt.INK, 5.0)
		2:
			InkArt.text(ink, Vector2(width * 0.42, 500), "SECTOR %s" % ["A", "B", "C"][int(variant / 4.0) % 3], 110, Color(0.9, 0.88, 0.76, 0.24), 0, 1000)
			WallMarks.bullet_holes(ink, _rng, Vector2(width * 0.74, 470), 14, 110.0)
		3:
			WallMarks.vent(ink, Rect2(width * 0.2, 420, 190, 130), Color(0.36, 0.39, 0.4))
			life.append(["steam", Vector2(width * 0.26, 430), 1.0])
	_tower(width * (0.25 if variant % 2 == 0 else 0.7), stone)
	_veil()
	ink.flush()
	_sign(Vector2(width * 0.48, 390), ["KEEP OUT", "ARMED RESPONSE", "NO WAY BACK"][variant % 3], 44, Color(0.98, 0.85, 0.3), Color(0.14, 0.13, 0.14))
	_floor(Color(0.28, 0.3, 0.31), 210.0)
	for i: int in int(width / 100.0):
		ink.draw_colored_polygon(PackedVector2Array([Vector2(i * 100, 652), Vector2(i * 100 + 50, 652), Vector2(i * 100 + 40, 668), Vector2(i * 100 - 10, 668)]), Color(0.9, 0.72, 0.2, 0.5))
	StreetKit.paint(ink, Vector2(width * 0.55, 930), "skid", variant, style, {"width": 700.0})
	_puddles(6, Color(0.9, 0.9, 0.7))
	_wear(12, Color(0.1, 0.11, 0.13, 0.45))
	_near_shade()


func _gate(x: float) -> void:
	InkArt.box(ink, Rect2(x - 190, 296, 380, BACK_EDGE - 296), Color(0.2, 0.22, 0.24), 7.0)
	ink.draw_line(Vector2(x, 300), Vector2(x, 612), InkArt.INK, 8.0)
	for i: int in 9:
		ink.draw_colored_polygon(PackedVector2Array([Vector2(x - 184 + i * 42, 560), Vector2(x - 163 + i * 42, 560), Vector2(x - 178 + i * 42, 610), Vector2(x - 184 + i * 42, 610)]), Color(0.92, 0.72, 0.18))
	for side: float in [-1.0, 1.0]:
		for i: int in 3:
			InkArt.box(ink, Rect2(x + side * 95 - 70, 320 + i * 78, 140, 62), Color(0.26, 0.29, 0.31), 4.0)
	life.append(["blink", Vector2(x - 206, 300), Color(1.0, 0.25, 0.18)])
	life.append(["blink", Vector2(x + 206, 300), Color(1.0, 0.25, 0.18)])


func _tower(tower: float, stone: Color) -> void:
	InkArt.box(ink, Rect2(tower - 66, 60, 132, BACK_EDGE - 60), stone.darkened(0.2), 7.0)
	for i: int in 5:
		ink.draw_line(Vector2(tower - 62, 120 + i * 100), Vector2(tower + 62, 200 + i * 100), Color(InkArt.INK, 0.4), 6.0)
	InkArt.box(ink, Rect2(tower - 110, -60, 220, 130), stone.lightened(0.04), 7.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(tower - 130, -58), Vector2(tower - 90, -110), Vector2(tower + 90, -110), Vector2(tower + 130, -58)]), stone.darkened(0.3), 6.0)
	InkArt.box(ink, Rect2(tower - 86, -36, 172, 60), Color(1.0, 0.9, 0.55), 5.0)
	# Somebody is always looking.
	ink.draw_circle(Vector2(tower + 24, -10), 13.0, Color(InkArt.INK, 0.85))
	ink.draw_rect(Rect2(tower + 6, 2, 36, 22), Color(InkArt.INK, 0.85))
	life.append(["scan", Vector2(tower, 74), Color(1.0, 0.95, 0.7)])


func _front_compound(front: InkBatch) -> void:
	StreetKit.paint(front, Vector2(width * 0.325, 654), "floodlight", variant, style, {}, life)
	_taken.append(Vector2(width * 0.325 - 60, width * 0.325 + 60))
	_scatter(front, ["sandbags", "barrier", "generator", "crates", "covenant_van", "cable_reel", "tyres"], 5, 668.0, 704.0, {"concrete": true})


# --- The bridge out of town

func _paint_bridge() -> void:
	ink.draw_polygon(PackedVector2Array([Vector2(0, 430), Vector2(width, 430), Vector2(width, BACK_EDGE), Vector2(0, BACK_EDGE)]), PackedColorArray([Color(0.1, 0.15, 0.26), Color(0.1, 0.15, 0.26), Color(0.06, 0.1, 0.17), Color(0.06, 0.1, 0.17)]))
	for i: int in 14:
		var at: Vector2 = Vector2(_rng.randf_range(0, width - 120), _rng.randf_range(446, 600))
		ink.draw_line(at, at + Vector2(_rng.randf_range(24, 90), 0), Color(0.6, 0.72, 0.95, 0.26), 3.0)
	_veil(0.7)
	var iron: Color = Color(0.44, 0.2, 0.21)
	for i: int in 3:
		var x: float = i * width / 2.0
		for side: float in [-34.0, 22.0]:
			InkArt.box(ink, Rect2(x + side, -400, 24, BACK_EDGE + 400), iron, 6.0)
		for k: int in 9:
			ink.draw_line(Vector2(x - 20, -330 + k * 104), Vector2(x + 34, -226 + k * 104), InkArt.INK, 11.0)
			ink.draw_line(Vector2(x - 20, -330 + k * 104), Vector2(x + 34, -226 + k * 104), iron.lightened(0.12), 5.0)
			InkArt.box(ink, Rect2(x - 40, -338 + k * 104, 92, 13), iron.lightened(0.06), 4.0)
	for i: int in 13:
		var t: float = i / 12.0
		var sag: float = 60.0 + 340.0 * (1.0 - pow(absf(fmod(t * 2.0, 1.0) * 2.0 - 1.0), 2.0))
		ink.draw_line(Vector2(t * width, sag), Vector2(t * width, 520), Color(InkArt.INK, 0.9), 6.0)
	for half: int in 2:
		var points: PackedVector2Array = []
		for i: int in 13:
			var t: float = i / 12.0
			points.append(Vector2((half + t) * width * 0.5, 60.0 + 340.0 * (1.0 - pow(absf(t * 2.0 - 1.0), 2.0))))
		ink.draw_polyline(points, InkArt.INK, 22.0)
		ink.draw_polyline(points, iron.lightened(0.2), 12.0)
		for i: int in range(2, 11, 2):
			life.append(["blink" if i == 6 else "lamp", points[i], Color(1.0, 0.84, 0.55)] + ([false] if i != 6 else []))
	InkArt.box(ink, Rect2(-4, 516, width + 8, 26), iron, 5.0)
	for i: int in int(width / 60.0) + 1:
		ink.draw_line(Vector2(i * 60.0, 540), Vector2(i * 60.0, 612), InkArt.INK, 8.0)
		ink.draw_line(Vector2(i * 60.0, 540), Vector2(i * 60.0 + 60, 612), Color(InkArt.INK, 0.7), 4.0)
	ink.flush()
	_floor(Color(0.23, 0.23, 0.29), 0.0)
	InkArt.box(ink, Rect2(-4, 690, width + 8, 14), Color(0.42, 0.42, 0.48), 4.0)
	# Expansion joints.
	for x: float in [width * 0.25, width * 0.75]:
		ink.draw_colored_polygon(PackedVector2Array([Vector2(x, BACK_EDGE + 4), Vector2(x + 22, BACK_EDGE + 4), Vector2(x - 108, 1080), Vector2(x - 142, 1080)]), Color(0.1, 0.1, 0.14))
	for i: int in int(width / 320.0):
		ink.draw_rect(Rect2(i * 320 + 60, 1010, 170, 14), Color(0.85, 0.78, 0.5, 0.55))
	StreetKit.paint(ink, Vector2(width * 0.5, 940), "skid", variant, style, {"width": 900.0})
	_puddles(8, Color(0.7, 0.8, 1.0))
	_wear(10, Color(0.1, 0.1, 0.14, 0.45), 720.0)
	_near_shade()


func _front_bridge(front: InkBatch) -> void:
	_lamp_at(front, width * 0.26)
	_lamp_at(front, width * 0.76)
	_scatter(front, ["car", "barrier", "truck", "cone", "suitcases", "hatch", "wreck"], 4, 668.0, 688.0, {"concrete": true, "loaded": true, "hazard": true})


# --- Slides past the lift. Its height is one period of the loop.

func _paint_shaft() -> void:
	ink.draw_rect(Rect2(0, 0, width, 1200), Color(0.12, 0.12, 0.17))
	for row: int in 3:
		var y: float = row * 400.0
		InkArt.box(ink, Rect2(-4, y, width + 8, 46), Color(0.3, 0.3, 0.36), 6.0)
		for i: int in int(width / 50.0):
			ink.draw_circle(Vector2(i * 50.0 + 20, y + 23), 4.0, InkArt.INK)
		for i: int in 5:
			var x: float = 60.0 + i * width / 5.0
			match (i + row) % 3:
				0:
					InkArt.box(ink, Rect2(x, y + 110, 180, 220), Color(0.36, 0.32, 0.26), 5.0)
					ink.draw_line(Vector2(x + 90, y + 112), Vector2(x + 90, y + 328), InkArt.INK, 5.0)
					InkArt.text(ink, Vector2(x + 90, y + 98), str(38 - row * 4 + i), 34, Color(1.0, 0.75, 0.35), 0, 100)
				1:
					WallMarks.vent(ink, Rect2(x + 20, y + 150, 150, 120), Color(0.27, 0.29, 0.35))
				2:
					InkArt.box(ink, Rect2(x + 30, y + 130, 120, 160), Color(0.2, 0.24, 0.3), 5.0)
					for k: int in 4:
						ink.draw_circle(Vector2(x + 60 + (k % 2) * 58, y + 170 + int(k / 2.0) * 58), 11.0, [Color(0.4, 0.9, 0.5), Color(1.0, 0.7, 0.3)][k % 2])
		for x: float in [width * 0.18, width * 0.66]:
			ink.draw_line(Vector2(x, y + 46), Vector2(x + 100, y + 400), Color(0.24, 0.25, 0.31), 13.0)
	for x: float in [width * 0.06, width * 0.5, width * 0.94]:
		ink.draw_line(Vector2(x, 0), Vector2(x, 1200), InkArt.INK, 34.0)
		ink.draw_line(Vector2(x, 0), Vector2(x, 1200), Color(0.45, 0.47, 0.54), 20.0)
	for x: float in [width * 0.3, width * 0.33, width * 0.7]:
		ink.draw_line(Vector2(x, 0), Vector2(x, 1200), InkArt.INK, 8.0)


func _front_shaft(_front_ink: InkBatch) -> void:
	life.clear()

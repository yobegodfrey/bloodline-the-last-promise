class_name FacadeArt
extends RefCounted
## Buildings, floor by floor. Kind, height, windows, roof, wear and additions differ from one to the next.
## `life` collects what moves: see SceneryLife.

const BASE: float = 616.0
const SHOP_TOP: float = 392.0
const KINDS: PackedStringArray = ["brick", "stone", "loft", "office", "hotel", "ruin"]
const METAL: Color = Color(0.24, 0.25, 0.31)


static func building(ink: InkBatch, rng: RandomNumberGenerator, style: SceneryStyle, life: Array, x: float, size: float, kind: String, top: float) -> void:
	var wall: Color = style.walls[rng.randi() % style.walls.size()]
	wall = wall.lightened(rng.randf_range(0.0, 0.07)) if rng.randf() < 0.5 else wall.darkened(rng.randf_range(0.0, 0.12))
	_roof(ink, rng, life, x, size, top, wall, kind)
	InkArt.box(ink, Rect2(x, top, size, BASE - top), wall, 6.0)
	var area: Rect2 = Rect2(x + 6, top + 20, size - 12, SHOP_TOP - top - 24)
	if area.size.y > 60.0:
		if kind == "office":
			WallMarks.panels(ink, area, wall, Vector2(size / 3.0, 92))
		elif kind == "stone":
			WallMarks.panels(ink, area, wall, Vector2(9999, 46))
		else:
			WallMarks.bricks(ink, rng, area, wall)
	ink.draw_rect(Rect2(x + 3, top, size * 0.13, BASE - top), Color(InkArt.INK, 0.26))
	WallMarks.streaks(ink, rng, Vector2(x + 10, top + 8), size - 30, 3 + int(style.decay * 8.0), Color(InkArt.INK, 0.17))
	_windows(ink, rng, style, life, x, size, kind, top, wall)
	_cornice(ink, x, size, top, wall, kind)
	_additions(ink, rng, style, life, x, size, kind, top, wall)


static func _windows(ink: InkBatch, rng: RandomNumberGenerator, style: SceneryStyle, life: Array, x: float, size: float, kind: String, top: float, wall: Color) -> void:
	var cell: Vector2 = {"brick": Vector2(118, 126), "stone": Vector2(134, 142), "loft": Vector2(186, 150), "office": Vector2(size - 40.0, 92), "hotel": Vector2(104, 116), "ruin": Vector2(128, 132)}[kind]
	var glass: Vector2 = {"brick": Vector2(64, 84), "stone": Vector2(62, 100), "loft": Vector2(140, 104), "office": Vector2(size - 64.0, 50), "hotel": Vector2(54, 74), "ruin": Vector2(66, 86)}[kind]
	var columns: int = maxi(int((size - 24.0) / cell.x), 1)
	var gap: float = size / columns
	var y: float = top + 42.0
	while y + glass.y < SHOP_TOP - 12.0:
		for column: int in columns:
			var rect: Rect2 = Rect2(x + gap * (column + 0.5) - glass.x * 0.5, y, glass.x, glass.y)
			if kind == "office":
				_ribbon(ink, rng, style, rect)
			else:
				_window(ink, rng, style, life, rect, kind, wall)
		y += cell.y


static func _window(ink: InkBatch, rng: RandomNumberGenerator, style: SceneryStyle, life: Array, rect: Rect2, kind: String, wall: Color) -> void:
	var trim: Color = wall.lightened(0.2)
	var roll: float = rng.randf()
	var is_broken: bool = roll < style.decay * 0.3 or kind == "ruin" and roll < 0.55
	var lit: bool = not is_broken and rng.randf() < style.lit
	var pane: Color = style.lights[0 if rng.randf() < 0.72 else rng.randi() % style.lights.size()] if lit else Color(0.09, 0.11, 0.19)
	# The frame, then the glass, then whoever lives behind it.
	InkArt.box(ink, rect.grow(7.0), trim.darkened(0.12), 3.5)
	InkArt.box(ink, rect, pane, 4.0)
	if lit:
		_home(ink, rng, life, rect, pane)
	elif not is_broken:
		# Night sky in dark glass.
		ink.draw_colored_polygon(PackedVector2Array([
			rect.position + Vector2(rect.size.x * 0.1, rect.size.y), rect.position + Vector2(rect.size.x * 0.62, 0), rect.position + Vector2(rect.size.x * 0.88, 0), rect.position + Vector2(rect.size.x * 0.36, rect.size.y),
		]), Color(0.55, 0.65, 0.95, 0.1))
	if is_broken:
		_broken(ink, rng, rect, rng.randf() < 0.55)
	var middle: float = rect.position.y + rect.size.y * 0.48
	if kind == "loft":
		for i: int in 3:
			ink.draw_line(Vector2(rect.position.x + rect.size.x * (i + 1) * 0.25, rect.position.y), Vector2(rect.position.x + rect.size.x * (i + 1) * 0.25, rect.end.y), InkArt.INK, 3.5)
		for i: int in 2:
			ink.draw_line(Vector2(rect.position.x, rect.position.y + rect.size.y * (i + 1) / 3.0), Vector2(rect.end.x, rect.position.y + rect.size.y * (i + 1) / 3.0), InkArt.INK, 3.5)
	elif not is_broken:
		ink.draw_line(Vector2(rect.position.x, middle), Vector2(rect.end.x, middle), InkArt.INK, 5.0)
		if kind in ["brick", "hotel"]:
			ink.draw_line(Vector2(rect.get_center().x, rect.position.y), Vector2(rect.get_center().x, rect.end.y), InkArt.INK, 3.5)
	# Lintel and sill.
	if kind == "stone":
		InkArt.shape(ink, PackedVector2Array([rect.position + Vector2(-12, -8), rect.position + Vector2(rect.size.x * 0.5, -30), rect.position + Vector2(rect.size.x + 12, -8)]), trim, 4.0)
	else:
		InkArt.box(ink, Rect2(rect.position.x - 9, rect.position.y - 15, rect.size.x + 18, 10), trim, 3.0)
	InkArt.box(ink, Rect2(rect.position.x - 12, rect.end.y + 4, rect.size.x + 24, 10), trim.lightened(0.08), 3.0)
	if is_broken or kind == "loft":
		return
	match rng.randi() % 9:
		0:
			air_conditioner(ink, life, Vector2(rect.position.x + 6, rect.end.y - 32), rect.size.x - 12)
		1:
			_flower_box(ink, rng, Vector2(rect.position.x - 6, rect.end.y), rect.size.x + 12, style.decay)
		2:
			for side: float in [rect.position.x - 26, rect.end.x + 6]:
				InkArt.box(ink, Rect2(side, rect.position.y, 20, rect.size.y), trim.lerp(Color(0.2, 0.42, 0.4), 0.5), 3.5)
				for i: int in 5:
					ink.draw_line(Vector2(side + 4, rect.position.y + 10 + i * 16), Vector2(side + 16, rect.position.y + 10 + i * 16), Color(InkArt.INK, 0.5), 2.5)


## Curtains, blinds, a plant, a lamp, a person, or the flicker of a television.
static func _home(ink: InkBatch, rng: RandomNumberGenerator, life: Array, rect: Rect2, pane: Color) -> void:
	var dark: Color = pane.darkened(0.42)
	ink.draw_rect(Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.2)), pane.lightened(0.25))
	match rng.randi() % 6:
		0:
			for side: int in 2:
				var from: float = rect.position.x if side == 0 else rect.end.x
				var way: float = 1.0 if side == 0 else -1.0
				ink.draw_colored_polygon(PackedVector2Array([Vector2(from, rect.position.y), Vector2(from + way * rect.size.x * 0.42, rect.position.y), Vector2(from + way * rect.size.x * 0.16, rect.end.y), Vector2(from, rect.end.y)]), dark)
		1:
			var y: float = rect.position.y + 6.0
			while y < rect.position.y + rect.size.y * 0.65:
				ink.draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), dark, 3.0)
				y += 8.0
		2:
			var at: Vector2 = Vector2(rect.position.x + rect.size.x * rng.randf_range(0.35, 0.65), rect.end.y)
			ink.draw_circle(at + Vector2(0, -rect.size.y * 0.52), 10.0, Color(InkArt.INK, 0.8))
			ink.draw_colored_polygon(PackedVector2Array([at + Vector2(-19, 0), at + Vector2(-14, -rect.size.y * 0.4), at + Vector2(14, -rect.size.y * 0.4), at + Vector2(19, 0)]), Color(InkArt.INK, 0.8))
		3:
			var pot: Vector2 = Vector2(rect.position.x + rect.size.x * 0.3, rect.end.y)
			for i: int in 3:
				ink.draw_line(pot, pot + Vector2((i - 1) * 13, -34 - (i % 2) * 9), Color(0.16, 0.3, 0.2), 6.0)
			ink.draw_rect(Rect2(pot + Vector2(-9, -12), Vector2(18, 12)), dark)
		4:
			life.append(["tv", rect.grow(-3.0), rng.randf() * 9.0])
		5:
			ink.draw_line(Vector2(rect.get_center().x, rect.position.y), Vector2(rect.get_center().x, rect.position.y + 22), Color(InkArt.INK, 0.8), 2.5)
			ink.draw_colored_polygon(PackedVector2Array([Vector2(rect.get_center().x - 7, rect.position.y + 20), Vector2(rect.get_center().x + 7, rect.position.y + 20), Vector2(rect.get_center().x + 15, rect.position.y + 32), Vector2(rect.get_center().x - 15, rect.position.y + 32)]), Color(InkArt.INK, 0.8))
			ink.draw_circle(Vector2(rect.get_center().x, rect.position.y + 34), 7.0, Color(1.0, 0.97, 0.82))


static func _broken(ink: InkBatch, rng: RandomNumberGenerator, rect: Rect2, is_boarded: bool) -> void:
	var centre: Vector2 = rect.position + rect.size * Vector2(rng.randf_range(0.35, 0.65), rng.randf_range(0.35, 0.6))
	for i: int in 6:
		var way: Vector2 = Vector2.from_angle(TAU * i / 6.0 + rng.randf() * 0.5)
		var tip: Vector2 = centre + way * 14.0
		var edge: Vector2 = Vector2(rect.position.x if way.x < 0 else rect.end.x, clampf(centre.y + way.y * rect.size.y * 0.6, rect.position.y, rect.end.y))
		ink.draw_colored_polygon(PackedVector2Array([tip, edge, Vector2(edge.x, clampf(edge.y + 18.0, rect.position.y, rect.end.y)) + Vector2(0.0, 0.01)]), Color(0.5, 0.6, 0.72, 0.4))
	if is_boarded:
		for i: int in 3:
			var y: float = rect.position.y + rect.size.y * (0.16 + i * 0.32)
			var tilt: float = rng.randf_range(-9, 9)
			var wood: Color = Color(0.52, 0.39, 0.27).darkened(rng.randf_range(0.0, 0.25))
			ink.draw_line(Vector2(rect.position.x - 9, y), Vector2(rect.end.x + 9, y + tilt), InkArt.INK, 23.0)
			ink.draw_line(Vector2(rect.position.x - 8, y), Vector2(rect.end.x + 8, y + tilt), wood, 16.0)
			ink.draw_circle(Vector2(rect.position.x, y), 2.5, InkArt.INK)
			ink.draw_circle(Vector2(rect.end.x, y + tilt), 2.5, InkArt.INK)


## A row of office windows, some desks still busy.
static func _ribbon(ink: InkBatch, rng: RandomNumberGenerator, style: SceneryStyle, rect: Rect2) -> void:
	InkArt.box(ink, rect.grow(5.0), Color(0.4, 0.43, 0.5), 3.5)
	var count: int = maxi(int(rect.size.x / 48.0), 1)
	var wide: float = rect.size.x / count
	for i: int in count:
		var lit: bool = rng.randf() < style.lit
		var pane: Color = style.lights[-1].lightened(0.15) if lit else Color(0.11, 0.15, 0.24)
		InkArt.box(ink, Rect2(rect.position.x + i * wide, rect.position.y, wide, rect.size.y), pane, 3.0)
		if lit:
			ink.draw_rect(Rect2(rect.position.x + i * wide + 8, rect.end.y - 15, wide - 18, 13), Color(InkArt.INK, 0.45))
		elif rng.randf() < 0.4:
			ink.draw_rect(Rect2(rect.position.x + i * wide + 3, rect.position.y + 3, wide - 6, rect.size.y * 0.45), Color(0.3, 0.34, 0.42))


static func air_conditioner(ink: InkBatch, life: Array, at: Vector2, size: float) -> void:
	InkArt.box(ink, Rect2(at, Vector2(size, 36)), Color(0.62, 0.64, 0.66), 4.0)
	ink.draw_rect(Rect2(at + Vector2(3, 26), Vector2(size - 6, 8)), Color(0.42, 0.43, 0.48))
	for i: int in 3:
		ink.draw_line(at + Vector2(6, 9 + i * 6), at + Vector2(size * 0.45, 9 + i * 6), Color(InkArt.INK, 0.6), 2.5)
	ink.draw_circle(at + Vector2(size * 0.72, 16), 11.0, InkArt.INK)
	life.append(["fan", at + Vector2(size * 0.72, 16), 9.0])
	ink.draw_line(at + Vector2(size * 0.2, 38), at + Vector2(size * 0.2, 60), Color(InkArt.INK, 0.25), 4.0)


static func _flower_box(ink: InkBatch, rng: RandomNumberGenerator, at: Vector2, size: float, decay: float) -> void:
	for i: int in int(size / 12.0):
		var spot: Vector2 = at + Vector2(8 + i * 12, -2)
		ink.draw_line(spot, spot + Vector2(rng.randf_range(-5, 5), -rng.randf_range(12, 24)), Color(0.24, 0.4, 0.26).lerp(Color(0.4, 0.33, 0.2), decay), 5.0)
		if rng.randf() < 0.6 - decay * 0.5:
			ink.draw_circle(spot + Vector2(0, -20), 5.0, [Color(0.9, 0.5, 0.55), Color(0.95, 0.8, 0.4), Color(0.8, 0.7, 0.95)][i % 3])
	InkArt.box(ink, Rect2(at, Vector2(size, 16)), Color(0.5, 0.3, 0.22), 3.5)


static func _cornice(ink: InkBatch, x: float, size: float, top: float, wall: Color, kind: String) -> void:
	var trim: Color = wall.lightened(0.16)
	match kind:
		"stone", "hotel":
			InkArt.box(ink, Rect2(x - 12, top - 20, size + 24, 16), trim.lightened(0.08), 4.5)
			InkArt.box(ink, Rect2(x - 5, top - 5, size + 10, 18), trim, 4.0)
			for i: int in int(size / 30.0):
				ink.draw_rect(Rect2(x + 8 + i * 30, top + 14, 13, 10), trim.darkened(0.3))
		"ruin":
			var edge: PackedVector2Array = [Vector2(x - 3, top + 22)]
			for i: int in 9:
				edge.append(Vector2(x + size * i / 8.0, top - [16, 4, 14, -8, 10, 18, 0, 12, 6][i]))
			edge.append(Vector2(x + size + 3, top + 22))
			InkArt.shape(ink, edge, wall, 5.0)
		"office":
			InkArt.box(ink, Rect2(x - 4, top - 10, size + 8, 16), trim, 4.5)
		_:
			InkArt.box(ink, Rect2(x - 8, top - 16, size + 16, 22), trim, 4.5)
			ink.draw_line(Vector2(x - 4, top + 14), Vector2(x + size + 4, top + 14), Color(InkArt.INK, 0.35), 5.0)


## What stands on top. Drawn first, so its feet are behind the edge.
static func _roof(ink: InkBatch, rng: RandomNumberGenerator, life: Array, x: float, size: float, top: float, wall: Color, kind: String) -> void:
	if top < -40.0:
		return
	var spots: Array[float] = [x + size * 0.24, x + size * 0.72]
	var order: int = rng.randi() % 6
	for i: int in 2:
		var at: Vector2 = Vector2(spots[i], top - 12)
		match (order + i * 2) % 6 if kind != "ruin" else 5:
			0:
				water_tank(ink, at, 0.8)
			1:
				_aerial(ink, at)
				life.append(["blink", at + Vector2(0, -124), Color(1.0, 0.25, 0.2)])
			2:
				InkArt.box(ink, Rect2(at.x - 46, at.y - 62, 92, 66), wall.darkened(0.15), 4.5)
				InkArt.box(ink, Rect2(at.x - 54, at.y - 72, 108, 13), wall.lightened(0.1), 4.0)
				InkArt.box(ink, Rect2(at.x - 16, at.y - 48, 32, 50), Color(0.2, 0.2, 0.26), 4.0)
			3:
				for k: int in 2:
					InkArt.box(ink, Rect2(at.x - 40 + k * 42, at.y - 46 - k * 12, 26, 50 + k * 12), wall.darkened(0.22), 4.0)
					InkArt.box(ink, Rect2(at.x - 44 + k * 42, at.y - 54 - k * 12, 34, 11), wall.lightened(0.06), 3.5)
				life.append(["smoke", at + Vector2(15, -70), 0.7])
			4:
				dish(ink, at)
				WallMarks.vent(ink, Rect2(at.x + 34, at.y - 40, 62, 44), Color(0.5, 0.52, 0.56))
			5:
				_aerial(ink, at)


static func water_tank(ink: InkBatch, at: Vector2, scale: float) -> void:
	ink.draw_set_transform_matrix(Transform2D(0.0, Vector2(scale, scale), 0.0, at))
	for leg: float in [-46.0, -14.0, 14.0, 46.0]:
		ink.draw_line(Vector2(leg, 4), Vector2(leg * 0.86, -66), InkArt.INK, 9.0)
	ink.draw_line(Vector2(-46, 0), Vector2(40, -60), InkArt.INK, 5.0)
	ink.draw_line(Vector2(46, 0), Vector2(-40, -60), InkArt.INK, 5.0)
	InkArt.box(ink, Rect2(-58, -176, 116, 112), Color(0.47, 0.31, 0.23), 5.0)
	ink.draw_rect(Rect2(-55, -173, 26, 106), Color(0.3, 0.19, 0.19))
	for i: int in 6:
		ink.draw_line(Vector2(-38 + i * 17, -174), Vector2(-38 + i * 17, -66), Color(InkArt.INK, 0.3), 2.5)
	for y: float in [-150.0, -92.0]:
		ink.draw_line(Vector2(-58, y), Vector2(58, y), InkArt.INK, 5.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(-70, -172), Vector2(0, -230), Vector2(70, -172)]), Color(0.38, 0.27, 0.25), 5.0)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _aerial(ink: InkBatch, at: Vector2) -> void:
	ink.draw_line(at, at + Vector2(0, -122), InkArt.INK, 5.0)
	for i: int in 4:
		ink.draw_line(at + Vector2(-32 + i * 4, -112 + i * 15), at + Vector2(32 - i * 4, -112 + i * 15), InkArt.INK, 3.5)
	ink.draw_line(at + Vector2(0, -70), at + Vector2(-34, 0), InkArt.INK, 2.5)
	ink.draw_line(at + Vector2(0, -70), at + Vector2(34, 0), InkArt.INK, 2.5)


static func dish(ink: InkBatch, at: Vector2) -> void:
	ink.draw_line(at, at + Vector2(0, -34), InkArt.INK, 7.0)
	ink.draw_set_transform_matrix(Transform2D(-0.6, at + Vector2(0, -44)))
	InkArt.shape(ink, FigureArt._oval(Vector2.ZERO, Vector2(16, 33)), Color(0.68, 0.7, 0.74), 4.0)
	ink.draw_line(Vector2.ZERO, Vector2(28, 0), InkArt.INK, 4.0)
	ink.draw_circle(Vector2(29, 0), 4.5, Color(0.8, 0.3, 0.25))
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


## Everything people have fixed to the wall since it was built. Two or three of them for each house.
static func _additions(ink: InkBatch, rng: RandomNumberGenerator, style: SceneryStyle, life: Array, x: float, size: float, kind: String, top: float, wall: Color) -> void:
	WallMarks.drainpipe(ink, x + (13.0 if rng.randf() < 0.5 else size - 13.0), top + 8, BASE - 22.0, wall.darkened(0.25).lerp(METAL, 0.5))
	var room: float = SHOP_TOP - top
	if room > 250.0 and kind != "office":
		match rng.randi() % 4:
			0:
				fire_escape(ink, x + size * 0.5, top + 150, int((room - 150.0) / 126.0) + 1)
			1:
				_balcony(ink, rng, x + size * 0.32, top + 168, 118)
				_balcony(ink, rng, x + size * 0.7, top + 168, 118)
			2:
				_blade_sign(ink, rng, style, life, Vector2(x + size - 44, top + 70), kind)
			3:
				# An advertisement painted long ago.
				var words: String = ["DRINK COLA NOCHE", "MERIDIAN SOAP", "FINE HATS", "KING FLOUR", "SMOKED FISH", "OTTO PIANOS", "COAL & ICE", "BELL SHOES", "MOTHER TEA", "CITY GAS"][absi(int(x) * 3 + int(top)) % 10]
				InkArt.text(ink, Vector2(x + size * 0.5, top + 160), words, int(clampf(size / words.length() * 1.5, 24, 54)), Color(wall.lightened(0.45), 0.34), 0, size)
	elif kind == "office" and room > 200.0:
		_blade_sign(ink, rng, style, life, Vector2(x + size - 44, top + 50), kind)
	if rng.randf() < style.decay + 0.12:
		WallMarks.crack(ink, rng, Vector2(x + rng.randf_range(0.2, 0.75) * size, top + 24), 120.0)
	if rng.randf() < style.decay:
		WallMarks.hole(ink, rng, Vector2(x + rng.randf_range(0.15, 0.85) * size, rng.randf_range(maxf(top + 70, 60), 350)), 34.0)


## The lower landing has a ladder that hangs down.
static func fire_escape(ink: InkBatch, x: float, y: float, floors: int) -> void:
	for level: int in floors:
		var floor_y: float = y + level * 126.0
		InkArt.box(ink, Rect2(x - 92, floor_y, 184, 9), Color(0.32, 0.25, 0.27), 3.0)
		ink.draw_line(Vector2(x - 92, floor_y - 38), Vector2(x + 92, floor_y - 38), InkArt.INK, 6.0)
		ink.draw_line(Vector2(x - 92, floor_y - 38), Vector2(x + 92, floor_y - 38), Color(0.45, 0.32, 0.32), 2.5)
		for i: int in 10:
			ink.draw_line(Vector2(x - 90 + i * 20, floor_y - 38), Vector2(x - 90 + i * 20, floor_y), InkArt.INK, 3.0)
		for side: float in [-86.0, 86.0]:
			ink.draw_line(Vector2(x + side, floor_y + 8), Vector2(x + side * 0.72, floor_y + 32), InkArt.INK, 5.0)
		if level > 0:
			var lean: float = 1.0 if level % 2 == 0 else -1.0
			for shift: float in [0.0, 22.0]:
				ink.draw_line(Vector2(x - 66 * lean + shift, floor_y), Vector2(x + 34 * lean + shift, floor_y - 124), InkArt.INK, 4.5)
			for i: int in 8:
				var step: Vector2 = Vector2(x - 66 * lean, floor_y).lerp(Vector2(x + 34 * lean, floor_y - 124), (i + 0.5) / 8.0)
				ink.draw_line(step, step + Vector2(22, 0), InkArt.INK, 3.0)
	var foot: float = y + (floors - 1) * 126.0
	for shift: float in [0.0, 24.0]:
		ink.draw_line(Vector2(x + 50 + shift, foot), Vector2(x + 50 + shift, foot + 72), InkArt.INK, 4.0)
	for i: int in 4:
		ink.draw_line(Vector2(x + 50, foot + 14 + i * 17), Vector2(x + 74, foot + 14 + i * 17), InkArt.INK, 3.0)


static func _balcony(ink: InkBatch, rng: RandomNumberGenerator, x: float, y: float, size: float) -> void:
	# Somebody's washing.
	if rng.randf() < 0.6:
		ink.draw_line(Vector2(x - size * 0.5, y - 74), Vector2(x + size * 0.5, y - 74), InkArt.INK, 2.5)
		for i: int in 3:
			var cloth: Color = [Color(0.82, 0.8, 0.74), Color(0.42, 0.52, 0.7), Color(0.78, 0.5, 0.36), Color(0.5, 0.62, 0.5)][rng.randi() % 4].darkened(0.2)
			var from: float = x - size * 0.42 + i * size * 0.3
			InkArt.shape(ink, PackedVector2Array([Vector2(from, y - 74), Vector2(from + 26, y - 74), Vector2(from + 24, y - 40), Vector2(from + 2, y - 36)]), cloth, 2.5)
	InkArt.box(ink, Rect2(x - size * 0.5 - 6, y, size + 12, 14), Color(0.44, 0.4, 0.44), 4.0)
	ink.draw_line(Vector2(x - size * 0.5, y - 44), Vector2(x + size * 0.5, y - 44), InkArt.INK, 6.0)
	for i: int in 9:
		var at: float = x - size * 0.5 + i * size / 8.0
		ink.draw_line(Vector2(at, y - 44), Vector2(at, y), InkArt.INK, 3.5)
	for side: float in [-0.4, 0.4]:
		ink.draw_line(Vector2(x + size * side, y + 14), Vector2(x + size * side * 0.7, y + 34), InkArt.INK, 6.0)


## A tall sign on brackets with one letter above the other.
static func _blade_sign(ink: InkBatch, rng: RandomNumberGenerator, style: SceneryStyle, life: Array, at: Vector2, kind: String) -> void:
	var words: String = "HOTEL" if kind == "hotel" else ["BAR", "ROOMS", "GYM", "CLUB", "TAXI", "24H"][rng.randi() % 6]
	var neon: Color = style.neons[rng.randi() % style.neons.size()]
	var tall: float = words.length() * 40.0 + 24.0
	for y: float in [18.0, tall - 18.0]:
		ink.draw_line(at + Vector2(24, y), at + Vector2(50, y), InkArt.INK, 7.0)
	InkArt.box(ink, Rect2(at.x - 26, at.y, 52, tall), Color(0.1, 0.08, 0.15), 5.0)
	life.append(["neon", Rect2(at.x - 20, at.y + 6, 40, tall - 12), neon, rng.randf() < 0.25 + style.decay * 0.4])
	for i: int in words.length():
		InkArt.text(ink, at + Vector2(0, 44 + i * 40), words[i], 34, neon.lightened(0.3), 0, 60.0)

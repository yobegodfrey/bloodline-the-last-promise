class_name StreetArt
extends SceneryBlock
## One stretch of street: houses, shops, alleys, empty lots, pavement and road. What kind of street it is comes from the
## level's SceneryStyle, and no two houses in a row are alike.

@export_enum("street", "market", "yard") var theme: String = "street"

## Where furniture may stand, as shares of the width.
const SPOTS: Array[float] = [0.06, 0.17, 0.29, 0.4, 0.52, 0.63, 0.74, 0.86, 0.95]
const FURNITURE: Dictionary = {
	"street": ["bin", "hydrant", "newspaper", "mailbox", "bags", "bench", "road_sign", "phone_booth", "bicycle", "boxes", "bollard", "planter", "vending"],
	"market": ["stall", "crates", "boxes", "stall", "cart", "clothes_rack", "table_set", "bags", "bin", "bicycle"],
	"yard": ["pallets", "tyres", "crates", "cable_reel", "generator", "drum_fire", "bags", "cone", "barrier"],
}

var _last_kind: String = ""
var _last_shop: String = ""


func _paint() -> void:
	var lamps: Array[float] = [width * 0.28, width * 0.78]
	var x: float = 0.0
	var lot: int = 0
	while x < width:
		var size: float = minf(_rng.randf_range(300.0, 520.0), width - x)
		if width - x - size < 260.0:
			size = width - x
		if theme == "yard":
			_yard(x, size, lot)
		else:
			_lot(x, size, lot)
		x += size
		lot += 1
	_veil()
	ink.flush()
	_ground()
	for lamp: float in lamps:
		_taken.append(Vector2(lamp - 40, lamp + 40))


## Most lots hold a house. Now and then the row opens to an alley or an empty plot, where the city behind shows.
func _lot(x: float, size: float, index: int) -> void:
	var roll: int = (variant * 5 + index * 3) % 11
	if roll == 4 and size < 420.0:
		_alley(x, size)
		return
	if roll == 9:
		_empty_plot(x, size)
		return
	var kinds: PackedStringArray = style.buildings
	var kind: String = kinds[_rng.randi() % kinds.size()]
	if kind == _last_kind:
		kind = kinds[(kinds.find(kind) + 1) % kinds.size()]
	_last_kind = kind
	# Heights go up and down along the street.
	var top: float = [-150.0, 130.0, -60.0, 210.0, 40.0, -120.0, 170.0][(index * 2 + variant) % 7] + _rng.randf_range(-26, 26)
	FacadeArt.building(ink, _rng, style, life, x, size, kind, top)
	var wall: Color = style.walls[_rng.randi() % style.walls.size()]
	match _rng.randi() % 7:
		0:
			ShopArt.entrance(ink, _rng, style, life, x, size, wall)
		1:
			ShopArt.garage(ink, _rng, style, x, size, wall)
		_:
			var words: String = style.signs[_rng.randi() % style.signs.size()]
			if words == _last_shop:
				words = style.signs[(style.signs.find(words) + 1) % style.signs.size()]
			_last_shop = words
			ShopArt.front(ink, _rng, style, life, x + 16, size - 32, wall, words)


## A dark gap with a fence, washing on a line and a bin at the end.
func _alley(x: float, size: float) -> void:
	_last_kind = ""
	ink.draw_rect(Rect2(x, 240, size, BACK_EDGE - 240), Color(0.05, 0.05, 0.1, 0.55))
	for side: float in [x, x + size - 54.0]:
		var wall: Color = style.walls[_rng.randi() % style.walls.size()].darkened(0.3)
		InkArt.box(ink, Rect2(side, -60, 54, BACK_EDGE + 60), wall, 5.0)
	WallMarks.cable(ink, Vector2(x + 50, 150), Vector2(x + size - 50, 170), 26.0)
	life.append(["sheet", Vector2(x + size * 0.32, 178), Vector2(70, 74), Color(0.7, 0.68, 0.62)])
	life.append(["sheet", Vector2(x + size * 0.58, 180), Vector2(52, 58), Color(0.4, 0.5, 0.62)])
	StreetKit.paint(ink, Vector2(x + size * 0.5, BACK_EDGE), "fence", variant, style, {"width": size - 100.0, "height": 190.0})
	StreetKit.paint(ink, Vector2(x + size * 0.5, BACK_EDGE - 2), "dumpster", variant + 3, style, {"scale": 0.86}, life)
	life.append(["steam", Vector2(x + size * 0.3, BACK_EDGE), 0.9])


## Something stood here once.
func _empty_plot(x: float, size: float) -> void:
	_last_kind = ""
	ink.draw_rect(Rect2(x, 540, size, BACK_EDGE - 540), Color(0.17, 0.15, 0.2))
	for i: int in 16:
		var at: Vector2 = Vector2(x + _rng.randf() * (size - 40), 552 + _rng.randf_range(0, 40))
		InkArt.shape(ink, PackedVector2Array([at, at + Vector2(16, -18), at + Vector2(40, -10), at + Vector2(46, 8), at + Vector2(6, 12)]), style.walls[i % style.walls.size()].darkened(_rng.randf() * 0.3), 3.0)
	# One wall is left, with the wallpaper of three floors still on it.
	var paper: Array[Color] = [Color(0.5, 0.42, 0.36), Color(0.34, 0.42, 0.42), Color(0.5, 0.34, 0.34)]
	for i: int in 3:
		InkArt.box(ink, Rect2(x, 220 + i * 118, 92 - i * 12, 118), paper[i].darkened(0.25), 4.0)
		ink.draw_rect(Rect2(x + 22, 250 + i * 118, 30, 44), paper[i].darkened(0.45))
	StreetKit.paint(ink, Vector2(x + size * 0.58, BACK_EDGE), "billboard", variant, style, {
		"width": minf(size * 0.72, 380.0), "height": 170.0, "legs": 150.0, "words": style.billboards[(variant + int(x)) % style.billboards.size()], "torn": style.decay > 0.4,
	}, life)
	StreetKit.paint(ink, Vector2(x + size * 0.5, BACK_EDGE), "fence", variant + 1, style, {"width": size, "height": 104.0})


## Sheds, wire and stacked goods instead of houses.
func _yard(x: float, size: float, index: int) -> void:
	var wall: Color = style.walls[_rng.randi() % style.walls.size()]
	match (variant + index) % 4:
		0:
			ink.draw_rect(Rect2(x, 430, size, BACK_EDGE - 430), Color(0.08, 0.08, 0.14, 0.75))
			for i: int in 3:
				var tone: Color = [Color(0.5, 0.26, 0.2), Color(0.2, 0.36, 0.42), Color(0.5, 0.42, 0.2)][(i + variant) % 3]
				_container(Rect2(x + 10 + i * size / 3.0, 496 - (i % 2) * 118, size / 3.0 - 8, 118), tone.darkened(0.2))
				if i % 2 == 1:
					_container(Rect2(x + 10 + i * size / 3.0, 496, size / 3.0 - 8, 118), tone.lightened(0.04))
			StreetKit.paint(ink, Vector2(x + size * 0.5, BACK_EDGE), "fence", variant, style, {"width": size, "height": 206.0})
		_:
			var top: float = [170.0, 96.0, 230.0, 60.0][(variant + index) % 4]
			InkArt.box(ink, Rect2(x, top, size, BACK_EDGE - top), wall, 6.0)
			for i: int in int(size / 30.0):
				ink.draw_line(Vector2(x + 8 + i * 30.0, top + 6), Vector2(x + 8 + i * 30.0, 610), Color(InkArt.INK, 0.26), 4.5)
			InkArt.shape(ink, PackedVector2Array([Vector2(x - 6, top + 4), Vector2(x + size * 0.5, top - 60), Vector2(x + size + 6, top + 4)]), wall.darkened(0.18), 5.5)
			life.append(["big_fan", Vector2(x + size * 0.5, top - 20), 21.0])
			WallMarks.streaks(ink, _rng, Vector2(x + 8, top + 8), size - 30, 7, Color(0.46, 0.27, 0.16, 0.34))
			var gate: Rect2 = Rect2(x + size * 0.16, 392, size * 0.68, BACK_EDGE - 392)
			InkArt.box(ink, gate.grow_individual(9, 9, 9, 0), wall.lightened(0.18), 4.5)
			ShopArt.shutter(ink, _rng, style, gate, Color(0.86, 0.82, 0.74))
			InkArt.text(ink, Vector2(x + size * 0.5, 356), "DEPOT %d" % (3 + (variant + index) % 7), 50, Color(0.92, 0.77, 0.42, 0.85), 0, size)
			for i: int in 3:
				var pane: Rect2 = Rect2(x + size * (0.2 + i * 0.24), top + 34, 62, 44)
				if pane.end.y > 312.0:
					break
				InkArt.box(ink, pane, style.lights[0] if _rng.randf() < style.lit else Color(0.1, 0.11, 0.17), 4.0)
				ink.draw_line(Vector2(pane.get_center().x, pane.position.y), Vector2(pane.get_center().x, pane.end.y), InkArt.INK, 3.0)
			life.append(["lamp", Vector2(x + size * 0.5, 376), Color(1.0, 0.8, 0.46), _rng.randf() < 0.4])


func _container(rect: Rect2, color: Color) -> void:
	InkArt.box(ink, rect, color, 5.0)
	for i: int in int(rect.size.x / 20.0):
		ink.draw_line(rect.position + Vector2(12 + i * 20, 8), rect.position + Vector2(12 + i * 20, rect.size.y - 8), Color(InkArt.INK, 0.28), 4.0)


func _ground() -> void:
	var is_yard: bool = theme == "yard"
	var pavement: Color = Color(0.36, 0.35, 0.43) if not is_yard else Color(0.32, 0.31, 0.35)
	pavement = pavement.lerp(style.haze, 0.22)
	pavement.a = 1.0
	var road: Color = pavement.darkened(0.42)
	ink.draw_rect(Rect2(0, BACK_EDGE, width, 104), pavement)
	ink.draw_line(Vector2(0, BACK_EDGE), Vector2(width, BACK_EDGE), InkArt.INK, 6.0)
	# Slabs, some replaced and some broken.
	for i: int in int(width / 98.0) + 1:
		var left: float = i * 98.0
		if _rng.randf() < 0.24:
			ink.draw_colored_polygon(PackedVector2Array([Vector2(left, BACK_EDGE + 3), Vector2(left + 98, BACK_EDGE + 3), Vector2(left + 80, 666), Vector2(left - 18, 666)]), pavement.lightened(0.07) if _rng.randf() < 0.5 else pavement.darkened(0.12))
		ink.draw_line(Vector2(left, BACK_EDGE), Vector2(left - 38, 720), Color(InkArt.INK, 0.34), 3.0)
	ink.draw_line(Vector2(0, 666), Vector2(width, 666), Color(InkArt.INK, 0.3), 3.0)
	InkArt.box(ink, Rect2(-4, 720, width + 8, 17), pavement.lightened(0.2), 4.0)
	for i: int in int(width / 150.0) + 1:
		ink.draw_line(Vector2(i * 150.0, 722), Vector2(i * 150.0, 736), Color(InkArt.INK, 0.5), 3.0)
	ink.draw_rect(Rect2(0, 737, width, BOTTOM - 737 + 400), road)
	ink.draw_rect(Rect2(0, 737, width, 20), road.darkened(0.3))
	ink.draw_line(Vector2(0, 737), Vector2(width, 737), InkArt.INK, 5.0)
	_road_marks(road)
	_wear(8 + int(style.decay * 14.0), Color(road.darkened(0.45), 0.5), 770.0)
	if style.is_wet:
		_reflections()
	var drain: float = width * _rng.randf_range(0.4, 0.6)
	InkArt.box(ink, Rect2(drain - 46, 741, 92, 17), Color(0.1, 0.1, 0.14), 3.5)
	for i: int in 8:
		ink.draw_line(Vector2(drain - 36 + i * 10, 743), Vector2(drain - 36 + i * 10, 756), Color(0.42, 0.42, 0.48), 3.0)
	if not is_yard and variant % 2 == 0:
		life.append(["steam", Vector2(drain, 748), 1.1])
	var lid: Vector2 = Vector2(width * _rng.randf_range(0.15, 0.85), 926)
	ink.draw_colored_polygon(FigureArt._oval(lid, Vector2(58, 17)), InkArt.INK)
	ink.draw_colored_polygon(FigureArt._oval(lid, Vector2(51, 13)), road.lightened(0.16))
	for i: int in 5:
		ink.draw_line(lid + Vector2(-32 + i * 16, -7), lid + Vector2(-34 + i * 16, 7), Color(InkArt.INK, 0.6), 3.0)
	_near_shade()


func _road_marks(road: Color) -> void:
	# A patch where the road was opened and closed again.
	var patch: float = _rng.randf_range(0.1, 0.75) * width
	ink.draw_colored_polygon(PackedVector2Array([Vector2(patch, 790), Vector2(patch + 250, 790), Vector2(patch + 210, 884), Vector2(patch - 40, 884)]), road.lightened(0.05))
	ink.draw_polyline(PackedVector2Array([Vector2(patch, 790), Vector2(patch + 250, 790), Vector2(patch + 210, 884), Vector2(patch - 40, 884), Vector2(patch, 790)]), Color(InkArt.INK, 0.4), 4.0)
	if theme == "yard":
		for i: int in int(width / 90.0):
			ink.draw_colored_polygon(PackedVector2Array([Vector2(i * 90, 1034), Vector2(i * 90 + 45, 1034), Vector2(i * 90 + 25, 1056), Vector2(i * 90 - 20, 1056)]), Color(0.85, 0.68, 0.24, 0.5))
		return
	if variant % 3 == 1:
		# A crossing.
		for i: int in 5:
			var left: float = width * 0.5 - 200 + i * 86.0
			ink.draw_colored_polygon(PackedVector2Array([Vector2(left, 762), Vector2(left + 46, 762), Vector2(left - 52, 1080), Vector2(left - 122, 1080)]), Color(0.86, 0.85, 0.8, 0.34))
	for i: int in int(width / 320.0):
		if variant % 3 == 1 and absf(i * 320.0 + 145.0 - width * 0.5) < 380.0:
			continue
		ink.draw_colored_polygon(PackedVector2Array([
			Vector2(i * 320 + 60, 1010), Vector2(i * 320 + 230, 1010), Vector2(i * 320 + 214, 1027), Vector2(i * 320 + 44, 1027),
		]), Color(0.86, 0.76, 0.46, 0.55))


## Wet asphalt mirrors every sign and lamp as a broken streak.
func _reflections() -> void:
	for entry: Array in life.duplicate():
		var x: float = 0.0
		var tint: Color = Color.WHITE
		match entry[0]:
			"neon":
				x = entry[1].get_center().x
				tint = entry[2]
			"lamp", "spill":
				x = entry[1].x
				tint = entry[-1] if entry[0] == "spill" else entry[2]
			_:
				continue
		for i: int in 6:
			var y: float = 776.0 + i * 34.0
			var wide: float = (70.0 - i * 7.0) * _rng.randf_range(0.6, 1.2)
			var shift: float = _rng.randf_range(-12, 12)
			ink.draw_line(Vector2(x - wide + shift, y), Vector2(x + wide + shift, y), Color(tint, 0.17 - i * 0.02), 7.0)
	_puddles(6, Color(0.6, 0.68, 0.95))


func paint_front(front: InkBatch) -> void:
	super(front)
	for i: int in 2:
		var x: float = width * (0.28 if i == 0 else 0.78)
		StreetKit.paint(front, Vector2(x, 640), "lamp" if theme != "market" else "old_lamp", variant + i, style, {"broken": _rng.randf() < 0.15 + style.decay * 0.4}, life)
	if theme != "yard" and variant % 3 == 1:
		StreetKit.paint(front, Vector2(width * 0.5 + 250, 716), "signal", variant, style, {}, life)
		_taken.append(Vector2(width * 0.5 + 200, width * 0.5 + 300))
	if variant % 2 == 0 and theme != "market":
		StreetKit.paint(front, Vector2(width * 0.53, 636), "pole", variant, style, {"sparks": style.decay > 0.45}, life)
		_taken.append(Vector2(width * 0.53 - 40, width * 0.53 + 40))
	# Cars at the kerb first, then smaller things wherever there is room.
	var cars: PackedStringArray = style.vehicles
	for share: float in [0.14, 0.44, 0.66, 0.9]:
		if cars.is_empty() or _rng.randf() > style.traffic:
			continue
		var kind: String = cars[_rng.randi() % cars.size()]
		var half: float = VehicleArt.get_size(kind).x
		if is_free(width * share, half + 30.0):
			set_piece(front, kind, width * share, {"flip": _rng.randf() < 0.5, "dirt": 0.3 + style.decay, "flat": _rng.randf() < style.decay * 0.6})
	var choice: Array = FURNITURE[theme]
	var from: int = _rng.randi() % choice.size()
	for i: int in SPOTS.size():
		var x: float = SPOTS[i] * width + _rng.randf_range(-20, 20)
		if is_free(x, 60.0) and _rng.randf() < 0.8:
			set_piece(front, choice[(from + i) % choice.size()], x, {"y": _rng.randf_range(664, 700), "fallen": _rng.randf() < style.decay * 0.7})
	for i: int in style.crowd:
		var skin: Color = [Color(0.36, 0.25, 0.19), Color(0.62, 0.46, 0.36), Color(0.5, 0.35, 0.26)][_rng.randi() % 3]
		life.append(["walker", Vector2(_rng.randf() * width, _rng.randf_range(652, 676)), _rng.randf_range(26, 48) * (1.0 if i % 2 == 0 else -1.0), Color.from_hsv(_rng.randf(), 0.24, _rng.randf_range(0.26, 0.42)), style.is_wet and _rng.randf() < 0.6, 0.78, skin.darkened(0.2)])
	if style.crowd == 0 or theme == "yard":
		for i: int in 3:
			life.append(["bird", Vector2(width * 0.62 + i * 34, 690 + (i % 2) * 8)])

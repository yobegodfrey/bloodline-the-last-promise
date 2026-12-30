class_name VehicleArt
extends RefCounted
## Cars, vans, lorries, a bus, motorcycles and what is left of some of them. The origin is on the ground between the wheels,
## and the front points to the right.

const PAINTS: Array[Color] = [
	Color(0.22, 0.38, 0.5), Color(0.5, 0.18, 0.17), Color(0.32, 0.36, 0.3), Color(0.55, 0.5, 0.42), Color(0.2, 0.21, 0.28), Color(0.52, 0.38, 0.18), Color(0.4, 0.42, 0.48),
]
const GLASS: Color = Color(0.2, 0.28, 0.4)
const CHROME: Color = Color(0.68, 0.7, 0.76)
const PLATES: PackedStringArray = ["RVR 114", "KNG 208", "MRD 771", "OLD 5T0", "B1T 330", "HSB 942", "NTE 066", "LCK 013"]
const KINDS: PackedStringArray = ["car", "hatch", "taxi", "police", "van", "covenant_van", "delivery", "truck", "bus", "bike", "wreck", "pickup", "forklift", "ambulance"]


## `options`: color, flip, hazard, lights, open, dirt, crashed. Returns nothing; moving lights go into `life`.
static func paint(ink: InkBatch, place: Transform2D, kind: String, seed_: int = 1, options: Dictionary = {}, life: Array = []) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_ * 131 + kind.length()
	if options.get("flip", false):
		place = place * Transform2D(0.0, Vector2(-1, 1), 0.0, Vector2.ZERO)
	var color: Color = Color(options.color) if options.has("color") else PAINTS[rng.randi() % PAINTS.size()]
	ink.draw_set_transform_matrix(place)
	match kind:
		"car", "taxi", "police":
			_car(ink, rng, color, kind, options)
		"hatch":
			_hatch(ink, rng, color, options)
		"van", "covenant_van", "delivery", "ambulance":
			_van(ink, rng, color, kind, options)
		"pickup":
			_pickup(ink, rng, color)
		"truck":
			_truck(ink, rng, color, options)
		"bus":
			_bus(ink, rng, color, options)
		"bike":
			_bike(ink, color)
		"wreck":
			_wreck(ink, rng)
		"forklift":
			_forklift(ink)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)
	_add_life(kind, place, options, life)


## Half the length and the height of each kind, for placing and for anything that wants to stand on it.
static func get_size(kind: String) -> Vector2:
	return {"hatch": Vector2(178, 152), "van": Vector2(236, 232), "covenant_van": Vector2(236, 232), "delivery": Vector2(236, 232), "ambulance": Vector2(236, 232), "truck": Vector2(420, 290), "bus": Vector2(470, 280), "bike": Vector2(98, 104), "forklift": Vector2(120, 210)}.get(kind, Vector2(222, 158))


static func _add_life(kind: String, place: Transform2D, options: Dictionary, life: Array) -> void:
	var size: Vector2 = get_size(kind)
	if options.get("hazard", false):
		for x: float in [-size.x + 8.0, size.x - 8.0]:
			life.append(["hazard", place * Vector2(x, -74), Color(1.0, 0.62, 0.15)])
	if options.get("lights", false):
		life.append(["beam", place * Vector2(size.x - 4, -76), signf(place.x.x)])
	if kind == "police" and not options.get("dead", false):
		life.append(["police", place * Vector2(-6, -168)])
	if kind == "wreck" or options.get("crashed", false):
		life.append(["smoke", place * Vector2(size.x * 0.6, -110), 1.3])
	if options.get("exhaust", false):
		life.append(["smoke", place * Vector2(-size.x - 6, -24), 0.45])


static func _shadow(ink: InkBatch, half: float) -> void:
	ink.draw_colored_polygon(FigureArt._oval(Vector2(0, 2), Vector2(half, 19)), Color(0, 0, 0, 0.45))


static func _wheel(ink: InkBatch, at: Vector2, radius: float, is_flat: bool = false) -> void:
	if is_flat:
		ink.draw_colored_polygon(FigureArt._oval(at + Vector2(0, radius * 0.75), Vector2(radius * 1.15, radius * 0.32)), InkArt.INK)
	ink.draw_circle(at, radius + 7.0, Color(0.03, 0.03, 0.06))
	ink.draw_circle(at, radius, Color(0.13, 0.13, 0.17))
	ink.draw_circle(at, radius * 0.64, InkArt.INK)
	ink.draw_circle(at, radius * 0.55, CHROME.darkened(0.15))
	for i: int in 5:
		ink.draw_line(at, at + Vector2.from_angle(TAU * i / 5.0 - PI * 0.5) * radius * 0.52, Color(0.3, 0.31, 0.38), radius * 0.15)
	ink.draw_circle(at, radius * 0.15, InkArt.INK)
	ink.draw_arc(at, radius * 0.85, -2.6, -1.0, 8, Color(1, 1, 1, 0.14), 3.0)


## Body, shaded underside and the bright line along the shoulder.
static func _body(ink: InkBatch, shape: PackedVector2Array, color: Color, half: float, shoulder: float, sill: float) -> void:
	InkArt.shape(ink, shape, color, 6.5)
	ink.draw_rect(Rect2(-half + 9, sill - 19, half * 2.0 - 18, 16), InkArt.shade(color).darkened(0.15))
	ink.draw_line(Vector2(-half + 14, shoulder), Vector2(half - 18, shoulder + 2), color.lightened(0.35), 4.0)
	ink.draw_line(Vector2(-half + 14, shoulder + 27), Vector2(half - 14, shoulder + 27), Color(InkArt.INK, 0.42), 3.0)


static func _glass(ink: InkBatch, shape: PackedVector2Array, tint: Color = GLASS) -> void:
	InkArt.shape(ink, shape, tint, 4.5)
	# Two stripes of street light.
	var from: Vector2 = shape[0]
	var to: Vector2 = shape[1]
	var way: Vector2 = shape[2] - shape[1]
	for i: int in 2:
		var shift: Vector2 = way * (0.22 + i * 0.2)
		ink.draw_line(from.lerp(to, 0.12) + shift, from.lerp(to, 0.88) + shift, Color(0.75, 0.85, 1.0, 0.3), 9.0 - i * 5.0)


static func _lamps(ink: InkBatch, half: float, y: float, is_lit: bool) -> void:
	InkArt.box(ink, Rect2(half - 25, y - 9, 23, 19), Color(1.0, 0.95, 0.72) if is_lit else Color(0.76, 0.78, 0.8), 3.5)
	InkArt.box(ink, Rect2(half - 32, y - 7, 7, 15), Color(0.95, 0.55, 0.15), 2.5)
	InkArt.box(ink, Rect2(-half + 2, y - 11, 14, 23), Color(1.0, 0.24, 0.18) if is_lit else Color(0.55, 0.12, 0.13), 3.5)


static func _bumpers(ink: InkBatch, rng: RandomNumberGenerator, half: float, y: float) -> void:
	InkArt.box(ink, Rect2(half - 44, y, 53, 14), CHROME.darkened(0.25), 3.5)
	InkArt.box(ink, Rect2(-half - 9, y, 53, 14), CHROME.darkened(0.35), 3.5)
	InkArt.box(ink, Rect2(-half + 48, y - 2, 56, 17), Color(0.92, 0.9, 0.8), 2.5)
	InkArt.text(ink, Vector2(-half + 76, y + 11), PLATES[rng.randi() % PLATES.size()], 12, InkArt.INK, 0, 60.0)


static func _dirt(ink: InkBatch, rng: RandomNumberGenerator, half: float, y: float, amount: float) -> void:
	for i: int in int(amount * 14.0):
		var at: Vector2 = Vector2(rng.randf_range(-half + 20, half - 20), y - rng.randf_range(0, 34))
		ink.draw_colored_polygon(FigureArt._oval(at, Vector2(rng.randf_range(8, 30), rng.randf_range(4, 9))), Color(0.32, 0.25, 0.19, 0.32))


static func _car(ink: InkBatch, rng: RandomNumberGenerator, color: Color, kind: String, options: Dictionary) -> void:
	var crashed: bool = options.get("crashed", false)
	if kind == "taxi":
		color = Color(0.88, 0.66, 0.16)
	elif kind == "police":
		color = Color(0.16, 0.2, 0.32)
	_shadow(ink, 246)
	var nose: float = -86.0 if not crashed else -72.0
	_body(ink, PackedVector2Array([
		Vector2(-222, -34), Vector2(-226, -86), Vector2(-208, -104), Vector2(-138, -110), Vector2(-92, -156), Vector2(-60, -163), Vector2(38, -163), Vector2(64, -156), Vector2(116, -108),
		Vector2(196, -98 if not crashed else -114), Vector2(222 if not crashed else 196, nose), Vector2(226 if not crashed else 200, -34),
	]), color, 222.0, -99.0, -32.0)
	if kind == "police":
		InkArt.shape(ink, PackedVector2Array([Vector2(-84, -104), Vector2(100, -104), Vector2(104, -38), Vector2(-84, -38)]), Color(0.88, 0.88, 0.9), 3.5)
		InkArt.text(ink, Vector2(10, -62), "POLICE", 26, Color(0.16, 0.2, 0.32), 0, 160.0)
		InkArt.box(ink, Rect2(-42, -176, 72, 14), Color(0.3, 0.32, 0.4), 3.5)
		ink.draw_rect(Rect2(-39, -174, 32, 9), Color(0.9, 0.2, 0.2))
		ink.draw_rect(Rect2(-5, -174, 32, 9), Color(0.25, 0.45, 1.0))
	_glass(ink, PackedVector2Array([Vector2(-116, -110), Vector2(-82, -148), Vector2(-20, -152), Vector2(-20, -110)]))
	_glass(ink, PackedVector2Array([Vector2(-6, -110), Vector2(-6, -152), Vector2(40, -152), Vector2(56, -147), Vector2(94, -110)]))
	if rng.randf() < 0.5 and kind == "car":
		# The seats, and something left on the shelf behind them.
		for x: float in [-58.0, 24.0]:
			InkArt.shape(ink, PackedVector2Array([Vector2(x, -110), Vector2(x - 5, -138), Vector2(x + 12, -138), Vector2(x + 17, -110)]), Color(0.1, 0.1, 0.15), 0.0)
	for x: float in [-13.0, 97.0, -112.0]:
		ink.draw_line(Vector2(x, -108), Vector2(x - (0.0 if x != 97.0 else 3.0), -42), Color(InkArt.INK, 0.65), 3.5)
	for x: float in [-44.0, 62.0]:
		InkArt.box(ink, Rect2(x, -91, 24, 7), CHROME, 2.5)
	InkArt.shape(ink, PackedVector2Array([Vector2(74, -110), Vector2(78, -126), Vector2(100, -124), Vector2(98, -110)]), color.darkened(0.15), 3.5)
	if kind == "taxi":
		for i: int in 17:
			ink.draw_rect(Rect2(-118 + i * 14, -74 + (i % 2) * 7, 14, 7), InkArt.INK)
		InkArt.box(ink, Rect2(-38, -181, 62, 19), Color(1.0, 0.92, 0.6), 3.5)
		InkArt.text(ink, Vector2(-7, -166), "TAXI", 15, InkArt.INK, 0, 60.0)
	if crashed:
		InkArt.shape(ink, PackedVector2Array([Vector2(112, -106), Vector2(150, -146), Vector2(186, -138), Vector2(172, -112)]), color.darkened(0.25), 5.0)
		ink.draw_polyline(PackedVector2Array([Vector2(48, -146), Vector2(62, -128), Vector2(52, -120), Vector2(76, -112)]), Color(0.9, 0.95, 1.0, 0.8), 3.0)
	_bumpers(ink, rng, 214, -46)
	_lamps(ink, 222.0 if not crashed else 198.0, -74, options.get("lights", false))
	_dirt(ink, rng, 214, -36, options.get("dirt", 0.4))
	for x: float in [-140.0, 142.0]:
		_wheel(ink, Vector2(x, -29), 34.0, options.get("flat", false) and x < 0.0)


static func _hatch(ink: InkBatch, rng: RandomNumberGenerator, color: Color, options: Dictionary) -> void:
	_shadow(ink, 200)
	_body(ink, PackedVector2Array([
		Vector2(-174, -32), Vector2(-178, -92), Vector2(-160, -142), Vector2(-132, -154), Vector2(12, -154), Vector2(36, -147), Vector2(86, -102), Vector2(152, -92), Vector2(174, -76), Vector2(178, -32),
	]), color, 174.0, -92.0, -30.0)
	_glass(ink, PackedVector2Array([Vector2(-148, -102), Vector2(-136, -142), Vector2(-62, -143), Vector2(-62, -102)]))
	_glass(ink, PackedVector2Array([Vector2(-48, -102), Vector2(-48, -143), Vector2(12, -143), Vector2(28, -138), Vector2(66, -102)]))
	ink.draw_line(Vector2(-55, -100), Vector2(-55, -40), Color(InkArt.INK, 0.65), 3.5)
	ink.draw_line(Vector2(70, -100), Vector2(66, -40), Color(InkArt.INK, 0.65), 3.5)
	InkArt.box(ink, Rect2(-42, -84, 22, 7), CHROME, 2.5)
	# A roof rack with somebody's whole life on it.
	if options.get("loaded", false):
		ink.draw_line(Vector2(-126, -162), Vector2(4, -162), InkArt.INK, 6.0)
		InkArt.box(ink, Rect2(-116, -200, 60, 36), Color(0.5, 0.32, 0.22), 4.0)
		InkArt.box(ink, Rect2(-54, -190, 48, 26), Color(0.3, 0.42, 0.46), 4.0)
		InkArt.shape(ink, FigureArt._oval(Vector2(-60, -207), Vector2(52, 11)), Color(0.72, 0.68, 0.6), 4.0)
		ink.draw_line(Vector2(-90, -218), Vector2(-84, -164), InkArt.INK, 3.0)
	_bumpers(ink, rng, 168, -44)
	_lamps(ink, 174.0, -70, options.get("lights", false))
	_dirt(ink, rng, 166, -34, options.get("dirt", 0.5))
	for x: float in [-108.0, 112.0]:
		_wheel(ink, Vector2(x, -28), 31.0, options.get("flat", false) and x > 0.0)


static func _van(ink: InkBatch, rng: RandomNumberGenerator, color: Color, kind: String, options: Dictionary) -> void:
	_shadow(ink, 258)
	match kind:
		"covenant_van":
			color = Color(0.17, 0.17, 0.23)
		"delivery":
			color = Color(0.72, 0.68, 0.58)
		"ambulance":
			color = Color(0.86, 0.86, 0.84)
	_body(ink, PackedVector2Array([
		Vector2(-228, -34), Vector2(-232, -224), Vector2(-218, -240), Vector2(98, -240), Vector2(120, -232), Vector2(170, -146), Vector2(224, -128), Vector2(236, -100), Vector2(238, -34),
	]), color, 230.0, -128.0, -32.0)
	_glass(ink, PackedVector2Array([Vector2(82, -140), Vector2(82, -218), Vector2(108, -218), Vector2(154, -140)]))
	for x: float in [-74.0, 68.0, 160.0]:
		ink.draw_line(Vector2(x, -232 if x < 100 else -138), Vector2(x, -40), Color(InkArt.INK, 0.7), 4.5)
	ink.draw_line(Vector2(-222, -150), Vector2(66, -150), Color(InkArt.INK, 0.45), 4.0)
	InkArt.box(ink, Rect2(44, -124, 18, 9), CHROME, 2.5)
	InkArt.box(ink, Rect2(80, -116, 20, 8), CHROME, 2.5)
	InkArt.shape(ink, PackedVector2Array([Vector2(150, -140), Vector2(152, -172), Vector2(172, -172), Vector2(170, -140)]), Color(0.14, 0.14, 0.18), 4.0)
	match kind:
		"covenant_van":
			# The closed eye.
			ink.draw_arc(Vector2(-148, -146), 28, 0.15 * PI, 0.85 * PI, 12, Color(0.8, 0.2, 0.2), 6.5)
			for i: int in 3:
				ink.draw_line(Vector2(-164 + i * 16, -118 + (4 if i == 1 else 0)), Vector2(-168 + i * 20, -101 + (5 if i == 1 else 0)), Color(0.8, 0.2, 0.2), 5.5)
			InkArt.text(ink, Vector2(-28, -72), str(int(options.get("number", 6))), 38, Color(0.8, 0.78, 0.8), 0, 80.0)
		"delivery":
			ink.draw_rect(Rect2(-226, -112, 290, 22), Color(0.68, 0.26, 0.2))
			InkArt.text(ink, Vector2(-80, -166), options.get("words", "HALE & SONS"), 34, Color(0.42, 0.18, 0.16), 0, 280.0)
			InkArt.text(ink, Vector2(-80, -64), "BREAD  EVERY  DAY", 19, Color(0.3, 0.28, 0.3), 0, 280.0)
		"ambulance":
			ink.draw_rect(Rect2(-226, -122, 440, 20), Color(0.82, 0.42, 0.14))
			ink.draw_rect(Rect2(-126, -208, 18, 52), Color(0.25, 0.5, 0.62))
			ink.draw_rect(Rect2(-143, -191, 52, 18), Color(0.25, 0.5, 0.62))
			InkArt.box(ink, Rect2(20, -254, 58, 15), Color(0.3, 0.45, 0.95), 3.5)
		_:
			for i: int in 5:
				ink.draw_line(Vector2(-212 + i * 30, -216), Vector2(-212 + i * 30, -164), Color(InkArt.INK, 0.16), 3.0)
	if options.get("open", false):
		InkArt.box(ink, Rect2(-232, -222, 34, 176), Color(0.05, 0.04, 0.08), 5.0)
		InkArt.shape(ink, PackedVector2Array([Vector2(-232, -222), Vector2(-292, -206), Vector2(-292, -58), Vector2(-232, -46)]), color.darkened(0.2), 5.0)
	_bumpers(ink, rng, 230, -46)
	_lamps(ink, 236.0, -92, options.get("lights", false))
	_dirt(ink, rng, 222, -36, options.get("dirt", 0.6))
	for x: float in [-146.0, 150.0]:
		_wheel(ink, Vector2(x, -31), 36.0, options.get("flat", false) and x < 0.0)


static func _pickup(ink: InkBatch, rng: RandomNumberGenerator, color: Color) -> void:
	_shadow(ink, 246)
	_body(ink, PackedVector2Array([
		Vector2(-224, -36), Vector2(-226, -112), Vector2(-26, -112), Vector2(-20, -176), Vector2(56, -178), Vector2(98, -116), Vector2(204, -106), Vector2(224, -88), Vector2(226, -36),
	]), color, 222.0, -104.0, -34.0)
	_glass(ink, PackedVector2Array([Vector2(-8, -118), Vector2(-6, -164), Vector2(50, -166), Vector2(78, -118)]))
	ink.draw_line(Vector2(-24, -112), Vector2(-24, -42), InkArt.INK, 4.0)
	ink.draw_line(Vector2(94, -112), Vector2(92, -42), Color(InkArt.INK, 0.65), 3.5)
	# Scrap in the back.
	for i: int in 5:
		InkArt.box(ink, Rect2(-212 + i * 36, -128 - (i * 13) % 29, 34, 20 + (i * 13) % 29), [Color(0.45, 0.32, 0.22), Color(0.4, 0.42, 0.46), Color(0.35, 0.44, 0.36)][i % 3], 3.5)
	ink.draw_line(Vector2(-226, -112), Vector2(-26, -112), InkArt.INK, 7.0)
	_bumpers(ink, rng, 216, -48)
	_lamps(ink, 222.0, -80, false)
	_dirt(ink, rng, 214, -38, 0.9)
	for x: float in [-142.0, 146.0]:
		_wheel(ink, Vector2(x, -32), 37.0)


static func _truck(ink: InkBatch, rng: RandomNumberGenerator, color: Color, options: Dictionary) -> void:
	_shadow(ink, 440)
	InkArt.box(ink, Rect2(-410, -62, 800, 22), Color(0.16, 0.16, 0.2), 4.0)
	# The box, with ribs and a company nobody has heard of.
	InkArt.box(ink, Rect2(-420, -290, 560, 230), Color(options.get("box", "6a5f58")), 7.0)
	ink.draw_rect(Rect2(-416, -286, 66, 222), Color(InkArt.INK, 0.25))
	for i: int in 15:
		ink.draw_line(Vector2(-384 + i * 36, -284), Vector2(-384 + i * 36, -66), Color(InkArt.INK, 0.2), 4.0)
	InkArt.text(ink, Vector2(-140, -160), options.get("words", "MERIDIAN FREIGHT"), 46, Color(0.95, 0.87, 0.7, 0.85), 0, 520.0)
	ink.draw_rect(Rect2(-416, -118, 552, 14), Color(0.72, 0.28, 0.2, 0.85))
	for i: int in 9:
		ink.draw_rect(Rect2(-410 + i * 62, -76, 30, 9), Color(0.9, 0.25, 0.2) if i % 2 == 0 else Color(0.92, 0.9, 0.86))
	# The cab.
	InkArt.shape(ink, PackedVector2Array([Vector2(160, -50), Vector2(160, -236), Vector2(182, -252), Vector2(300, -252), Vector2(356, -156), Vector2(406, -142), Vector2(414, -50)]), color, 7.0)
	ink.draw_rect(Rect2(166, -72, 242, 18), InkArt.shade(color))
	_glass(ink, PackedVector2Array([Vector2(238, -156), Vector2(238, -228), Vector2(292, -228), Vector2(334, -156)]))
	ink.draw_line(Vector2(226, -238), Vector2(226, -58), InkArt.INK, 4.0)
	ink.draw_line(Vector2(344, -150), Vector2(344, -58), Color(InkArt.INK, 0.6), 4.0)
	InkArt.box(ink, Rect2(240, -128, 26, 9), CHROME, 3.0)
	ink.draw_line(Vector2(150, -58), Vector2(150, -316), InkArt.INK, 19.0)
	ink.draw_line(Vector2(150, -58), Vector2(150, -314), CHROME.darkened(0.1), 11.0)
	InkArt.box(ink, Rect2(372, -76, 56, 28), CHROME.darkened(0.25), 4.0)
	InkArt.box(ink, Rect2(384, -112, 24, 22), Color(1.0, 0.94, 0.7), 4.0)
	_dirt(ink, rng, 400, -52, 1.0)
	for x: float in [-330.0, -240.0, 40.0, 300.0]:
		_wheel(ink, Vector2(x, -36), 42.0)


static func _bus(ink: InkBatch, rng: RandomNumberGenerator, color: Color, options: Dictionary) -> void:
	color = Color(options.color) if options.has("color") else Color(0.24, 0.42, 0.42)
	_shadow(ink, 490)
	_body(ink, PackedVector2Array([Vector2(-466, -36), Vector2(-470, -262), Vector2(-450, -282), Vector2(440, -282), Vector2(462, -266), Vector2(470, -140), Vector2(472, -36)]), color, 466.0, -124.0, -34.0)
	ink.draw_rect(Rect2(-466, -122, 936, 22), Color(0.9, 0.84, 0.66))
	for i: int in 8:
		var pane: Rect2 = Rect2(-446 + i * 96, -244, 84, 98)
		var lit: bool = options.get("lights", false)
		InkArt.box(ink, pane, Color(0.95, 0.84, 0.56) if lit else GLASS, 4.5)
		if lit and rng.randf() < 0.5:
			ink.draw_circle(Vector2(pane.get_center().x, pane.end.y - 36), 15.0, Color(InkArt.INK, 0.75))
			ink.draw_rect(Rect2(pane.get_center().x - 21, pane.end.y - 23, 42, 21), Color(InkArt.INK, 0.75))
		elif options.get("dead", false) and rng.randf() < 0.45:
			ink.draw_colored_polygon(PackedVector2Array([pane.position + Vector2(4, 4), pane.position + Vector2(50, 4), pane.position + Vector2(24, 44), pane.position + Vector2(40, 76), pane.position + Vector2(4, 60)]), Color(0.04, 0.04, 0.08))
		else:
			ink.draw_colored_polygon(PackedVector2Array([pane.position + Vector2(20, 96), pane.position + Vector2(50, 2), pane.position + Vector2(68, 2), pane.position + Vector2(38, 96)]), Color(0.8, 0.88, 1.0, 0.16))
	InkArt.box(ink, Rect2(330, -246, 74, 206), Color(0.16, 0.2, 0.28), 5.0)
	ink.draw_line(Vector2(367, -244), Vector2(367, -42), InkArt.INK, 4.0)
	_glass(ink, PackedVector2Array([Vector2(416, -150), Vector2(416, -246), Vector2(454, -246), Vector2(460, -150)]))
	InkArt.box(ink, Rect2(-300, -278, 250, 30), Color(0.08, 0.08, 0.1), 3.5)
	InkArt.text(ink, Vector2(-175, -256), options.get("words", "14  RIVERSIDE"), 21, Color(1.0, 0.74, 0.25), 0, 240.0)
	# The side carries an advertisement.
	InkArt.box(ink, Rect2(-240, -98, 300, 52), Color(0.56, 0.2, 0.26), 3.5)
	InkArt.text(ink, Vector2(-90, -62), "THE COLLECTOR CASINO", 21, Color(1.0, 0.86, 0.5), 0, 290.0)
	_bumpers(ink, rng, 462, -48)
	_lamps(ink, 470.0, -78, options.get("lights", false))
	_dirt(ink, rng, 450, -38, 1.3 if options.get("dead", false) else 0.6)
	for x: float in [-300.0, 250.0]:
		_wheel(ink, Vector2(x, -36), 42.0, options.get("flat", false))


static func _bike(ink: InkBatch, color: Color) -> void:
	_shadow(ink, 104)
	for x: float in [-62.0, 66.0]:
		ink.draw_arc(Vector2(x, -31), 27.0, 0.0, TAU, 22, InkArt.INK, 14.0)
		ink.draw_arc(Vector2(x, -31), 19.0, 0.0, TAU, 20, CHROME.darkened(0.2), 3.0)
		for i: int in 4:
			ink.draw_line(Vector2(x, -31) + Vector2.from_angle(i * PI * 0.25) * 18.0, Vector2(x, -31) - Vector2.from_angle(i * PI * 0.25) * 18.0, Color(0.5, 0.52, 0.58), 2.0)
	ink.draw_line(Vector2(66, -31), Vector2(38, -96), InkArt.INK, 10.0)
	ink.draw_line(Vector2(66, -31), Vector2(38, -96), CHROME, 5.0)
	ink.draw_line(Vector2(-62, -31), Vector2(-10, -36), InkArt.INK, 12.0)
	InkArt.box(ink, Rect2(-22, -56, 46, 34), Color(0.36, 0.38, 0.44), 4.5)
	for i: int in 3:
		ink.draw_line(Vector2(-16, -48 + i * 8), Vector2(18, -48 + i * 8), InkArt.INK, 3.0)
	InkArt.shape(ink, InkArt.smooth(PackedVector2Array([Vector2(-14, -62), Vector2(-6, -84), Vector2(28, -86), Vector2(42, -68), Vector2(20, -58)])), color, 4.5)
	InkArt.shape(ink, PackedVector2Array([Vector2(-82, -74), Vector2(-74, -84), Vector2(-12, -72), Vector2(-12, -62), Vector2(-70, -62)]), Color(0.14, 0.12, 0.15), 4.0)
	ink.draw_line(Vector2(38, -96), Vector2(20, -104), InkArt.INK, 8.0)
	ink.draw_circle(Vector2(52, -84), 11.0, InkArt.INK)
	ink.draw_circle(Vector2(54, -84), 7.0, Color(1.0, 0.94, 0.7))
	ink.draw_line(Vector2(0, -26), Vector2(-88, -20), InkArt.INK, 11.0)
	ink.draw_line(Vector2(0, -26), Vector2(-86, -20), CHROME, 6.0)


## Burnt out long ago.
static func _wreck(ink: InkBatch, rng: RandomNumberGenerator) -> void:
	_shadow(ink, 236)
	for i: int in 9:
		ink.draw_colored_polygon(FigureArt._oval(Vector2(rng.randf_range(-230, 230), rng.randf_range(-4, 14)), Vector2(rng.randf_range(20, 60), 7)), Color(0.05, 0.04, 0.05, 0.6))
	var rust: Color = Color(0.33, 0.21, 0.17)
	InkArt.shape(ink, PackedVector2Array([
		Vector2(-216, -14), Vector2(-222, -72), Vector2(-198, -92), Vector2(-134, -96), Vector2(-94, -140), Vector2(-64, -148), Vector2(34, -142), Vector2(62, -132), Vector2(108, -90),
		Vector2(150, -98), Vector2(196, -80), Vector2(212, -58), Vector2(214, -14),
	]), rust, 6.5)
	for i: int in 13:
		ink.draw_colored_polygon(FigureArt._oval(Vector2(rng.randf_range(-190, 190), rng.randf_range(-78, -26)), Vector2(rng.randf_range(12, 40), rng.randf_range(6, 16))), Color(0.5, 0.3, 0.2, 0.5) if i % 2 == 0 else Color(0.12, 0.09, 0.1, 0.6))
	InkArt.shape(ink, PackedVector2Array([Vector2(-116, -96), Vector2(-84, -132), Vector2(-20, -136), Vector2(-20, -96)]), Color(0.04, 0.03, 0.06), 5.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(-4, -96), Vector2(-4, -134), Vector2(34, -132), Vector2(54, -124), Vector2(84, -94)]), Color(0.04, 0.03, 0.06), 5.0)
	ink.draw_line(Vector2(-12, -96), Vector2(-14, -26), InkArt.INK, 5.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(104, -92), Vector2(130, -146), Vector2(184, -122), Vector2(160, -96)]), rust.darkened(0.25), 5.0)
	for x: float in [-138.0, 134.0]:
		ink.draw_circle(Vector2(x, -20), 30.0, Color(0.05, 0.04, 0.07))
		ink.draw_circle(Vector2(x, -18), 17.0, Color(0.3, 0.25, 0.25))
		ink.draw_circle(Vector2(x, -18), 6.0, InkArt.INK)


static func _forklift(ink: InkBatch) -> void:
	_shadow(ink, 128)
	var paint_: Color = Color(0.86, 0.62, 0.16)
	for x: float in [66.0, 82.0]:
		ink.draw_line(Vector2(x, -8), Vector2(x, -216), InkArt.INK, 12.0)
		ink.draw_line(Vector2(x, -8), Vector2(x, -214), Color(0.4, 0.42, 0.48), 6.0)
	InkArt.box(ink, Rect2(84, -16, 74, 10), Color(0.4, 0.42, 0.48), 4.0)
	InkArt.box(ink, Rect2(92, -96, 62, 78), Color(0.55, 0.4, 0.26), 4.5)
	ink.draw_line(Vector2(92, -56), Vector2(154, -56), InkArt.INK, 4.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(-112, -28), Vector2(-112, -92), Vector2(-92, -106), Vector2(-28, -106), Vector2(-20, -66), Vector2(58, -66), Vector2(58, -28)]), paint_, 6.0)
	for x: float in [-84.0, 40.0]:
		ink.draw_line(Vector2(x, -100 if x < 0 else -66), Vector2(x + 8, -200), InkArt.INK, 9.0)
	InkArt.box(ink, Rect2(-88, -210, 148, 14), paint_.darkened(0.2), 4.5)
	InkArt.box(ink, Rect2(-66, -122, 44, 18), Color(0.14, 0.13, 0.17), 4.0)
	ink.draw_line(Vector2(20, -66), Vector2(6, -116), InkArt.INK, 6.0)
	for i: int in 4:
		ink.draw_rect(Rect2(-108 + i * 20, -44, 11, 14), InkArt.INK)
	_wheel(ink, Vector2(-74, -24), 27.0)
	_wheel(ink, Vector2(36, -26), 29.0)

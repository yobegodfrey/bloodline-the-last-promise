class_name StreetKit
extends RefCounted
## Furniture of the street: lamps, signals, signs, bins, benches, stalls, boxes, poles, barriers and rubbish.
## Every piece stands on `at`, its foot, unless its comment says otherwise. `life` collects lights and smoke.

const STEEL: Color = Color(0.24, 0.26, 0.32)
const KINDS: PackedStringArray = [
	"lamp", "old_lamp", "signal", "road_sign", "bin", "dumpster", "bench", "phone_booth", "pole", "barrier", "cone", "newspaper", "mailbox", "bus_stop", "stall", "hydrant", "bollard",
	"tree", "crates", "bags", "pallets", "tyres", "boxes", "cart", "fence", "tape", "skid", "glass", "suitcases", "shrine", "generator", "floodlight", "scaffold", "excavator",
	"billboard", "chalk", "camera", "vending", "bicycle", "drum_fire", "cable_reel", "planter", "clothes_rack", "blood_trail", "papers", "ladder", "sandbags", "table_set",
]


static func paint(ink: InkBatch, at: Vector2, kind: String, seed_: int, style: SceneryStyle, options: Dictionary = {}, life: Array = []) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_ * 977 + 5
	var place: Transform2D = Transform2D(0.0, Vector2.ONE * float(options.get("scale", 1.0)), 0.0, at)
	if options.get("flip", false):
		place = place * Transform2D(0.0, Vector2(-1, 1), 0.0, Vector2.ZERO)
	ink.draw_set_transform_matrix(place)
	var moving: Array = []
	StreetKit.new().call("_" + kind, ink, rng, style, options, moving)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)
	# Whatever moves was noted in the space of the piece.
	for entry: Array in moving:
		entry[1] = place * (entry[1] as Vector2)
		life.append(entry)


static func _shade(ink: InkBatch, half: float) -> void:
	ink.draw_colored_polygon(FigureArt._oval(Vector2(0, 2), Vector2(half, half * 0.2)), Color(0, 0, 0, 0.38))


func _lamp(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, life: Array) -> void:
	var glow: Color = Color(options.get("color", "ffd980"))
	InkArt.shape(ink, PackedVector2Array([Vector2(-7, -360), Vector2(5, -360), Vector2(9, 0), Vector2(-11, 0)]), STEEL, 4.0)
	ink.draw_line(Vector2(-4, -356), Vector2(-5, -8), Color(1, 1, 1, 0.14), 2.5)
	InkArt.box(ink, Rect2(-17, -46, 32, 48), STEEL.lightened(0.08), 4.0)
	InkArt.box(ink, Rect2(-9, -36, 15, 22), STEEL.darkened(0.2), 2.5)
	ink.draw_polyline(PackedVector2Array([Vector2(-1, -352), Vector2(10, -378), Vector2(40, -388), Vector2(74, -386)]), InkArt.INK, 12.0)
	ink.draw_polyline(PackedVector2Array([Vector2(-1, -352), Vector2(10, -378), Vector2(40, -388), Vector2(74, -386)]), STEEL.lightened(0.1), 6.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(48, -396), Vector2(104, -394), Vector2(116, -376), Vector2(42, -376)]), STEEL, 4.0)
	life.append(["street_lamp", Vector2(80, -374), glow, options.get("broken", false)])


func _old_lamp(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, life: Array) -> void:
	var iron: Color = Color(0.17, 0.2, 0.22)
	InkArt.shape(ink, PackedVector2Array([Vector2(-6, -286), Vector2(6, -286), Vector2(8, -60), Vector2(18, 0), Vector2(-18, 0), Vector2(-8, -60)]), iron, 4.0)
	for y: float in [-66.0, -276.0, -160.0]:
		InkArt.box(ink, Rect2(-13, y, 26, 9), iron.lightened(0.12), 3.0)
	ink.draw_line(Vector2(-32, -262), Vector2(32, -262), InkArt.INK, 7.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(-20, -346), Vector2(20, -346), Vector2(13, -290), Vector2(-13, -290)]), Color(1.0, 0.86, 0.55), 4.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(-26, -344), Vector2(0, -372), Vector2(26, -344)]), iron, 4.0)
	life.append(["street_lamp", Vector2(0, -318), Color(options.get("color", "ffd27a")), options.get("broken", false)])


func _signal(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, _options: Dictionary, life: Array) -> void:
	InkArt.box(ink, Rect2(-6, -330, 12, 332), STEEL, 4.0)
	InkArt.box(ink, Rect2(-22, -334, 44, 112), Color(0.13, 0.14, 0.17), 4.5)
	for i: int in 3:
		ink.draw_circle(Vector2(0, -314 + i * 36), 14.0, Color(0.05, 0.05, 0.07))
		ink.draw_line(Vector2(-14, -326 + i * 36), Vector2(16, -326 + i * 36), InkArt.INK, 5.0)
	life.append(["signal", Vector2(0, -314), 36.0])
	InkArt.box(ink, Rect2(-13, -132, 26, 40), Color(0.86, 0.66, 0.2), 3.5)
	ink.draw_circle(Vector2(0, -110), 6.0, Color(0.85, 0.85, 0.85))


func _road_sign(ink: InkBatch, rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, _life: Array) -> void:
	InkArt.box(ink, Rect2(-4, -230, 8, 232), Color(0.5, 0.52, 0.56), 3.0)
	var words: String = options.get("words", "")
	if not words.is_empty():
		var wide: float = maxf(words.length() * 14.0 + 26.0, 90.0)
		InkArt.box(ink, Rect2(-wide * 0.5, -258, wide, 44), Color(options.get("color", "2a5a4a")), 4.0)
		ink.draw_rect(Rect2(-wide * 0.5 + 6, -252, wide - 12, 32), Color(1, 1, 1, 0.5), false, 2.0)
		InkArt.text(ink, Vector2(0, -227), words, 22, Color(0.96, 0.95, 0.9), 0, wide)
		return
	match rng.randi() % 4:
		0:
			InkArt.shape(ink, FigureArt._oval(Vector2(0, -246), Vector2(34, 34)), Color(0.78, 0.18, 0.18), 4.0)
			ink.draw_rect(Rect2(-22, -253, 44, 14), Color(0.96, 0.95, 0.92))
		1:
			InkArt.shape(ink, PackedVector2Array([Vector2(0, -290), Vector2(38, -224), Vector2(-38, -224)]), Color(0.95, 0.76, 0.2), 5.0)
			ink.draw_line(Vector2(0, -268), Vector2(0, -246), InkArt.INK, 7.0)
			ink.draw_circle(Vector2(0, -235), 4.0, InkArt.INK)
		2:
			InkArt.shape(ink, FigureArt._oval(Vector2(0, -246), Vector2(34, 34)), Color(0.22, 0.36, 0.66), 4.0)
			ink.draw_line(Vector2(-22, -268), Vector2(22, -224), Color(0.85, 0.2, 0.2), 8.0)
			ink.draw_arc(Vector2(0, -246), 28.0, 0.0, TAU, 20, Color(0.85, 0.2, 0.2), 6.0)
		3:
			InkArt.box(ink, Rect2(-60, -262, 120, 36), Color(0.94, 0.93, 0.9), 4.0)
			InkArt.text(ink, Vector2(-6, -236), "ONE WAY", 20, InkArt.INK, 0, 110.0)


func _bin(ink: InkBatch, rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, _life: Array) -> void:
	_shade(ink, 46)
	var metal: Color = Color(0.36, 0.42, 0.46)
	if options.get("fallen", false):
		InkArt.shape(ink, PackedVector2Array([Vector2(-50, -62), Vector2(44, -56), Vector2(44, 0), Vector2(-50, 2)]), metal, 4.5)
		ink.draw_circle(Vector2(-50, -30), 31.0, InkArt.INK)
		ink.draw_circle(Vector2(-50, -30), 25.0, Color(0.1, 0.1, 0.13))
		_litter(ink, rng, Vector2(-100, 0), 8)
		return
	for i: int in 4:
		InkArt.shape(ink, FigureArt._oval(Vector2(-24 + i * 16, -98 - (i % 2) * 9), Vector2(15, 13)), [Color(0.7, 0.66, 0.56), Color(0.3, 0.3, 0.36), Color(0.62, 0.36, 0.26), Color(0.42, 0.5, 0.4)][i], 3.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(-38, -92), Vector2(38, -92), Vector2(30, 2), Vector2(-30, 2)]), metal, 4.5)
	ink.draw_colored_polygon(PackedVector2Array([Vector2(-36, -90), Vector2(-22, -90), Vector2(-18, 0), Vector2(-28, 0)]), Color(InkArt.INK, 0.3))
	for x: float in [-12.0, 4.0, 20.0]:
		ink.draw_line(Vector2(x, -84), Vector2(x * 0.82, -8), Color(InkArt.INK, 0.45), 3.5)
	InkArt.box(ink, Rect2(-42, -98, 84, 12), metal.lightened(0.15), 3.5)


func _dumpster(ink: InkBatch, rng: RandomNumberGenerator, style: SceneryStyle, options: Dictionary, _life: Array) -> void:
	_shade(ink, 128)
	var color: Color = Color(options.get("color", "2f5a48"))
	for i: int in 5:
		InkArt.shape(ink, InkArt.smooth(PackedVector2Array([Vector2(-104 + i * 44, -112), Vector2(-92 + i * 44, -150 - (i % 2) * 12), Vector2(-64 + i * 44, -148), Vector2(-52 + i * 44, -112)])), Color(0.13, 0.13, 0.17) if i % 3 != 1 else Color(0.5, 0.5, 0.52), 3.5)
	InkArt.shape(ink, PackedVector2Array([Vector2(-122, -118), Vector2(122, -118), Vector2(112, -12), Vector2(-112, -12)]), color, 5.5)
	ink.draw_colored_polygon(PackedVector2Array([Vector2(-118, -114), Vector2(-84, -114), Vector2(-80, -14), Vector2(-108, -14)]), Color(InkArt.INK, 0.3))
	for i: int in 5:
		ink.draw_line(Vector2(-66 + i * 38, -108), Vector2(-62 + i * 36, -18), Color(InkArt.INK, 0.4), 5.0)
	InkArt.box(ink, Rect2(-128, -124, 256, 13), color.lightened(0.14), 4.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(-126, -124), Vector2(-150, -186), Vector2(-24, -190), Vector2(-4, -124)]), color.darkened(0.3), 4.5)
	for x: float in [-88.0, 88.0]:
		ink.draw_circle(Vector2(x, -6), 11.0, InkArt.INK)
	WallMarks.streaks(ink, rng, Vector2(-100, -108), 200.0, 5, Color(0.5, 0.3, 0.18, 0.4))
	InkArt.text(ink, Vector2(20, -52), style.graffiti[rng.randi() % style.graffiti.size()], 21, Color(0.9, 0.86, 0.7, 0.6), 0, 200.0)


func _bench(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, _life: Array) -> void:
	_shade(ink, 92)
	var wood: Color = Color(0.46, 0.31, 0.2)
	for x: float in [-70.0, 62.0]:
		InkArt.box(ink, Rect2(x, -92, 9, 94), STEEL, 3.0)
		InkArt.box(ink, Rect2(x - 5, -8, 30, 9), STEEL, 3.0)
	for y: float in [-92.0, -72.0]:
		InkArt.box(ink, Rect2(-90, y, 180, 13), wood, 3.0)
	InkArt.box(ink, Rect2(-94, -44, 188, 12), wood.lightened(0.12), 3.5)
	if options.get("sleeper", false):
		InkArt.shape(ink, InkArt.smooth(PackedVector2Array([Vector2(-84, -44), Vector2(-60, -72), Vector2(0, -78), Vector2(66, -66), Vector2(86, -44)])), Color(0.42, 0.4, 0.34), 4.0)
		ink.draw_circle(Vector2(-76, -58), 15.0, InkArt.INK)
		ink.draw_circle(Vector2(-76, -58), 11.0, Color(0.32, 0.36, 0.42))


func _phone_booth(ink: InkBatch, rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, life: Array) -> void:
	_shade(ink, 62)
	var frame: Color = Color(0.2, 0.38, 0.46)
	InkArt.box(ink, Rect2(-52, -236, 104, 238), frame, 5.0)
	InkArt.box(ink, Rect2(-41, -198, 82, 190), Color(0.3, 0.46, 0.55, 0.85), 4.0)
	InkArt.box(ink, Rect2(-10, -158, 40, 62), Color(0.13, 0.13, 0.17), 3.5)
	for i: int in 9:
		ink.draw_rect(Rect2(-3 + (i % 3) * 9, -136 + int(i / 3.0) * 9, 6, 6), Color(0.72, 0.74, 0.78))
	if options.get("hanging", true):
		# Somebody left in the middle of a call.
		ink.draw_polyline(PackedVector2Array([Vector2(-8, -146), Vector2(-24, -110), Vector2(-20, -66)]), InkArt.INK, 3.5)
		ink.draw_line(Vector2(-28, -70), Vector2(-12, -46), InkArt.INK, 11.0)
	else:
		ink.draw_line(Vector2(-17, -152), Vector2(-17, -122), InkArt.INK, 10.0)
	ink.draw_colored_polygon(PackedVector2Array([Vector2(-30, -10), Vector2(6, -196), Vector2(24, -196), Vector2(-12, -10)]), Color(1, 1, 1, 0.16))
	if options.get("broken", false):
		WallMarks.crack(ink, rng, Vector2(14, -180), 60.0)
	InkArt.box(ink, Rect2(-58, -252, 116, 34), frame.darkened(0.25), 4.5)
	InkArt.text(ink, Vector2(0, -228), "PHONE", 20, Color(1.0, 0.94, 0.75), 0, 110.0)
	life.append(["lamp", Vector2(0, -206), Color(0.75, 0.92, 1.0), true])


## A pole with cross arms. Wires run out of the picture on both sides.
func _pole(ink: InkBatch, rng: RandomNumberGenerator, style: SceneryStyle, options: Dictionary, life: Array) -> void:
	var wood: Color = Color(0.3, 0.22, 0.19)
	for y: float in [-512.0, -470.0]:
		var reach: float = options.get("reach", 760.0)
		WallMarks.cable(ink, Vector2(-reach, y + 14), Vector2(0, y), 44.0)
		WallMarks.cable(ink, Vector2(0, y), Vector2(reach, y + 14), 44.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(-8, -540), Vector2(8, -540), Vector2(13, 0), Vector2(-13, 0)]), wood, 4.5)
	for y: float in [-512.0, -470.0]:
		InkArt.box(ink, Rect2(-66, y - 6, 132, 12), wood.lightened(0.1), 3.5)
		for x: float in [-54.0, -28.0, 28.0, 54.0]:
			InkArt.box(ink, Rect2(x - 5, y - 20, 10, 14), Color(0.62, 0.72, 0.72), 2.5)
	InkArt.box(ink, Rect2(10, -440, 40, 66), Color(0.42, 0.45, 0.5), 4.0)
	for i: int in 3:
		ink.draw_line(Vector2(16, -426 + i * 16), Vector2(44, -426 + i * 16), Color(InkArt.INK, 0.5), 3.0)
	ink.draw_polyline(PackedVector2Array([Vector2(30, -374), Vector2(22, -340), Vector2(6, -330)]), InkArt.INK, 4.0)
	if options.get("sparks", false):
		life.append(["sparks", Vector2(34, -376)])
	WallMarks.poster(ink, rng, Vector2(-24, -190), style.posters[rng.randi() % style.posters.size()], rng.randf() < 0.5)


func _barrier(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, life: Array) -> void:
	_shade(ink, 84)
	if options.get("concrete", false):
		InkArt.shape(ink, PackedVector2Array([Vector2(-96, -78), Vector2(96, -78), Vector2(106, -28), Vector2(118, 2), Vector2(-118, 2), Vector2(-106, -28)]), Color(0.52, 0.52, 0.53), 5.0)
		for i: int in 5:
			ink.draw_colored_polygon(PackedVector2Array([Vector2(-88 + i * 38, -70), Vector2(-70 + i * 38, -70), Vector2(-82 + i * 38, -36), Vector2(-100 + i * 38, -36)]), Color(0.92, 0.72, 0.2))
		return
	for x: float in [-66.0, 58.0]:
		ink.draw_line(Vector2(x, -96), Vector2(x - 17, 2), InkArt.INK, 9.0)
		ink.draw_line(Vector2(x, -96), Vector2(x + 23, 2), InkArt.INK, 9.0)
	for y: float in [-92.0, -56.0]:
		InkArt.box(ink, Rect2(-88, y, 176, 24), Color(0.93, 0.92, 0.88), 4.0)
		for i: int in 5:
			ink.draw_colored_polygon(PackedVector2Array([Vector2(-72 + i * 34, y + 2), Vector2(-56 + i * 34, y + 2), Vector2(-68 + i * 34, y + 22), Vector2(-84 + i * 34, y + 22)]), Color(0.85, 0.32, 0.14))
	life.append(["hazard", Vector2(-66, -108), Color(1.0, 0.6, 0.12)])


func _cone(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, _life: Array) -> void:
	if options.get("fallen", false):
		ink.draw_set_transform_matrix(ink._place * Transform2D(1.35, Vector2(0, -12)))
	InkArt.shape(ink, PackedVector2Array([Vector2(-7, -58), Vector2(7, -58), Vector2(19, -4), Vector2(-19, -4)]), Color(0.9, 0.4, 0.14), 4.0)
	ink.draw_colored_polygon(PackedVector2Array([Vector2(-10, -40), Vector2(10, -40), Vector2(14, -24), Vector2(-14, -24)]), Color(0.95, 0.94, 0.9))
	InkArt.box(ink, Rect2(-27, -6, 54, 8), Color(0.75, 0.32, 0.12), 3.0)


func _newspaper(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, _life: Array) -> void:
	_shade(ink, 38)
	var color: Color = Color(options.get("color", "a8342c"))
	for x: float in [-24.0, 16.0]:
		InkArt.box(ink, Rect2(x, -26, 8, 28), STEEL, 3.0)
	InkArt.box(ink, Rect2(-34, -112, 68, 88), color, 4.5)
	InkArt.box(ink, Rect2(-25, -102, 50, 38), Color(0.9, 0.87, 0.78), 3.5)
	ink.draw_rect(Rect2(-20, -97, 40, 7), InkArt.INK)
	ink.draw_rect(Rect2(-20, -86, 18, 17), Color(0.45, 0.45, 0.48))
	for i: int in 3:
		ink.draw_line(Vector2(3, -84 + i * 6), Vector2(20, -84 + i * 6), Color(0.45, 0.45, 0.48), 2.0)
	InkArt.box(ink, Rect2(-18, -52, 36, 10), color.lightened(0.25), 2.5)


func _mailbox(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, _options: Dictionary, _life: Array) -> void:
	_shade(ink, 40)
	var color: Color = Color(0.2, 0.34, 0.56)
	for x: float in [-28.0, 20.0]:
		InkArt.box(ink, Rect2(x, -18, 9, 20), STEEL, 3.0)
	InkArt.shape(ink, InkArt.smooth(PackedVector2Array([Vector2(-34, -16), Vector2(-34, -88), Vector2(-20, -118), Vector2(20, -118), Vector2(34, -88), Vector2(34, -16)])), color, 4.5)
	InkArt.box(ink, Rect2(-20, -88, 40, 9), Color(0.08, 0.1, 0.18), 3.0)
	ink.draw_rect(Rect2(-18, -62, 36, 22), Color(0.92, 0.92, 0.9))
	ink.draw_line(Vector2(-18, -62), Vector2(0, -49), color, 3.0)
	ink.draw_line(Vector2(18, -62), Vector2(0, -49), color, 3.0)


func _bus_stop(ink: InkBatch, rng: RandomNumberGenerator, style: SceneryStyle, options: Dictionary, life: Array) -> void:
	_shade(ink, 178)
	InkArt.box(ink, Rect2(-160, -214, 306, 206), Color(0.35, 0.5, 0.58, 0.5), 4.5)
	for i: int in 2:
		ink.draw_colored_polygon(PackedVector2Array([Vector2(-120 + i * 110, -12), Vector2(-60 + i * 110, -210), Vector2(-32 + i * 110, -210), Vector2(-92 + i * 110, -12)]), Color(1, 1, 1, 0.12))
	for x: float in [-166.0, -14.0, 140.0]:
		InkArt.box(ink, Rect2(x, -222, 12, 224), STEEL, 3.5)
	InkArt.box(ink, Rect2(-186, -238, 372, 20), STEEL.lightened(0.1), 4.5)
	InkArt.box(ink, Rect2(-140, -58, 118, 11), Color(0.7, 0.42, 0.2), 3.5)
	InkArt.box(ink, Rect2(12, -190, 116, 158), Color(0.95, 0.93, 0.86), 4.5)
	life.append(["advert", Vector2(17, -185), Vector2(106, 148), rng.randi() % 3])
	InkArt.text(ink, Vector2(-86, -223), options.get("words", "MARKET ST"), 15, Color(0.95, 0.93, 0.85), 0, 160.0)
	if rng.randf() < style.decay:
		WallMarks.crack(ink, rng, Vector2(-80, -190), 90.0)


## A stall with an awning, a lamp and somebody's goods.
func _stall(ink: InkBatch, rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, life: Array) -> void:
	_shade(ink, 140)
	var pair: Array = [[Color(0.72, 0.24, 0.22), Color(0.9, 0.86, 0.76)], [Color(0.2, 0.46, 0.42), Color(0.92, 0.84, 0.62)], [Color(0.84, 0.58, 0.2), Color(0.42, 0.2, 0.26)]][rng.randi() % 3]
	if options.get("wrecked", false):
		ink.draw_line(Vector2(-120, 0), Vector2(60, -126), InkArt.INK, 9.0)
		InkArt.shape(ink, PackedVector2Array([Vector2(-138, -20), Vector2(-76, -96), Vector2(84, -132), Vector2(142, -30), Vector2(40, -44), Vector2(-50, -14)]), pair[0], 5.0)
		for i: int in 4:
			ink.draw_line(Vector2(-88 + i * 50, -74 - i * 14), Vector2(-86 + i * 58, -20 - i * 6), pair[1], 15.0)
		for i: int in 13:
			ink.draw_circle(Vector2(rng.randf_range(-170, 180), rng.randf_range(-4, 12)), 8.0, [Color(0.86, 0.48, 0.2), Color(0.52, 0.66, 0.3), Color(0.82, 0.24, 0.2)][i % 3])
		InkArt.box(ink, Rect2(64, -46, 92, 46), Color(0.5, 0.34, 0.22), 4.0)
		return
	for x: float in [-116.0, 108.0]:
		InkArt.box(ink, Rect2(x, -206, 8, 208), Color(0.42, 0.3, 0.22), 3.0)
	InkArt.box(ink, Rect2(-126, -78, 252, 78), Color(0.44, 0.29, 0.2), 5.0)
	for i: int in 6:
		ink.draw_line(Vector2(-104 + i * 42, -72), Vector2(-104 + i * 42, -4), Color(InkArt.INK, 0.35), 3.5)
	for i: int in 5:
		var at: Vector2 = Vector2(-100 + i * 50, -80)
		var tone: Color = [Color(0.86, 0.48, 0.2), Color(0.5, 0.66, 0.3), Color(0.84, 0.72, 0.3), Color(0.7, 0.28, 0.24), Color(0.5, 0.36, 0.56)][(i + rng.randi()) % 5]
		InkArt.shape(ink, PackedVector2Array([at + Vector2(-23, -16), at + Vector2(23, -16), at + Vector2(19, 2), at + Vector2(-19, 2)]), Color(0.6, 0.44, 0.28), 3.0)
		for k: int in 6:
			ink.draw_circle(at + Vector2(-16 + (k % 4) * 11, -20 - int(k / 4.0) * 9), 7.5, tone.darkened(0.12 * (k % 2)))
	for i: int in 9:
		var left: float = -138.0 + i * 31.0
		ink.draw_colored_polygon(PackedVector2Array([Vector2(left + 8 - i * 1.0, -236), Vector2(left + 38 - i * 1.0, -236), Vector2(left + 31, -190), Vector2(left, -190)]), pair[i % 2].darkened(0.08))
		ink.draw_circle(Vector2(left + 15.5, -190), 15.5, pair[i % 2])
	ink.draw_line(Vector2(-132, -236), Vector2(140, -236), InkArt.INK, 5.0)
	life.append(["lamp", Vector2(0, -160), Color(1.0, 0.84, 0.5), false])


func _hydrant(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, life: Array) -> void:
	PropArt.paint(ink, ink._place, "hydrant", false)
	if options.get("leak", false):
		life.append(["steam", Vector2(30, -44), 0.5])


func _bollard(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, _options: Dictionary, _life: Array) -> void:
	InkArt.shape(ink, PackedVector2Array([Vector2(-9, -62), Vector2(0, -70), Vector2(9, -62), Vector2(11, 0), Vector2(-11, 0)]), STEEL, 4.0)
	ink.draw_rect(Rect2(-9, -52, 18, 9), Color(0.9, 0.72, 0.22))


func _tree(ink: InkBatch, rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, _life: Array) -> void:
	var bark: Color = Color(0.25, 0.19, 0.2)
	InkArt.box(ink, Rect2(-46, -10, 92, 13), Color(0.4, 0.4, 0.44), 3.5)
	ink.draw_polyline(PackedVector2Array([Vector2(0, 0), Vector2(-5, -100), Vector2(4, -190)]), InkArt.INK, 22.0)
	ink.draw_polyline(PackedVector2Array([Vector2(0, 0), Vector2(-5, -100), Vector2(4, -190)]), bark, 14.0)
	for i: int in 7:
		var from: Vector2 = Vector2(-2, -120 - i * 13)
		var way: float = -1.0 if i % 2 == 0 else 1.0
		var tip: Vector2 = from + Vector2(way * rng.randf_range(46, 92), -rng.randf_range(50, 104))
		ink.draw_line(from, tip, InkArt.INK, 8.0)
		ink.draw_line(tip, tip + Vector2(way * 28, -30), InkArt.INK, 4.5)
		ink.draw_line(from.lerp(tip, 0.6), from.lerp(tip, 0.6) + Vector2(way * 6, -44), InkArt.INK, 4.5)
	if options.get("bare", false):
		return
	for i: int in 9:
		var at: Vector2 = Vector2(rng.randf_range(-88, 88), rng.randf_range(-292, -196))
		ink.draw_circle(at, rng.randf_range(32, 54), Color(0.15, 0.24, 0.22).lightened(rng.randf() * 0.1))
	for i: int in 9:
		ink.draw_circle(Vector2(rng.randf_range(-84, 84), rng.randf_range(-296, -206)), rng.randf_range(10, 22), Color(0.25, 0.37, 0.28))


func _crates(ink: InkBatch, rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, _life: Array) -> void:
	_shade(ink, 98)
	for entry: Array in [[-88.0, 0.0, 84.0], [2.0, 0.0, 78.0], [-46.0, -82.0, 74.0]]:
		var size: float = entry[2]
		var wood: Color = Color(0.52, 0.37, 0.24).darkened(rng.randf_range(0.0, 0.2))
		InkArt.box(ink, Rect2(entry[0], entry[1] - size, size, size), wood, 4.5)
		ink.draw_line(Vector2(entry[0] + 8, entry[1] - 8), Vector2(entry[0] + size - 8, entry[1] - size + 8), wood.lightened(0.14), 10.0)
		ink.draw_rect(Rect2(entry[0] + 5, entry[1] - size + 5, size - 10, size - 10), Color(InkArt.INK, 0.5), false, 3.0)
	InkArt.text(ink, Vector2(-9, -110), options.get("words", "FRAGILE"), 14, Color(0.95, 0.88, 0.7, 0.8), 0, 80.0)


func _bags(ink: InkBatch, rng: RandomNumberGenerator, _style: SceneryStyle, _options: Dictionary, _life: Array) -> void:
	_shade(ink, 84)
	for i: int in 4:
		var x: float = -58.0 + i * 38.0
		var tall: float = rng.randf_range(44, 66)
		InkArt.shape(ink, InkArt.smooth(PackedVector2Array([Vector2(x - 32, 0), Vector2(x - 27, -tall * 0.6), Vector2(x - 4, -tall), Vector2(x + 4, -tall), Vector2(x + 28, -tall * 0.6), Vector2(x + 32, 0)])), [Color(0.12, 0.12, 0.17), Color(0.2, 0.2, 0.26), Color(0.32, 0.36, 0.34), Color(0.14, 0.14, 0.2)][i], 4.0)
		ink.draw_line(Vector2(x - 6, -tall), Vector2(x - 12, -tall - 12), InkArt.INK, 5.0)
		ink.draw_line(Vector2(x + 4, -tall), Vector2(x + 12, -tall - 11), InkArt.INK, 5.0)
		ink.draw_line(Vector2(x - 14, -tall * 0.6), Vector2(x - 19, -tall * 0.25), Color(1, 1, 1, 0.18), 4.0)
	_litter(ink, rng, Vector2(60, 4), 4)


func _pallets(ink: InkBatch, rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, _life: Array) -> void:
	_shade(ink, 92)
	for i: int in int(options.get("count", 5)):
		var x: float = rng.randf_range(-6, 6)
		var wood: Color = Color(0.54, 0.4, 0.27).darkened(0.07 * (i % 3))
		InkArt.box(ink, Rect2(-82 + x, -13 - i * 21, 164, 8), wood, 3.0)
		for k: int in 3:
			InkArt.box(ink, Rect2(-80 + x + k * 72, -7 - i * 21, 16, 9), wood.darkened(0.25), 2.5)


func _tyres(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, _options: Dictionary, _life: Array) -> void:
	_shade(ink, 76)
	for i: int in 4:
		InkArt.shape(ink, FigureArt._oval(Vector2(-26 + (i % 2) * 6, -13 - i * 23), Vector2(42, 15)), Color(0.13, 0.13, 0.17), 4.0)
		ink.draw_line(Vector2(-58, -13 - i * 23), Vector2(6, -13 - i * 23), Color(0.26, 0.26, 0.31), 3.5)
	ink.draw_circle(Vector2(48, -36), 38.0, InkArt.INK)
	ink.draw_circle(Vector2(48, -36), 33.0, Color(0.15, 0.15, 0.19))
	ink.draw_circle(Vector2(48, -36), 16.0, Color(0.05, 0.05, 0.08))


func _boxes(ink: InkBatch, rng: RandomNumberGenerator, _style: SceneryStyle, _options: Dictionary, _life: Array) -> void:
	_shade(ink, 82)
	for entry: Array in [[-74.0, 0.0, 74.0, 54.0], [6.0, 0.0, 62.0, 42.0], [-56.0, -56.0, 56.0, 40.0]]:
		var card: Color = Color(0.62, 0.48, 0.33).darkened(rng.randf_range(0.0, 0.18))
		InkArt.box(ink, Rect2(entry[0], entry[1] - entry[3], entry[2], entry[3]), card, 4.0)
		ink.draw_rect(Rect2(entry[0] + entry[2] * 0.42, entry[1] - entry[3], entry[2] * 0.16, entry[3]), Color(0.78, 0.66, 0.46, 0.8))
	InkArt.shape(ink, PackedVector2Array([Vector2(6, -42), Vector2(-10, -58), Vector2(26, -60), Vector2(36, -42)]), Color(0.68, 0.53, 0.36), 3.5)


func _cart(ink: InkBatch, rng: RandomNumberGenerator, _style: SceneryStyle, _options: Dictionary, _life: Array) -> void:
	_shade(ink, 60)
	for i: int in 3:
		InkArt.shape(ink, FigureArt._oval(Vector2(-20 + i * 24, -96 - (i % 2) * 8), Vector2(22, 18)), [Color(0.3, 0.36, 0.42), Color(0.5, 0.4, 0.3), Color(0.36, 0.3, 0.4)][i], 3.5)
	InkArt.shape(ink, PackedVector2Array([Vector2(-50, -92), Vector2(50, -86), Vector2(38, -40), Vector2(-38, -40)]), Color(0.62, 0.65, 0.7, 0.35), 4.0)
	for i: int in 5:
		ink.draw_line(Vector2(-38 + i * 19, -90), Vector2(-30 + i * 15, -42), Color(0.72, 0.74, 0.8), 3.0)
	ink.draw_line(Vector2(-46, -66), Vector2(44, -64), Color(0.72, 0.74, 0.8), 3.0)
	ink.draw_line(Vector2(-50, -92), Vector2(-72, -108), InkArt.INK, 6.0)
	ink.draw_line(Vector2(-36, -40), Vector2(-40, -18), InkArt.INK, 5.0)
	ink.draw_line(Vector2(-40, -20), Vector2(42, -20), InkArt.INK, 5.0)
	for x: float in [-38.0, 38.0]:
		ink.draw_circle(Vector2(x, -8), 9.0, InkArt.INK)
		ink.draw_circle(Vector2(x, -8), 4.0, Color(0.6, 0.62, 0.68))
	_litter(ink, rng, Vector2(74, 2), 3)


func _fence(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, _life: Array) -> void:
	var half: float = float(options.get("width", 400.0)) * 0.5
	var tall: float = options.get("height", 170.0)
	for i: int in int((half * 2.0 + tall) / 26.0):
		var from: float = -half + i * 26.0 - tall
		for mirror: float in [1.0, -1.0]:
			var a: Vector2 = Vector2(maxf(from, -half), -tall + maxf(-half - from, 0.0))
			var b: Vector2 = Vector2(minf(from + tall, half), minf(0.0, half - from - tall))
			if a.x >= b.x:
				continue
			ink.draw_line(Vector2(a.x * mirror, a.y), Vector2(b.x * mirror, b.y), Color(0.6, 0.64, 0.72, 0.45), 2.0)
	for i: int in 4:
		InkArt.box(ink, Rect2(-half + i * half * 2.0 / 3.0 - 5, -tall - 12, 10, tall + 14), Color(0.46, 0.49, 0.55), 3.0)
	ink.draw_line(Vector2(-half, -tall), Vector2(half, -tall), InkArt.INK, 8.0)
	ink.draw_line(Vector2(-half, -tall), Vector2(half, -tall), Color(0.56, 0.6, 0.66), 4.0)


## Police tape between two stands.
func _tape(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, _life: Array) -> void:
	var half: float = float(options.get("width", 340.0)) * 0.5
	for x: float in [-half, half]:
		InkArt.box(ink, Rect2(x - 4, -92, 8, 94), STEEL, 3.0)
		InkArt.box(ink, Rect2(x - 18, -4, 36, 7), STEEL, 3.0)
	for y: float in [-84.0, -48.0]:
		WallMarks.cable(ink, Vector2(-half, y), Vector2(half, y), 11.0, 18.0)
		var line: PackedVector2Array = []
		for i: int in 9:
			line.append(Vector2(lerpf(-half, half, i / 8.0), y + 44.0 * i / 8.0 * (1.0 - i / 8.0)))
		ink.draw_polyline(line, Color(0.96, 0.8, 0.2), 12.0)
	for i: int in int(half / 42.0):
		ink.draw_rect(Rect2(-half + 26 + i * 84, -80, 36, 5), InkArt.INK)


func _skid(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, _life: Array) -> void:
	var long: float = options.get("width", 620.0)
	for shift: float in [0.0, 34.0]:
		var line: PackedVector2Array = []
		for i: int in 11:
			var t: float = i / 10.0
			line.append(Vector2(-long * 0.5 + long * t, shift + sin(t * 2.6) * 34.0))
		ink.draw_polyline(line, Color(0.05, 0.04, 0.07, 0.5), 10.0)


func _glass(ink: InkBatch, rng: RandomNumberGenerator, _style: SceneryStyle, _options: Dictionary, _life: Array) -> void:
	for i: int in 22:
		var at: Vector2 = Vector2(rng.randf_range(-110, 110), rng.randf_range(-8, 12))
		ink.draw_colored_polygon(PackedVector2Array([at, at + Vector2(rng.randf_range(6, 16), -rng.randf_range(2, 7)), at + Vector2(rng.randf_range(2, 9), 6)]), Color(0.7, 0.84, 0.95, 0.7))


## Left behind in a hurry.
func _suitcases(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, _options: Dictionary, _life: Array) -> void:
	_shade(ink, 82)
	InkArt.box(ink, Rect2(-72, -62, 78, 62), Color(0.5, 0.31, 0.2), 4.5)
	for x: float in [-56.0, -16.0]:
		ink.draw_rect(Rect2(x, -60, 8, 58), Color(0.72, 0.52, 0.3))
	ink.draw_arc(Vector2(-33, -64), 12.0, PI, TAU, 8, InkArt.INK, 5.0)
	InkArt.box(ink, Rect2(14, -44, 62, 44), Color(0.26, 0.38, 0.44), 4.5)
	InkArt.shape(ink, PackedVector2Array([Vector2(14, -44), Vector2(2, -76), Vector2(62, -80), Vector2(76, -44)]), Color(0.32, 0.46, 0.52), 4.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(22, -44), Vector2(30, -56), Vector2(48, -50), Vector2(66, -58), Vector2(70, -42)]), Color(0.86, 0.8, 0.66), 3.0)
	# A child's bear.
	ink.draw_circle(Vector2(100, -13), 14.0, InkArt.INK)
	ink.draw_circle(Vector2(100, -13), 11.0, Color(0.62, 0.44, 0.28))
	ink.draw_circle(Vector2(100, -32), 12.0, InkArt.INK)
	ink.draw_circle(Vector2(100, -32), 9.0, Color(0.68, 0.49, 0.32))
	for x: float in [92.0, 108.0]:
		ink.draw_circle(Vector2(x, -42), 5.0, Color(0.5, 0.35, 0.23))


func _shrine(ink: InkBatch, rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, life: Array) -> void:
	InkArt.box(ink, Rect2(-30, -128, 60, 74), Color(0.75, 0.6, 0.32), 4.5)
	ink.draw_rect(Rect2(-22, -120, 44, 58), Color(0.42, 0.44, 0.5))
	ink.draw_circle(Vector2(0, -96), 13.0, Color(0.36, 0.24, 0.18))
	ink.draw_colored_polygon(PackedVector2Array([Vector2(-20, -62), Vector2(-14, -80), Vector2(14, -80), Vector2(20, -62)]), Color(0.3, 0.32, 0.4))
	InkArt.text(ink, Vector2(0, -138), options.get("words", ""), 18, Color(0.95, 0.9, 0.75), 4, 260.0)
	for i: int in 9:
		var at: Vector2 = Vector2(-96 + i * 24, -2 + (i % 2) * 8)
		var tall: float = rng.randf_range(14, 34)
		InkArt.box(ink, Rect2(at.x - 6, at.y - tall, 12, tall), Color(0.92, 0.88, 0.76), 2.5)
		life.append(["candle", at + Vector2(0, -tall - 7)])
	for i: int in 4:
		var stem: Vector2 = Vector2(-52 + i * 34, 8)
		ink.draw_line(stem, stem + Vector2(24, -13), Color(0.24, 0.42, 0.26), 4.0)
		ink.draw_circle(stem + Vector2(26, -15), 7.0, [Color(0.92, 0.85, 0.88), Color(0.95, 0.76, 0.3)][i % 2])


func _generator(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, _options: Dictionary, life: Array) -> void:
	_shade(ink, 92)
	InkArt.box(ink, Rect2(-84, -104, 168, 100), Color(0.74, 0.52, 0.18), 5.0)
	WallMarks.vent(ink, Rect2(-72, -90, 62, 66), Color(0.5, 0.36, 0.16))
	InkArt.box(ink, Rect2(8, -88, 58, 38), Color(0.14, 0.15, 0.18), 3.5)
	ink.draw_circle(Vector2(24, -69), 9.0, Color(0.86, 0.86, 0.8))
	life.append(["blink", Vector2(50, -68), Color(0.4, 1.0, 0.5)])
	ink.draw_polyline(PackedVector2Array([Vector2(60, -104), Vector2(60, -132), Vector2(76, -140)]), InkArt.INK, 11.0)
	life.append(["smoke", Vector2(80, -146), 0.5])
	WallMarks.cable(ink, Vector2(-84, -30), Vector2(-190, 6), 20.0, 5.0)


func _floodlight(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, _options: Dictionary, life: Array) -> void:
	for x: float in [-38.0, 0.0, 38.0]:
		ink.draw_line(Vector2(0, -120), Vector2(x, 0), InkArt.INK, 7.0)
	ink.draw_line(Vector2(0, -100), Vector2(0, -258), InkArt.INK, 9.0)
	for x: float in [-34.0, 34.0]:
		InkArt.box(ink, Rect2(x - 28, -290, 56, 40), Color(0.24, 0.25, 0.3), 4.5)
		ink.draw_rect(Rect2(x - 21, -283, 42, 26), Color(1.0, 0.97, 0.84))
	life.append(["flood", Vector2(0, -270), Color(1.0, 0.96, 0.8)])


func _scaffold(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, life: Array) -> void:
	var levels: int = options.get("floors", 3)
	for level: int in levels:
		var y: float = -level * 124.0
		for x: float in [-150.0, 0.0, 150.0]:
			ink.draw_line(Vector2(x, y), Vector2(x, y - 124), InkArt.INK, 9.0)
			ink.draw_line(Vector2(x, y), Vector2(x, y - 124), Color(0.6, 0.6, 0.62), 4.0)
		ink.draw_line(Vector2(-150, y), Vector2(0, y - 124), InkArt.INK, 5.0)
		ink.draw_line(Vector2(150, y), Vector2(0, y - 124), InkArt.INK, 5.0)
		InkArt.box(ink, Rect2(-164, y - 132, 328, 11), Color(0.58, 0.44, 0.28), 3.5)
	life.append(["sheet", Vector2(-150, -levels * 124.0 + 6.0), Vector2(150, 116), Color(0.3, 0.42, 0.42, 0.85)])


func _excavator(ink: InkBatch, rng: RandomNumberGenerator, _style: SceneryStyle, _options: Dictionary, _life: Array) -> void:
	_shade(ink, 200)
	var paint_: Color = Color(0.84, 0.6, 0.16)
	InkArt.shape(ink, InkArt.smooth(PackedVector2Array([Vector2(-150, -50), Vector2(130, -50), Vector2(150, -24), Vector2(130, 0), Vector2(-150, 0), Vector2(-170, -24)])), Color(0.14, 0.14, 0.18), 5.0)
	for i: int in 5:
		ink.draw_circle(Vector2(-122 + i * 56, -24), 14.0, Color(0.42, 0.43, 0.48))
	InkArt.shape(ink, PackedVector2Array([Vector2(-150, -58), Vector2(-150, -132), Vector2(-20, -140), Vector2(100, -120), Vector2(104, -58)]), paint_, 6.0)
	InkArt.box(ink, Rect2(-8, -226, 92, 100), paint_.darkened(0.12), 5.5)
	InkArt.box(ink, Rect2(4, -212, 68, 58), VehicleArt.GLASS, 4.5)
	for step: Array in [[30.0, InkArt.INK], [19.0, paint_]]:
		ink.draw_polyline(PackedVector2Array([Vector2(92, -120), Vector2(190, -262), Vector2(286, -196), Vector2(280, -84)]), step[1], step[0])
	InkArt.shape(ink, PackedVector2Array([Vector2(250, -88), Vector2(310, -88), Vector2(318, -36), Vector2(276, -18), Vector2(244, -48)]), Color(0.4, 0.4, 0.44), 5.0)
	WallMarks.streaks(ink, rng, Vector2(-140, -128), 220, 6, Color(0.36, 0.22, 0.12, 0.4))


## A hoarding on two legs, tall enough to stand over the roofs of cars.
func _billboard(ink: InkBatch, _rng: RandomNumberGenerator, style: SceneryStyle, options: Dictionary, life: Array) -> void:
	var size: Vector2 = Vector2(options.get("width", 430.0), options.get("height", 190.0))
	var foot: float = options.get("legs", 190.0)
	for x: float in [-size.x * 0.32, size.x * 0.32]:
		InkArt.box(ink, Rect2(x - 9, -foot, 18, foot + 2), STEEL, 4.0)
	ink.draw_line(Vector2(-size.x * 0.32, -20), Vector2(size.x * 0.32, -foot + 12), InkArt.INK, 6.0)
	var board: Rect2 = Rect2(-size.x * 0.5, -foot - size.y, size.x, size.y)
	var back: Color = Color(options.get("color", "3a1a34"))
	InkArt.box(ink, board.grow(9.0), Color(0.3, 0.3, 0.36), 5.0)
	InkArt.box(ink, board, back, 4.0)
	ink.draw_colored_polygon(PackedVector2Array([board.position + Vector2(size.x * 0.55, 0), board.position + Vector2(size.x, 0), board.end, board.position + Vector2(size.x * 0.3, size.y)]), back.lightened(0.14))
	var words: PackedStringArray = String(options.get("words", "THE CITY|LOVES YOU")).split("|")
	var tint: Color = Color(options.get("ink", "ffcf6a"))
	for i: int in words.size():
		InkArt.text(ink, Vector2(0, board.get_center().y + 18 + (i - (words.size() - 1) * 0.5) * 60), words[i], int(clampf(size.x / maxf(words[i].length(), 5) * 1.45, 24, 62)), tint, 6, size.x)
	for i: int in 3:
		var lamp: Vector2 = Vector2(lerpf(board.position.x + 50, board.end.x - 50, i * 0.5), board.end.y + 14)
		InkArt.shape(ink, PackedVector2Array([lamp + Vector2(-13, 6), lamp + Vector2(-7, -7), lamp + Vector2(7, -7), lamp + Vector2(13, 6)]), STEEL, 3.0)
	life.append(["flood", Vector2(0, board.get_center().y), Color(tint, 0.35)])
	if options.get("torn", false):
		InkArt.shape(ink, PackedVector2Array([Vector2(board.end.x, board.position.y), Vector2(board.end.x - 120, board.position.y), Vector2(board.end.x - 92, board.position.y + 60), Vector2(board.end.x - 40, board.position.y + 96), Vector2(board.end.x, board.position.y + 74)]), Color(0.55, 0.5, 0.42), 4.0)
	if style.decay > 0.6:
		WallMarks.streaks(ink, RandomNumberGenerator.new(), Vector2(board.position.x + 12, board.position.y + 8), size.x - 40, 6, Color(InkArt.INK, 0.25))


## The outline of somebody who fell here.
func _chalk(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, _options: Dictionary, _life: Array) -> void:
	ink.draw_polyline(InkArt.smooth(PackedVector2Array([
		Vector2(-104, -4), Vector2(-88, -15), Vector2(-70, -6), Vector2(-40, -11), Vector2(-24, -26), Vector2(-8, -14), Vector2(40, -9), Vector2(98, -17), Vector2(100, -8), Vector2(44, 2),
		Vector2(96, 11), Vector2(88, 17), Vector2(24, 7), Vector2(-30, 7), Vector2(-54, 20), Vector2(-62, 12), Vector2(-46, 4), Vector2(-72, 4), Vector2(-90, 9),
	])), Color(0.95, 0.95, 0.92, 0.7), 4.5)
	for i: int in 3:
		var at: Vector2 = Vector2(-130 + i * 130, 26)
		InkArt.shape(ink, PackedVector2Array([at, at + Vector2(20, 0), at + Vector2(14, -20), at + Vector2(6, -20)]), Color(0.95, 0.78, 0.2), 3.0)


## A watching eye on a wall bracket. `at` is the bracket.
func _camera(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, _options: Dictionary, life: Array) -> void:
	ink.draw_line(Vector2.ZERO, Vector2(0, 22), InkArt.INK, 8.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(-34, 14), Vector2(24, 24), Vector2(20, 48), Vector2(-38, 38)]), Color(0.62, 0.65, 0.7), 4.0)
	ink.draw_circle(Vector2(26, 36), 9.0, InkArt.INK)
	life.append(["blink", Vector2(-26, 34), Color(1.0, 0.2, 0.18)])


func _vending(ink: InkBatch, rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, life: Array) -> void:
	_shade(ink, 62)
	var color: Color = Color(options.get("color", "b03a34"))
	InkArt.box(ink, Rect2(-54, -204, 108, 206), color, 5.0)
	InkArt.box(ink, Rect2(-45, -172, 66, 118), Color(0.84, 0.93, 0.96), 4.0)
	for row: int in 4:
		for i: int in 4:
			ink.draw_rect(Rect2(-40 + i * 15, -166 + row * 28, 9, 19), Color.from_hsv(rng.randf(), 0.6, 0.75))
		ink.draw_line(Vector2(-43, -144 + row * 28), Vector2(19, -144 + row * 28), Color(InkArt.INK, 0.6), 3.0)
	InkArt.box(ink, Rect2(28, -152, 18, 44), Color(0.2, 0.2, 0.25), 3.0)
	InkArt.box(ink, Rect2(-41, -42, 62, 24), Color(0.12, 0.12, 0.16), 3.5)
	InkArt.text(ink, Vector2(0, -181), options.get("words", "COLA"), 21, Color(1.0, 0.95, 0.85), 0, 100.0)
	life.append(["lamp", Vector2(-12, -112), Color(0.8, 0.95, 1.0), true])


func _bicycle(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, _options: Dictionary, _life: Array) -> void:
	for x: float in [-46.0, 46.0]:
		ink.draw_arc(Vector2(x, -32), 30.0, 0.0, TAU, 22, InkArt.INK, 6.0)
		for i: int in 4:
			ink.draw_line(Vector2(x, -32) + Vector2.from_angle(i * PI * 0.25) * 28.0, Vector2(x, -32) - Vector2.from_angle(i * PI * 0.25) * 28.0, Color(0.6, 0.62, 0.68, 0.7), 1.5)
	for line: Array in [[Vector2(-46, -32), Vector2(-18, -76)], [Vector2(-18, -76), Vector2(30, -78)], [Vector2(30, -78), Vector2(0, -30)], [Vector2(0, -30), Vector2(-46, -32)], [Vector2(-18, -84), Vector2(0, -30)], [Vector2(46, -32), Vector2(28, -96)]]:
		ink.draw_line(line[0], line[1], InkArt.INK, 8.0)
		ink.draw_line(line[0], line[1], Color(0.7, 0.32, 0.24), 4.0)
	ink.draw_line(Vector2(-30, -86), Vector2(-6, -86), InkArt.INK, 8.0)
	ink.draw_line(Vector2(28, -96), Vector2(14, -102), InkArt.INK, 6.0)


## An oil drum with a fire in it, where people keep warm.
func _drum_fire(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, _options: Dictionary, life: Array) -> void:
	_shade(ink, 44)
	InkArt.box(ink, Rect2(-34, -88, 68, 90), Color(0.38, 0.24, 0.19), 5.0)
	ink.draw_rect(Rect2(-32, -84, 15, 84), Color(InkArt.INK, 0.35))
	for y: float in [-62.0, -30.0]:
		ink.draw_line(Vector2(-34, y), Vector2(34, y), InkArt.INK, 5.0)
	for i: int in 4:
		ink.draw_circle(Vector2(-12 + i * 11, -46 + (i % 2) * 12), 4.0, Color(1.0, 0.6, 0.2))
	life.append(["fire", Vector2(0, -88), 1.0])


func _cable_reel(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, _options: Dictionary, _life: Array) -> void:
	_shade(ink, 66)
	ink.draw_circle(Vector2(0, -58), 60.0, InkArt.INK)
	ink.draw_circle(Vector2(0, -58), 54.0, Color(0.54, 0.4, 0.27))
	for i: int in 8:
		ink.draw_line(Vector2(0, -58), Vector2(0, -58) + Vector2.from_angle(TAU * i / 8.0) * 52.0, Color(InkArt.INK, 0.35), 3.0)
	ink.draw_circle(Vector2(0, -58), 26.0, Color(0.18, 0.18, 0.24))
	ink.draw_circle(Vector2(0, -58), 9.0, Color(0.6, 0.62, 0.68))


func _planter(ink: InkBatch, rng: RandomNumberGenerator, _style: SceneryStyle, _options: Dictionary, _life: Array) -> void:
	_shade(ink, 84)
	for i: int in 12:
		var from: Vector2 = Vector2(-62 + i * 11, -46)
		ink.draw_line(from, from + Vector2(rng.randf_range(-24, 24), -rng.randf_range(34, 76)), Color(0.2, 0.36, 0.26).lightened(rng.randf() * 0.12), 8.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(-80, -50), Vector2(80, -50), Vector2(68, 0), Vector2(-68, 0)]), Color(0.5, 0.48, 0.48), 5.0)
	InkArt.box(ink, Rect2(-86, -56, 172, 13), Color(0.6, 0.58, 0.57), 4.0)


func _clothes_rack(ink: InkBatch, rng: RandomNumberGenerator, _style: SceneryStyle, _options: Dictionary, _life: Array) -> void:
	_shade(ink, 96)
	for x: float in [-88.0, 88.0]:
		ink.draw_line(Vector2(x, 0), Vector2(x, -158), InkArt.INK, 7.0)
	ink.draw_line(Vector2(-92, -158), Vector2(92, -158), InkArt.INK, 7.0)
	for i: int in 7:
		var x: float = -72.0 + i * 24.0
		var tone: Color = Color.from_hsv(rng.randf(), 0.42, rng.randf_range(0.35, 0.65))
		InkArt.shape(ink, PackedVector2Array([Vector2(x - 6, -148), Vector2(x + 6, -148), Vector2(x + 16, -130), Vector2(x + 15, -62), Vector2(x - 15, -58), Vector2(x - 16, -130)]), tone, 3.5)


func _blood_trail(ink: InkBatch, rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, _life: Array) -> void:
	if not SettingsManager.get_value(&"blood"):
		return
	var long: float = options.get("width", 400.0)
	for i: int in int(long / 26.0):
		var at: Vector2 = Vector2(-long * 0.5 + i * 26.0 + rng.randf_range(-8, 8), rng.randf_range(-7, 7))
		ink.draw_colored_polygon(FigureArt._oval(at, Vector2(rng.randf_range(4, 17), rng.randf_range(2, 5))), Color(0.3, 0.04, 0.07, 0.72))


func _papers(ink: InkBatch, rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, _life: Array) -> void:
	_litter(ink, rng, Vector2.ZERO, int(options.get("count", 9)))


static func _litter(ink: InkBatch, rng: RandomNumberGenerator, at: Vector2, count: int) -> void:
	for i: int in count:
		var spot: Vector2 = at + Vector2(rng.randf_range(-24, 24) * count * 0.6, rng.randf_range(-8, 12))
		var tone: Color = [Color(0.82, 0.8, 0.72), Color(0.6, 0.34, 0.26), Color(0.48, 0.58, 0.6), Color(0.72, 0.62, 0.42)][rng.randi() % 4]
		InkArt.shape(ink, PackedVector2Array([spot, spot + Vector2(rng.randf_range(11, 22), -rng.randf_range(2, 9)), spot + Vector2(rng.randf_range(17, 26), rng.randf_range(2, 7)), spot + Vector2(5, 9)]), tone, 2.0)


func _ladder(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, _life: Array) -> void:
	var tall: float = options.get("height", 260.0)
	for shift: float in [0.0, 38.0]:
		ink.draw_line(Vector2(shift, 0), Vector2(shift + 34, -tall), InkArt.INK, 9.0)
		ink.draw_line(Vector2(shift, 0), Vector2(shift + 34, -tall), Color(0.74, 0.62, 0.34), 5.0)
	for i: int in int(tall / 30.0):
		var t: float = (i + 0.6) * 30.0 / tall
		ink.draw_line(Vector2(34 * t, -tall * t), Vector2(38 + 34 * t, -tall * t), InkArt.INK, 6.0)


func _sandbags(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, _options: Dictionary, _life: Array) -> void:
	_shade(ink, 116)
	for row: int in 3:
		for i: int in 4 - row:
			InkArt.shape(ink, InkArt.smooth(PackedVector2Array([
				Vector2(-110 + i * 56 + row * 28, -26 - row * 24), Vector2(-60 + i * 56 + row * 28, -27 - row * 24), Vector2(-56 + i * 56 + row * 28, -3 - row * 24), Vector2(-112 + i * 56 + row * 28, -2 - row * 24),
			])), Color(0.5, 0.45, 0.34).darkened(0.08 * ((i + row) % 3)), 3.5)


## A small table with two chairs, as outside a café.
func _table_set(ink: InkBatch, _rng: RandomNumberGenerator, _style: SceneryStyle, options: Dictionary, _life: Array) -> void:
	_shade(ink, 92)
	for x: float in [-70.0, 70.0]:
		var way: float = signf(x)
		if options.get("fallen", false) and way > 0.0:
			InkArt.box(ink, Rect2(48, -22, 64, 9), Color(0.46, 0.22, 0.2), 3.5)
			ink.draw_line(Vector2(104, -18), Vector2(116, -52), InkArt.INK, 7.0)
			continue
		InkArt.box(ink, Rect2(x - 22, -46, 44, 9), Color(0.46, 0.22, 0.2), 3.5)
		ink.draw_line(Vector2(x + 18 * way, -42), Vector2(x + 25 * way, -100), InkArt.INK, 7.0)
		for leg: float in [-16.0, 16.0]:
			ink.draw_line(Vector2(x + leg, -38), Vector2(x + leg * 1.2, 0), InkArt.INK, 5.0)
	ink.draw_line(Vector2(0, 0), Vector2(0, -66), InkArt.INK, 9.0)
	InkArt.shape(ink, FigureArt._oval(Vector2(0, -70), Vector2(48, 10)), Color(0.72, 0.68, 0.62), 4.0)
	InkArt.box(ink, Rect2(-9, -92, 11, 18), Color(0.4, 0.58, 0.42), 2.5)

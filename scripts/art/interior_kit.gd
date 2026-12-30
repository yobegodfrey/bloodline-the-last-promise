class_name InteriorKit
extends RefCounted
## Furniture and machines for rooms. Every piece stands on `at`. Pieces for walls and ceilings give `y` in their options.

const KINDS: PackedStringArray = [
	"shelf", "conveyor", "monitors", "chandelier", "statue", "piano", "roulette", "slots", "bar", "workbench", "car_lift", "gun_rack", "bunk", "sink", "cooler", "case_board",
	"painting", "window", "wall_fan", "speakers", "punch_bag", "trophies", "servers", "safe", "gold", "sofa", "bookcase", "fireplace", "dining", "toys", "drawings", "map_table",
	"big_screen", "ladle", "press", "control_desk", "gurney", "chair", "curtain", "rope_posts", "clock", "banner", "hook", "hanging_lamp", "gears", "meat", "scales", "flag",
]
const WOOD: Color = Color(0.4, 0.26, 0.18)
const STEEL: Color = Color(0.38, 0.41, 0.47)
const GOLD: Color = Color(0.85, 0.66, 0.3)


static func paint(ink: InkBatch, at: Vector2, kind: String, seed_: int, options: Dictionary = {}, life: Array = []) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_ * 463 + 11
	var scale: float = options.get("scale", 1.0)
	var place: Transform2D = Transform2D(0.0, Vector2(-scale if options.get("flip", false) else scale, scale), 0.0, at)
	ink.draw_set_transform_matrix(place)
	var moving: Array = []
	InteriorKit.new().call("_" + kind, ink, rng, options, moving)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)
	for entry: Array in moving:
		if entry[1] is Rect2:
			var box: Rect2 = entry[1]
			entry[1] = Rect2(place * box.position, box.size * scale).abs() if place.x.x > 0.0 else Rect2(place * Vector2(box.end.x, box.position.y), box.size * scale)
		else:
			entry[1] = place * (entry[1] as Vector2)
		life.append(entry)


static func _shade(ink: InkBatch, half: float) -> void:
	StreetKit._shade(ink, half)


func _shelf(ink: InkBatch, rng: RandomNumberGenerator, options: Dictionary, _life: Array) -> void:
	var half: float = float(options.get("width", 340.0)) * 0.5
	var rows: int = options.get("rows", 4)
	for row: int in rows:
		var y: float = -8.0 - row * 106.0
		var x: float = -half + 12.0
		while x < half - 60.0:
			var size: Vector2 = Vector2(rng.randf_range(40, 92), rng.randf_range(34, 84))
			if rng.randf() < 0.82:
				var tone: Color = [Color(0.6, 0.45, 0.3), Color(0.5, 0.36, 0.25), Color(0.3, 0.4, 0.46), Color(0.55, 0.3, 0.24)][rng.randi() % 4]
				size.x = minf(size.x, half - 12.0 - x)
				InkArt.box(ink, Rect2(x, y - size.y, size.x, size.y), tone, 3.5)
				ink.draw_rect(Rect2(x + size.x * 0.4, y - size.y, size.x * 0.18, size.y), tone.lightened(0.18))
				if rng.randf() < 0.4:
					ink.draw_rect(Rect2(x + 6, y - size.y + 7, 18, 12), Color(0.92, 0.9, 0.84))
			x += size.x + rng.randf_range(3, 16)
		InkArt.box(ink, Rect2(-half, y, half * 2.0, 13), Color(0.8, 0.45, 0.16), 3.5)
	for x: float in [-half, half]:
		InkArt.box(ink, Rect2(x - 8, -rows * 106.0 - 12, 16, rows * 106.0 + 14), Color(0.24, 0.34, 0.52), 3.5)


func _conveyor(ink: InkBatch, rng: RandomNumberGenerator, options: Dictionary, life: Array) -> void:
	var half: float = float(options.get("width", 520.0)) * 0.5
	for i: int in 4:
		InkArt.box(ink, Rect2(-half + 20 + i * (half * 2.0 - 56) / 3.0, -70, 16, 72), STEEL.darkened(0.2), 3.5)
	for i: int in 4:
		var size: Vector2 = Vector2(rng.randf_range(46, 76), rng.randf_range(34, 62))
		InkArt.box(ink, Rect2(-half + 50 + i * half * 0.48, -104 - size.y, size.x, size.y), Color(0.6, 0.45, 0.3).darkened(0.1 * (i % 2)), 4.0)
	InkArt.box(ink, Rect2(-half, -106, half * 2.0, 38), Color(0.16, 0.16, 0.2), 5.0)
	for i: int in int(half * 2.0 / 38.0):
		life.append(["gear", Vector2(-half + 22 + i * 38, -87), 11.0, 3.0, STEEL])


func _monitors(ink: InkBatch, rng: RandomNumberGenerator, options: Dictionary, life: Array) -> void:
	_shade(ink, 170)
	var glow: Color = Color(options.get("color", "6fe3b0"))
	InkArt.box(ink, Rect2(-160, -78, 320, 80), Color(0.26, 0.29, 0.33), 5.0)
	InkArt.box(ink, Rect2(-172, -90, 344, 15), Color(0.36, 0.4, 0.44), 4.0)
	for i: int in 6:
		var at: Vector2 = Vector2(-150 + (i % 3) * 102, -176 - int(i / 3.0) * 82)
		InkArt.box(ink, Rect2(at, Vector2(94, 74)), Color(0.13, 0.14, 0.18), 4.5)
		if rng.randf() < 0.86:
			life.append(["screen", Rect2(at + Vector2(8, 8), Vector2(78, 54)), glow if i % 4 != 1 else Color(1.0, 0.62, 0.3)])
	for i: int in 9:
		ink.draw_rect(Rect2(-140 + i * 32, -99, 18, 6), Color(0.6, 0.62, 0.66))
	InkArt.box(ink, Rect2(36, -112, 18, 22), Color(0.86, 0.84, 0.78), 3.0)


## Hangs from `at`.
func _chandelier(ink: InkBatch, _rng: RandomNumberGenerator, _options: Dictionary, life: Array) -> void:
	ink.draw_line(Vector2(0, -500), Vector2.ZERO, InkArt.INK, 6.0)
	for ring: Array in [[118.0, 46.0], [76.0, 8.0]]:
		InkArt.shape(ink, FigureArt._oval(Vector2(0, ring[1]), Vector2(ring[0], 13)), GOLD, 4.5)
		for i: int in 7:
			var x: float = lerpf(-ring[0], ring[0], i / 6.0)
			ink.draw_line(Vector2(x, ring[1] - 4), Vector2(x, ring[1] - 24), Color(0.95, 0.93, 0.86), 6.0)
			ink.draw_circle(Vector2(x, ring[1] - 30), 6.0, Color(1.0, 0.95, 0.75))
			InkArt.shape(ink, PackedVector2Array([Vector2(x - 5, ring[1] + 12), Vector2(x + 5, ring[1] + 12), Vector2(x, ring[1] + 34)]), Color(0.85, 0.93, 1.0, 0.85), 2.0)
	ink.draw_line(Vector2(0, 0), Vector2(-100, 42), GOLD, 4.0)
	ink.draw_line(Vector2(0, 0), Vector2(100, 42), GOLD, 4.0)
	life.append(["flood", Vector2(0, 26), Color(1.0, 0.86, 0.55, 0.7)])


func _statue(ink: InkBatch, _rng: RandomNumberGenerator, options: Dictionary, _life: Array) -> void:
	_shade(ink, 66)
	var stone: Color = Color(options.get("color", "b9b2aa"))
	InkArt.box(ink, Rect2(-54, -66, 108, 68), stone.darkened(0.25), 5.0)
	InkArt.box(ink, Rect2(-62, -76, 124, 14), stone.darkened(0.12), 4.0)
	InkArt.shape(ink, InkArt.smooth(PackedVector2Array([Vector2(-32, -76), Vector2(-26, -150), Vector2(-36, -196), Vector2(-16, -220), Vector2(16, -220), Vector2(34, -198), Vector2(24, -150), Vector2(32, -76)])), stone, 5.0)
	ink.draw_circle(Vector2(0, -240), 23.0, InkArt.INK)
	ink.draw_circle(Vector2(0, -240), 18.5, stone.lightened(0.06))
	# Arms folded over a sword held point down.
	for side: float in [-1.0, 1.0]:
		for step: Array in [[22.0, InkArt.INK], [14.0, stone.darkened(0.1)]]:
			ink.draw_polyline(PackedVector2Array([Vector2(30 * side, -200), Vector2(38 * side, -160), Vector2(6 * side, -164)]), step[1], step[0])
	InkArt.shape(ink, PackedVector2Array([Vector2(-20, -252), Vector2(-16, -266), Vector2(14, -268), Vector2(21, -250), Vector2(8, -256)]), stone.darkened(0.2), 3.0)
	ink.draw_line(Vector2(4, -178), Vector2(4, -80), InkArt.INK, 12.0)
	ink.draw_line(Vector2(4, -178), Vector2(4, -82), stone.lightened(0.18), 6.0)
	ink.draw_line(Vector2(-16, -170), Vector2(24, -170), InkArt.INK, 8.0)
	for i: int in 3:
		ink.draw_line(Vector2(-18 + i * 16, -142), Vector2(-22 + i * 18, -84), Color(InkArt.INK, 0.3), 4.0)


func _piano(ink: InkBatch, _rng: RandomNumberGenerator, _options: Dictionary, _life: Array) -> void:
	_shade(ink, 130)
	var black: Color = Color(0.1, 0.09, 0.13)
	for x: float in [-104.0, 92.0]:
		InkArt.box(ink, Rect2(x, -66, 13, 68), black, 3.5)
	InkArt.shape(ink, PackedVector2Array([Vector2(-122, -104), Vector2(118, -104), Vector2(126, -64), Vector2(-126, -64)]), black, 5.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(-106, -106), Vector2(-30, -214), Vector2(116, -196), Vector2(112, -106)]), Color(0.16, 0.14, 0.2), 5.0)
	ink.draw_line(Vector2(20, -106), Vector2(40, -196), Color(0.6, 0.5, 0.3), 4.0)
	ink.draw_rect(Rect2(-120, -88, 62, 11), Color(0.94, 0.93, 0.88))
	for i: int in 6:
		ink.draw_rect(Rect2(-114 + i * 10, -88, 5, 7), InkArt.INK)
	InkArt.box(ink, Rect2(-196, -44, 58, 13), Color(0.42, 0.14, 0.18), 4.0)
	for x: float in [-188.0, -154.0]:
		ink.draw_line(Vector2(x, -32), Vector2(x, 0), InkArt.INK, 6.0)


func _roulette(ink: InkBatch, _rng: RandomNumberGenerator, _options: Dictionary, life: Array) -> void:
	_shade(ink, 180)
	InkArt.box(ink, Rect2(-26, -66, 52, 68), WOOD, 5.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(-176, -96), Vector2(176, -96), Vector2(160, -58), Vector2(-160, -58)]), WOOD.lightened(0.08), 5.0)
	ink.draw_rect(Rect2(-164, -94, 328, 9), Color(0.12, 0.44, 0.3))
	for i: int in 9:
		ink.draw_rect(Rect2(-20 + i * 19, -92, 14, 6), Color(0.8, 0.16, 0.18) if i % 2 == 0 else InkArt.INK)
	InkArt.shape(ink, FigureArt._oval(Vector2(-98, -106), Vector2(58, 15)), GOLD.darkened(0.2), 4.0)
	life.append(["gear", Vector2(-98, -128), 13.0, 2.0, GOLD])
	for i: int in 4:
		for k: int in 2 + i % 3:
			InkArt.shape(ink, FigureArt._oval(Vector2(40 + i * 26, -100 - k * 6), Vector2(10, 4)), [Color(0.85, 0.2, 0.2), Color(0.9, 0.88, 0.82), Color(0.25, 0.4, 0.75), GOLD][i], 2.0)


func _slots(ink: InkBatch, rng: RandomNumberGenerator, options: Dictionary, life: Array) -> void:
	var count: int = options.get("count", 3)
	_shade(ink, count * 54.0)
	for i: int in count:
		var x: float = (i - (count - 1) * 0.5) * 102.0
		var color: Color = [Color(0.68, 0.18, 0.24), Color(0.28, 0.24, 0.56), Color(0.18, 0.46, 0.44), Color(0.7, 0.46, 0.16)][(i + rng.randi()) % 4]
		InkArt.shape(ink, PackedVector2Array([Vector2(x - 44, 2), Vector2(x - 44, -206), Vector2(x - 30, -238), Vector2(x + 30, -238), Vector2(x + 44, -206), Vector2(x + 44, 2)]), color, 5.0)
		ink.draw_rect(Rect2(x - 42, -90, 84, 9), GOLD)
		InkArt.box(ink, Rect2(x - 34, -188, 68, 56), Color(0.95, 0.94, 0.88), 4.0)
		for k: int in 3:
			life.append(["reel", Vector2(x - 21 + k * 21, -160), rng.randi() % 9 + k])
			if k < 2:
				ink.draw_line(Vector2(x - 11 + k * 21, -186), Vector2(x - 11 + k * 21, -134), InkArt.INK, 2.5)
		life.append(["blink", Vector2(x, -220), Color(1.0, 0.86, 0.35)])
		ink.draw_line(Vector2(x + 46, -148), Vector2(x + 56, -190), InkArt.INK, 6.0)
		ink.draw_circle(Vector2(x + 56, -192), 8.0, Color(0.85, 0.2, 0.2))
		InkArt.box(ink, Rect2(x - 28, -66, 56, 22), Color(0.14, 0.13, 0.17), 3.5)


func _bar(ink: InkBatch, rng: RandomNumberGenerator, options: Dictionary, life: Array) -> void:
	var half: float = float(options.get("width", 440.0)) * 0.5
	InkArt.box(ink, Rect2(-half + 20, -330, half * 2.0 - 40, 190), Color(0.14, 0.1, 0.16), 5.0)
	for row: int in 2:
		var y: float = -160.0 - row * 82.0
		for i: int in int((half * 2.0 - 60) / 21.0):
			var tone: Color = [Color(0.36, 0.62, 0.4), Color(0.72, 0.42, 0.2), Color(0.5, 0.6, 0.74), Color(0.7, 0.26, 0.28), Color(0.86, 0.72, 0.36)][rng.randi() % 5]
			var tall: float = rng.randf_range(26, 46)
			var x: float = -half + 34 + i * 21
			ink.draw_rect(Rect2(x, y - tall, 13, tall), tone.darkened(0.15))
			ink.draw_rect(Rect2(x + 4, y - tall - 11, 5, 12), tone)
			ink.draw_rect(Rect2(x + 2, y - tall, 3, tall), Color(1, 1, 1, 0.3))
		InkArt.box(ink, Rect2(-half + 24, y, half * 2.0 - 48, 9), WOOD.lightened(0.12), 3.0)
	life.append(["neon", Rect2(-half + 20, -330, half * 2.0 - 40, 190), Color(options.get("color", "ff6a88")), false])
	InkArt.box(ink, Rect2(-half, -104, half * 2.0, 106), WOOD, 5.5)
	for i: int in int(half * 2.0 / 86.0):
		InkArt.box(ink, Rect2(-half + 16 + i * 86, -82, 64, 66), WOOD.lightened(0.08), 3.5)
	InkArt.box(ink, Rect2(-half - 10, -118, half * 2.0 + 20, 18), WOOD.lightened(0.22), 4.5)
	for i: int in 3:
		var x: float = -half * 0.6 + i * half * 0.6
		ink.draw_line(Vector2(x, 10), Vector2(x, -54), InkArt.INK, 7.0)
		InkArt.shape(ink, FigureArt._oval(Vector2(x, -58), Vector2(24, 8)), Color(0.6, 0.16, 0.2), 3.5)


func _workbench(ink: InkBatch, rng: RandomNumberGenerator, _options: Dictionary, _life: Array) -> void:
	_shade(ink, 150)
	InkArt.box(ink, Rect2(-140, -292, 280, 150), Color(0.34, 0.25, 0.19), 4.5)
	for i: int in 8:
		var x: float = -118.0 + i * 33.0
		var tall: float = rng.randf_range(44, 96)
		match i % 4:
			0:
				ink.draw_line(Vector2(x, -276), Vector2(x, -276 + tall), InkArt.INK, 11.0)
				ink.draw_line(Vector2(x, -276), Vector2(x, -278 + tall), Color(0.74, 0.76, 0.82), 6.0)
				ink.draw_arc(Vector2(x, -278 + tall), 10.0, 0.6, 5.6, 10, InkArt.INK, 7.0)
			1:
				ink.draw_line(Vector2(x, -276), Vector2(x, -276 + tall), InkArt.INK, 10.0)
				InkArt.box(ink, Rect2(x - 14, -282, 28, 16), Color(0.6, 0.62, 0.68), 3.0)
			2:
				InkArt.shape(ink, PackedVector2Array([Vector2(x - 8, -280), Vector2(x + 10, -280), Vector2(x + 4, -280 + tall), Vector2(x - 4, -280 + tall)]), Color(0.7, 0.72, 0.78), 3.0)
			3:
				ink.draw_line(Vector2(x, -276), Vector2(x, -256 + tall * 0.4), Color(0.86, 0.42, 0.2), 11.0)
				ink.draw_line(Vector2(x, -256 + tall * 0.4), Vector2(x, -276 + tall), InkArt.INK, 5.0)
	InkArt.box(ink, Rect2(-148, -96, 296, 17), WOOD.lightened(0.2), 4.5)
	for x: float in [-136.0, 120.0]:
		InkArt.box(ink, Rect2(x, -80, 16, 82), WOOD, 3.5)
	InkArt.box(ink, Rect2(-104, -78, 88, 78), Color(0.64, 0.2, 0.16), 4.5)
	for i: int in 3:
		ink.draw_line(Vector2(-94, -58 + i * 22), Vector2(-26, -58 + i * 22), InkArt.INK, 3.5)
	InkArt.box(ink, Rect2(40, -122, 54, 27), Color(0.36, 0.42, 0.5), 4.0)
	ink.draw_line(Vector2(30, -109), Vector2(106, -109), InkArt.INK, 5.0)


## A car high on its posts. Whoever left it was called away.
func _car_lift(ink: InkBatch, _rng: RandomNumberGenerator, options: Dictionary, _life: Array) -> void:
	for x: float in [-252.0, 252.0]:
		InkArt.box(ink, Rect2(x - 15, -330, 30, 332), Color(0.82, 0.6, 0.18), 5.0)
		for i: int in 5:
			ink.draw_line(Vector2(x - 11, -300 + i * 62), Vector2(x + 11, -284 + i * 62), InkArt.INK, 6.0)
	var place: Transform2D = ink._place
	InkArt.box(ink, Rect2(-246, -168, 492, 15), STEEL, 4.0)
	VehicleArt.paint(ink, place * Transform2D(0.0, Vector2(0, -166)), options.get("car", "car"), int(options.get("seed", 3)), {"color": options.get("color", "3b5c4a"), "dirt": 0.3})


func _gun_rack(ink: InkBatch, _rng: RandomNumberGenerator, _options: Dictionary, _life: Array) -> void:
	_shade(ink, 116)
	InkArt.box(ink, Rect2(-110, -230, 220, 232), Color(0.24, 0.28, 0.26), 5.0)
	for i: int in 6:
		var x: float = -88.0 + i * 35.0
		if i == 4:
			continue
		ink.draw_line(Vector2(x, -40), Vector2(x, -206), InkArt.INK, 9.0)
		ink.draw_line(Vector2(x, -40), Vector2(x, -108), WOOD, 11.0)
		InkArt.box(ink, Rect2(x - 6, -136, 19, 30), Color(0.16, 0.16, 0.2), 3.0)
	for y: float in [-172.0, -62.0]:
		InkArt.box(ink, Rect2(-110, y, 220, 10), Color(0.34, 0.38, 0.35), 3.0)


func _bunk(ink: InkBatch, rng: RandomNumberGenerator, _options: Dictionary, _life: Array) -> void:
	_shade(ink, 142)
	for x: float in [-134.0, 122.0]:
		InkArt.box(ink, Rect2(x, -206, 12, 208), STEEL, 3.5)
	for y: float in [-52.0, -152.0]:
		InkArt.box(ink, Rect2(-128, y, 256, 24), Color(0.62, 0.62, 0.58), 4.0)
		InkArt.shape(ink, InkArt.smooth(PackedVector2Array([Vector2(-60, y), Vector2(-20, y - 15 - rng.randf() * 9), Vector2(66, y - 11), Vector2(124, y)])), Color(0.34, 0.38, 0.32), 3.5)
		InkArt.box(ink, Rect2(-124, y - 15, 52, 17), Color(0.82, 0.82, 0.8), 3.5)


func _sink(ink: InkBatch, _rng: RandomNumberGenerator, _options: Dictionary, life: Array) -> void:
	InkArt.box(ink, Rect2(-44, -196, 88, 66), Color(0.55, 0.66, 0.72), 4.5)
	ink.draw_line(Vector2(-24, -140), Vector2(10, -190), Color(1, 1, 1, 0.35), 8.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(-50, -92), Vector2(50, -92), Vector2(34, -54), Vector2(-34, -54)]), Color(0.84, 0.84, 0.82), 4.5)
	ink.draw_line(Vector2(0, -92), Vector2(0, -112), InkArt.INK, 7.0)
	ink.draw_line(Vector2(0, -112), Vector2(18, -112), InkArt.INK, 7.0)
	ink.draw_line(Vector2(0, -54), Vector2(0, 0), STEEL, 9.0)
	life.append(["drip", Vector2(18, -108), 24.0])


func _cooler(ink: InkBatch, _rng: RandomNumberGenerator, _options: Dictionary, _life: Array) -> void:
	_shade(ink, 40)
	InkArt.box(ink, Rect2(-32, -112, 64, 114), Color(0.82, 0.83, 0.82), 4.5)
	InkArt.shape(ink, InkArt.smooth(PackedVector2Array([Vector2(-26, -112), Vector2(-28, -174), Vector2(-10, -186), Vector2(10, -186), Vector2(28, -174), Vector2(26, -112)])), Color(0.5, 0.72, 0.86, 0.85), 4.0)
	ink.draw_rect(Rect2(-18, -98, 36, 24), Color(0.4, 0.42, 0.46))


## Photographs, a map, and thread from one to the next. In the middle, a yellow coat.
func _case_board(ink: InkBatch, rng: RandomNumberGenerator, options: Dictionary, _life: Array) -> void:
	var size: Vector2 = Vector2(options.get("width", 330.0), 190.0)
	InkArt.box(ink, Rect2(-size * 0.5, size), Color(0.62, 0.48, 0.34), 7.0)
	InkArt.box(ink, Rect2(-size.x * 0.44, -64, size.x * 0.34, 96), Color(0.78, 0.8, 0.7), 3.0)
	for i: int in 3:
		ink.draw_line(Vector2(-size.x * 0.42, -44 + i * 30), Vector2(-size.x * 0.12, -56 + i * 34), Color(0.42, 0.56, 0.6), 3.0)
	var spots: PackedVector2Array = []
	for i: int in 6:
		var at: Vector2 = Vector2(size.x * (-0.02 + 0.15 * (i % 3)), -46 + int(i / 3.0) * 84 + rng.randf_range(-9, 9))
		spots.append(at)
		InkArt.box(ink, Rect2(at - Vector2(19, 24), Vector2(38, 48)), Color(0.93, 0.92, 0.88), 3.0)
		ink.draw_circle(at - Vector2(0, 6), 10.0, [Color(0.36, 0.25, 0.2), Color(0.62, 0.46, 0.36), Color(0.5, 0.36, 0.28)][i % 3])
		if i == 4:
			ink.draw_rect(Rect2(at + Vector2(-12, 5), Vector2(24, 13)), Color(0.96, 0.78, 0.22))
	for i: int in 5:
		ink.draw_line(spots[i] - Vector2(0, 22), spots[(i * 2 + 1) % 6] - Vector2(0, 22), Color(0.8, 0.36, 0.22), 2.5)


func _painting(ink: InkBatch, rng: RandomNumberGenerator, options: Dictionary, _life: Array) -> void:
	var size: Vector2 = Vector2(options.get("width", 190.0), options.get("height", 140.0))
	var box: Rect2 = Rect2(-size * 0.5, size)
	InkArt.box(ink, box.grow(13.0), GOLD, 5.0)
	ink.draw_rect(box.grow(7.0), GOLD.darkened(0.35), false, 3.0)
	match int(options.get("motif", rng.randi() % 4)):
		0:
			InkArt.box(ink, box, Color(0.3, 0.42, 0.5), 3.0)
			InkArt.shape(ink, PackedVector2Array([Vector2(-size.x * 0.5, size.y * 0.5), Vector2(-size.x * 0.2, -size.y * 0.22), Vector2(size.x * 0.05, size.y * 0.2), Vector2(size.x * 0.28, -size.y * 0.08), Vector2(size.x * 0.5, size.y * 0.5)]), Color(0.24, 0.26, 0.34), 3.0)
			ink.draw_circle(Vector2(size.x * 0.28, -size.y * 0.26), 13.0, Color(0.96, 0.86, 0.6))
		1:
			# The Don, much younger.
			InkArt.box(ink, box, Color(0.26, 0.14, 0.16), 3.0)
			InkArt.shape(ink, PackedVector2Array([Vector2(-size.x * 0.3, size.y * 0.5), Vector2(-size.x * 0.2, 6), Vector2(size.x * 0.2, 6), Vector2(size.x * 0.3, size.y * 0.5)]), Color(0.86, 0.84, 0.8), 3.5)
			ink.draw_circle(Vector2(0, -size.y * 0.16), size.y * 0.19, InkArt.INK)
			ink.draw_circle(Vector2(0, -size.y * 0.16), size.y * 0.165, Color(0.74, 0.56, 0.44))
			ink.draw_rect(Rect2(-size.y * 0.17, -size.y * 0.36, size.y * 0.34, size.y * 0.09), Color(0.2, 0.18, 0.2))
		2:
			InkArt.box(ink, box, Color(0.82, 0.76, 0.62), 3.0)
			for i: int in 5:
				ink.draw_circle(Vector2(rng.randf_range(-0.36, 0.36) * size.x, rng.randf_range(-0.3, 0.3) * size.y), rng.randf_range(11, 24), [Color(0.7, 0.24, 0.24), Color(0.22, 0.36, 0.5), Color(0.86, 0.62, 0.2)][i % 3])
			ink.draw_line(Vector2(-size.x * 0.4, size.y * 0.3), Vector2(size.x * 0.4, -size.y * 0.32), InkArt.INK, 5.0)
		3:
			InkArt.box(ink, box, Color(0.16, 0.24, 0.32), 3.0)
			ink.draw_rect(Rect2(-size.x * 0.5 + 2, size.y * 0.12, size.x - 4, size.y * 0.36), Color(0.2, 0.4, 0.46))
			InkArt.shape(ink, PackedVector2Array([Vector2(-32, 20), Vector2(36, 20), Vector2(22, 38), Vector2(-20, 38)]), WOOD, 3.0)
			InkArt.shape(ink, PackedVector2Array([Vector2(0, 16), Vector2(0, -44), Vector2(34, 10)]), Color(0.92, 0.9, 0.84), 3.0)


## A look outside. `y` is its middle.
func _window(ink: InkBatch, rng: RandomNumberGenerator, options: Dictionary, life: Array) -> void:
	var size: Vector2 = Vector2(options.get("width", 220.0), options.get("height", 210.0))
	var box: Rect2 = Rect2(-size * 0.5, size)
	InkArt.box(ink, box.grow(11.0), Color(options.get("frame", "54505a")), 5.0)
	InkArt.box(ink, box, Color(options.get("sky", "1c2340")), 4.0)
	var x: float = box.position.x + 3.0
	while x < box.end.x - 20.0:
		var wide: float = minf(rng.randf_range(24, 56), box.end.x - 3.0 - x)
		var tall: float = rng.randf_range(0.25, 0.7) * size.y
		ink.draw_rect(Rect2(x, box.end.y - tall, wide, tall - 2), Color(options.get("city", "11152c")))
		for i: int in 3:
			ink.draw_rect(Rect2(x + 6 + rng.randf() * maxf(wide - 16, 1), box.end.y - tall + 9 + rng.randf() * tall * 0.7, 6, 8), Color(1.0, 0.82, 0.46, 0.85))
		x += wide
	if options.get("broken", false):
		ink.draw_colored_polygon(PackedVector2Array([Vector2(-30, -20), Vector2(10, -56), Vector2(20, -10), Vector2(58, 8), Vector2(14, 26), Vector2(-8, 60), Vector2(-20, 18), Vector2(-62, 4)]), Color(0.02, 0.02, 0.06))
		WallMarks.crack(ink, rng, Vector2(20, -80), 60)
	else:
		ink.draw_colored_polygon(PackedVector2Array([Vector2(-size.x * 0.3, size.y * 0.5), Vector2(size.x * 0.1, -size.y * 0.5), Vector2(size.x * 0.28, -size.y * 0.5), Vector2(-size.x * 0.12, size.y * 0.5)]), Color(0.8, 0.88, 1.0, 0.09))
	ink.draw_line(Vector2(0, box.position.y), Vector2(0, box.end.y), InkArt.INK, 7.0)
	ink.draw_line(Vector2(box.position.x, -size.y * 0.12), Vector2(box.end.x, -size.y * 0.12), InkArt.INK, 7.0)
	if options.get("rain", false):
		for i: int in 3:
			life.append(["drip", Vector2(rng.randf_range(-0.4, 0.4) * size.x, -size.y * 0.44), size.y * 0.8])


func _wall_fan(ink: InkBatch, _rng: RandomNumberGenerator, options: Dictionary, life: Array) -> void:
	var size: float = options.get("size", 70.0)
	InkArt.box(ink, Rect2(-size - 16, -size - 16, size * 2.0 + 32, size * 2.0 + 32), STEEL, 6.0)
	life.append(["big_fan", Vector2.ZERO, size])


func _speakers(ink: InkBatch, _rng: RandomNumberGenerator, _options: Dictionary, _life: Array) -> void:
	_shade(ink, 66)
	for i: int in 2:
		InkArt.box(ink, Rect2(-54, -148 - i * 132, 108, 146 if i == 0 else 130), Color(0.13, 0.12, 0.16), 5.0)
		for step: Array in [[41.0, InkArt.INK], [34.0, Color(0.3, 0.3, 0.36)], [13.0, InkArt.INK]]:
			ink.draw_circle(Vector2(0, -58 - i * 134), step[0], step[1])
		ink.draw_circle(Vector2(0, -120 - i * 134), 15.0, Color(0.3, 0.3, 0.36))


func _punch_bag(_ink: InkBatch, _rng: RandomNumberGenerator, options: Dictionary, life: Array) -> void:
	life.append(["swing", Vector2(0, -700), 420.0 + float(options.get("low", 0.0)), "bag", Color.WHITE])


func _trophies(ink: InkBatch, _rng: RandomNumberGenerator, _options: Dictionary, _life: Array) -> void:
	_shade(ink, 116)
	InkArt.box(ink, Rect2(-110, -214, 220, 216), WOOD.darkened(0.2), 5.0)
	InkArt.box(ink, Rect2(-98, -202, 196, 192), Color(0.3, 0.3, 0.38), 4.0)
	for row: int in 2:
		for i: int in 3:
			var at: Vector2 = Vector2(-62 + i * 62, -112 + row * 92)
			InkArt.shape(ink, PackedVector2Array([at + Vector2(-19, -58), at + Vector2(19, -58), at + Vector2(9, -26), at + Vector2(-9, -26)]), GOLD, 3.0)
			ink.draw_line(at + Vector2(0, -26), at + Vector2(0, -10), GOLD.darkened(0.2), 6.0)
			InkArt.box(ink, Rect2(at.x - 15, at.y - 11, 30, 11), Color(0.2, 0.16, 0.18), 2.5)
		InkArt.box(ink, Rect2(-98, -112 + row * 92, 196, 8), WOOD, 3.0)
	ink.draw_colored_polygon(PackedVector2Array([Vector2(-84, -14), Vector2(-20, -198), Vector2(14, -198), Vector2(-50, -14)]), Color(1, 1, 1, 0.13))


func _servers(ink: InkBatch, rng: RandomNumberGenerator, options: Dictionary, life: Array) -> void:
	var count: int = options.get("count", 3)
	for i: int in count:
		var x: float = (i - count * 0.5) * 92.0
		InkArt.box(ink, Rect2(x, -260, 86, 262), Color(0.13, 0.15, 0.19), 5.0)
		for row: int in 9:
			InkArt.box(ink, Rect2(x + 8, -248 + row * 27, 70, 20), Color(0.24, 0.27, 0.32), 2.5)
			ink.draw_line(Vector2(x + 30, -238 + row * 27), Vector2(x + 72, -238 + row * 27), Color(InkArt.INK, 0.7), 4.0)
			if rng.randf() < 0.4:
				life.append(["blink", Vector2(x + 18, -238 + row * 27), [Color(0.4, 1.0, 0.6), Color(1.0, 0.6, 0.2), Color(0.4, 0.7, 1.0)][rng.randi() % 3]])


func _safe(ink: InkBatch, _rng: RandomNumberGenerator, options: Dictionary, _life: Array) -> void:
	_shade(ink, 82)
	InkArt.box(ink, Rect2(-76, -150, 152, 152), Color(0.27, 0.3, 0.35), 6.0)
	if options.get("open", false):
		InkArt.box(ink, Rect2(-62, -136, 124, 122), Color(0.06, 0.06, 0.1), 4.0)
		for i: int in 5:
			InkArt.box(ink, Rect2(-52 + (i % 3) * 36, -28 - int(i / 3.0) * 16, 32, 13), Color(0.48, 0.6, 0.42), 2.5)
		InkArt.shape(ink, PackedVector2Array([Vector2(76, -150), Vector2(138, -164), Vector2(138, 12), Vector2(76, 2)]), Color(0.36, 0.4, 0.46), 5.0)
		return
	InkArt.box(ink, Rect2(-62, -136, 124, 122), Color(0.35, 0.39, 0.45), 4.0)
	ink.draw_circle(Vector2(-6, -76), 27.0, InkArt.INK)
	ink.draw_circle(Vector2(-6, -76), 21.0, Color(0.72, 0.74, 0.8))
	for i: int in 4:
		ink.draw_line(Vector2(-6, -76), Vector2(-6, -76) + Vector2.from_angle(0.5 + i * PI * 0.5) * 20.0, InkArt.INK, 5.0)
	InkArt.box(ink, Rect2(36, -92, 11, 34), GOLD, 3.0)


func _gold(ink: InkBatch, _rng: RandomNumberGenerator, _options: Dictionary, _life: Array) -> void:
	_shade(ink, 110)
	for row: int in 4:
		for i: int in 5 - row:
			var x: float = -100.0 + i * 42.0 + row * 21.0
			InkArt.shape(ink, PackedVector2Array([Vector2(x, -row * 21), Vector2(x + 7, -20 - row * 21), Vector2(x + 33, -20 - row * 21), Vector2(x + 40, -row * 21)]), GOLD.darkened(0.08 * ((i + row) % 3)), 3.0)
			ink.draw_line(Vector2(x + 11, -16 - row * 21), Vector2(x + 28, -16 - row * 21), Color(1.0, 0.95, 0.7), 3.0)


func _sofa(ink: InkBatch, _rng: RandomNumberGenerator, options: Dictionary, _life: Array) -> void:
	_shade(ink, 146)
	var color: Color = Color(options.get("color", "6b2436"))
	InkArt.shape(ink, InkArt.smooth(PackedVector2Array([Vector2(-126, -44), Vector2(-122, -112), Vector2(-60, -126), Vector2(60, -126), Vector2(122, -112), Vector2(126, -44)])), color.darkened(0.12), 5.0)
	for i: int in 2:
		InkArt.box(ink, Rect2(-104 + i * 104, -66, 104, 34), color.lightened(0.1), 4.5)
		for k: int in 3:
			ink.draw_circle(Vector2(-74 + i * 104 + k * 24, -94), 3.5, InkArt.INK)
	InkArt.box(ink, Rect2(-136, -34, 272, 24), color, 4.5)
	for x: float in [-146.0, 112.0]:
		InkArt.shape(ink, InkArt.smooth(PackedVector2Array([Vector2(x, -10), Vector2(x - 2, -76), Vector2(x + 16, -88), Vector2(x + 34, -76), Vector2(x + 34, -10)])), color.lightened(0.05), 4.5)
	for x: float in [-126.0, 116.0]:
		ink.draw_line(Vector2(x, -10), Vector2(x, 0), GOLD, 7.0)


func _bookcase(ink: InkBatch, rng: RandomNumberGenerator, options: Dictionary, _life: Array) -> void:
	var half: float = float(options.get("width", 260.0)) * 0.5
	_shade(ink, half)
	InkArt.box(ink, Rect2(-half, -330, half * 2.0, 332), WOOD.darkened(0.15), 5.5)
	for row: int in 4:
		var y: float = -258.0 + row * 82.0
		ink.draw_rect(Rect2(-half + 10, y - 66, half * 2.0 - 20, 66), Color(0.12, 0.08, 0.1))
		var x: float = -half + 14.0
		while x < half - 24.0:
			var wide: float = rng.randf_range(9, 19)
			var tall: float = rng.randf_range(38, 60)
			if rng.randf() < 0.88:
				InkArt.box(ink, Rect2(x, y - tall, wide, tall), Color.from_hsv([0.0, 0.08, 0.35, 0.6, 0.95][rng.randi() % 5], 0.45, rng.randf_range(0.3, 0.55)), 2.0)
			x += wide + 1.0
		InkArt.box(ink, Rect2(-half + 6, y, half * 2.0 - 12, 10), WOOD, 3.0)
	InkArt.box(ink, Rect2(-half - 8, -344, half * 2.0 + 16, 17), WOOD.lightened(0.1), 4.5)


func _fireplace(ink: InkBatch, _rng: RandomNumberGenerator, _options: Dictionary, life: Array) -> void:
	var stone: Color = Color(0.74, 0.7, 0.68)
	InkArt.box(ink, Rect2(-150, -214, 300, 216), stone, 5.5)
	InkArt.box(ink, Rect2(-174, -234, 348, 25), stone.lightened(0.12), 5.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(-92, 2), Vector2(-92, -112), Vector2(-56, -146), Vector2(56, -146), Vector2(92, -112), Vector2(92, 2)]), Color(0.08, 0.05, 0.07), 5.0)
	for i: int in 3:
		ink.draw_line(Vector2(-58, -9 - i * 8), Vector2(58, -15 + i * 6), InkArt.INK, 17.0)
		ink.draw_line(Vector2(-56, -9 - i * 8), Vector2(56, -15 + i * 6), WOOD, 10.0)
	life.append(["fire", Vector2(0, -20), 1.35])
	InkArt.box(ink, Rect2(-22, -286, 44, 54), GOLD, 4.0)
	ink.draw_circle(Vector2(0, -262), 14.0, Color(0.95, 0.93, 0.86))
	for x: float in [-122.0, 122.0]:
		InkArt.shape(ink, PackedVector2Array([Vector2(x - 11, -234), Vector2(x - 17, -262), Vector2(x - 7, -282), Vector2(x + 7, -282), Vector2(x + 17, -262), Vector2(x + 11, -234)]), Color(0.3, 0.42, 0.56), 3.5)


## A long table laid for guests who never came.
func _dining(ink: InkBatch, _rng: RandomNumberGenerator, _options: Dictionary, life: Array) -> void:
	_shade(ink, 250)
	for i: int in 5:
		var x: float = -184.0 + i * 92.0
		InkArt.box(ink, Rect2(x - 24, -164, 48, 84), Color(0.42, 0.13, 0.2), 4.0)
		ink.draw_line(Vector2(x, -154), Vector2(x, -96), GOLD, 3.0)
	for x: float in [-214.0, 200.0]:
		InkArt.box(ink, Rect2(x, -84, 15, 86), WOOD, 4.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(-238, -100), Vector2(238, -100), Vector2(244, -52), Vector2(190, -62), Vector2(90, -50), Vector2(-20, -62), Vector2(-120, -50), Vector2(-244, -58)]), Color(0.92, 0.9, 0.86), 4.5)
	for i: int in 5:
		var x: float = -184.0 + i * 92.0
		ink.draw_line(Vector2(x - 19, -102), Vector2(x + 19, -102), Color(0.8, 0.82, 0.88), 6.0)
		InkArt.shape(ink, PackedVector2Array([Vector2(x + 24, -128), Vector2(x + 36, -128), Vector2(x + 31, -114), Vector2(x + 29, -114)]), Color(0.6, 0.14, 0.2), 2.0)
		ink.draw_line(Vector2(x + 30, -114), Vector2(x + 30, -101), InkArt.INK, 2.5)
	for x: float in [-92.0, 92.0]:
		ink.draw_line(Vector2(x, -100), Vector2(x, -138), GOLD, 7.0)
		life.append(["candle", Vector2(x, -146)])


## Bought by strangers for a girl who did not touch them.
func _toys(ink: InkBatch, _rng: RandomNumberGenerator, _options: Dictionary, _life: Array) -> void:
	_shade(ink, 116)
	InkArt.box(ink, Rect2(-104, -62, 74, 62), Color(0.7, 0.4, 0.5), 4.0)
	ink.draw_rect(Rect2(-74, -62, 13, 62), Color(0.95, 0.86, 0.5))
	ink.draw_line(Vector2(-86, -74), Vector2(-48, -62), Color(0.95, 0.86, 0.5), 8.0)
	InkArt.box(ink, Rect2(-28, -44, 60, 44), Color(0.36, 0.52, 0.66), 4.0)
	ink.draw_rect(Rect2(-6, -44, 11, 44), Color(0.92, 0.92, 0.9))
	ink.draw_circle(Vector2(70, -30), 31.0, InkArt.INK)
	ink.draw_circle(Vector2(70, -30), 26.0, Color(0.66, 0.48, 0.3))
	ink.draw_circle(Vector2(70, -74), 25.0, InkArt.INK)
	ink.draw_circle(Vector2(70, -74), 20.0, Color(0.72, 0.53, 0.34))
	for x: float in [52.0, 88.0]:
		ink.draw_circle(Vector2(x, -93), 10.0, InkArt.INK)
		ink.draw_circle(Vector2(x, -93), 6.5, Color(0.6, 0.42, 0.27))
	ink.draw_circle(Vector2(63, -77), 3.0, InkArt.INK)
	ink.draw_circle(Vector2(77, -77), 3.0, InkArt.INK)


## Nia was here. Crayon on paper, taped at the height of a child.
func _drawings(ink: InkBatch, _rng: RandomNumberGenerator, options: Dictionary, _life: Array) -> void:
	var before: Transform2D = ink._place
	for i: int in int(options.get("count", 4)):
		ink.draw_set_transform_matrix(before * Transform2D([-0.08, 0.05, -0.03, 0.09][i % 4], Vector2(-120 + i * 78, (i % 2) * 22)))
		InkArt.box(ink, Rect2(-31, -25, 62, 50), Color(0.96, 0.94, 0.88), 2.5)
		match i % 4:
			0:
				ink.draw_circle(Vector2(15, -9), 8.0, Color(0.96, 0.78, 0.22))
				for k: int in 6:
					ink.draw_line(Vector2(15, -9) + Vector2.from_angle(k) * 10.0, Vector2(15, -9) + Vector2.from_angle(k) * 15.0, Color(0.96, 0.78, 0.22), 2.0)
				ink.draw_line(Vector2(-26, 17), Vector2(27, 15), Color(0.32, 0.6, 0.36), 5.0)
			1:
				# A tall one and a small one, hand in hand.
				for person: Array in [[-10.0, 30.0, Color(0.24, 0.4, 0.62)], [11.0, 18.0, Color(0.96, 0.76, 0.2)]]:
					ink.draw_line(Vector2(person[0], 19), Vector2(person[0], 19 - person[1]), person[2], 7.0)
					ink.draw_circle(Vector2(person[0], 14 - person[1]), 5.0, Color(0.42, 0.28, 0.2))
				ink.draw_line(Vector2(-9, 3), Vector2(10, 7), InkArt.INK, 2.0)
			2:
				ink.draw_rect(Rect2(-16, -4, 32, 22), Color(0.76, 0.4, 0.3))
				ink.draw_colored_polygon(PackedVector2Array([Vector2(-21, -4), Vector2(0, -20), Vector2(21, -4)]), Color(0.4, 0.3, 0.5))
				ink.draw_rect(Rect2(-4, 6, 8, 12), InkArt.INK)
			3:
				ink.draw_polyline(PackedVector2Array([Vector2(-22, 6), Vector2(-14, -12), Vector2(-4, 3), Vector2(3, -14), Vector2(10, 3), Vector2(21, -12), Vector2(24, 8)]), Color(0.86, 0.6, 0.16), 4.0)
	ink.draw_set_transform_matrix(before)


func _map_table(ink: InkBatch, _rng: RandomNumberGenerator, _options: Dictionary, life: Array) -> void:
	_shade(ink, 160)
	for x: float in [-126.0, 112.0]:
		InkArt.box(ink, Rect2(x, -78, 14, 80), STEEL.darkened(0.2), 3.5)
	InkArt.shape(ink, PackedVector2Array([Vector2(-132, -104), Vector2(132, -104), Vector2(152, -74), Vector2(-152, -74)]), Color(0.34, 0.4, 0.38), 5.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(-108, -101), Vector2(96, -101), Vector2(110, -80), Vector2(-122, -80)]), Color(0.8, 0.78, 0.64), 2.5)
	for i: int in 4:
		ink.draw_line(Vector2(-96 + i * 50, -99), Vector2(-90 + i * 54, -82), Color(0.4, 0.5, 0.5), 2.5)
		ink.draw_line(Vector2(-80 + i * 44, -92), Vector2(-80 + i * 44, -112), InkArt.INK, 2.5)
		ink.draw_circle(Vector2(-80 + i * 44, -113), 5.0, Color(0.9, 0.62, 0.2))
	life.append(["swing", Vector2(0, -760), 440.0, "lamp", Color(1.0, 0.9, 0.65)])


func _big_screen(ink: InkBatch, _rng: RandomNumberGenerator, options: Dictionary, life: Array) -> void:
	var size: Vector2 = Vector2(options.get("width", 360.0), options.get("height", 190.0))
	InkArt.box(ink, Rect2(-size * 0.5 - Vector2(12, 12), size + Vector2(24, 24)), Color(0.14, 0.15, 0.19), 6.0)
	life.append(["screen", Rect2(-size * 0.5, size), Color(options.get("color", "7fd0ff"))])


## Pours, or would, if anybody still worked here.
func _ladle(ink: InkBatch, _rng: RandomNumberGenerator, _options: Dictionary, life: Array) -> void:
	ink.draw_line(Vector2(0, -600), Vector2(0, -110), InkArt.INK, 12.0)
	ink.draw_polyline(PackedVector2Array([Vector2(-84, -20), Vector2(-84, -88), Vector2(0, -116), Vector2(84, -88), Vector2(84, -20)]), InkArt.INK, 15.0)
	ink.draw_polyline(PackedVector2Array([Vector2(-84, -20), Vector2(-84, -88), Vector2(0, -116), Vector2(84, -88), Vector2(84, -20)]), STEEL, 7.0)
	ink.draw_rect(Rect2(-66, -42, 132, 20), Color(1.0, 0.72, 0.24))
	InkArt.shape(ink, PackedVector2Array([Vector2(-80, -26), Vector2(80, -26), Vector2(58, 82), Vector2(-58, 82)]), Color(0.26, 0.23, 0.26), 6.0)
	ink.draw_line(Vector2(-74, 10), Vector2(74, 10), Color(0.5, 0.26, 0.18), 9.0)
	life.append(["flood", Vector2(0, -34), Color(1.0, 0.52, 0.16, 0.8)])


func _press(ink: InkBatch, _rng: RandomNumberGenerator, _options: Dictionary, life: Array) -> void:
	_shade(ink, 130)
	var green: Color = Color(0.25, 0.4, 0.36)
	InkArt.box(ink, Rect2(-122, -322, 244, 84), green, 6.0)
	for x: float in [-122.0, 86.0]:
		InkArt.box(ink, Rect2(x, -244, 36, 246), green.darkened(0.15), 5.0)
	InkArt.box(ink, Rect2(-32, -240, 64, 78), STEEL, 5.0)
	InkArt.box(ink, Rect2(-70, -164, 140, 28), STEEL.lightened(0.15), 5.0)
	InkArt.box(ink, Rect2(-122, -66, 244, 68), green.lightened(0.05), 5.5)
	for i: int in 6:
		ink.draw_colored_polygon(PackedVector2Array([Vector2(-108 + i * 38, -62), Vector2(-90 + i * 38, -62), Vector2(-100 + i * 38, -44), Vector2(-118 + i * 38, -44)]), Color(0.92, 0.72, 0.2))
	ink.draw_circle(Vector2(-86, -280), 15.0, Color(0.9, 0.9, 0.84))
	ink.draw_line(Vector2(-86, -280), Vector2(-78, -290), InkArt.INK, 3.0)
	life.append(["gear", Vector2(66, -280), 27.0, 0.8, STEEL])
	life.append(["blink", Vector2(-44, -280), Color(1.0, 0.3, 0.2)])


func _control_desk(ink: InkBatch, _rng: RandomNumberGenerator, options: Dictionary, life: Array) -> void:
	_shade(ink, 124)
	var tint: Color = Color(options.get("color", "ffb347"))
	InkArt.shape(ink, PackedVector2Array([Vector2(-116, 2), Vector2(-116, -70), Vector2(-92, -118), Vector2(92, -118), Vector2(116, -70), Vector2(116, 2)]), Color(0.32, 0.36, 0.4), 5.5)
	life.append(["screen", Rect2(-82, -110, 72, 34), tint])
	for i: int in 8:
		ink.draw_circle(Vector2(8 + (i % 4) * 21, -102 + int(i / 4.0) * 19), 6.0, [Color(0.9, 0.3, 0.22), Color(0.4, 0.8, 0.5), tint, Color(0.75, 0.77, 0.8)][(i * 3) % 4])
	for i: int in 3:
		ink.draw_line(Vector2(-70 + i * 26, -58), Vector2(-76 + i * 30, -80), InkArt.INK, 6.0)


func _gurney(ink: InkBatch, _rng: RandomNumberGenerator, _options: Dictionary, _life: Array) -> void:
	_shade(ink, 122)
	for x: float in [-80.0, 80.0]:
		ink.draw_line(Vector2(x, -58), Vector2(-x * 0.7, -10), InkArt.INK, 6.0)
		ink.draw_circle(Vector2(x * 0.78, -7), 8.0, InkArt.INK)
	InkArt.box(ink, Rect2(-112, -76, 224, 19), Color(0.8, 0.82, 0.82), 4.0)
	InkArt.shape(ink, InkArt.smooth(PackedVector2Array([Vector2(-104, -76), Vector2(-70, -90), Vector2(60, -88), Vector2(110, -76)])), Color(0.46, 0.58, 0.58), 4.0)


func _chair(ink: InkBatch, _rng: RandomNumberGenerator, options: Dictionary, _life: Array) -> void:
	_shade(ink, 44)
	PropArt.paint(ink, ink._place, "chair", options.get("fallen", false))


func _curtain(ink: InkBatch, _rng: RandomNumberGenerator, options: Dictionary, _life: Array) -> void:
	var color: Color = Color(options.get("color", "7a1f33"))
	var wide: float = options.get("width", 120.0)
	var tall: float = options.get("height", 560.0)
	for i: int in 6:
		var x: float = -wide * 0.5 + i * wide / 6.0
		ink.draw_rect(Rect2(x, -tall, wide / 6.0 + 1.0, tall), color.darkened(0.24 * (i % 2)))
	ink.draw_rect(Rect2(-wide * 0.5, -tall, wide, tall), InkArt.INK, false, 5.0)
	ink.draw_line(Vector2(-wide * 0.5, -tall * 0.42), Vector2(wide * 0.5, -tall * 0.42), GOLD, 11.0)


func _rope_posts(ink: InkBatch, _rng: RandomNumberGenerator, _options: Dictionary, _life: Array) -> void:
	for i: int in 3:
		var x: float = -130.0 + i * 130.0
		InkArt.shape(ink, FigureArt._oval(Vector2(x, 0), Vector2(20, 6)), GOLD.darkened(0.2), 3.0)
		ink.draw_line(Vector2(x, 0), Vector2(x, -86), InkArt.INK, 10.0)
		ink.draw_line(Vector2(x, 0), Vector2(x, -86), GOLD, 5.0)
		ink.draw_circle(Vector2(x, -90), 9.0, GOLD)
	for i: int in 2:
		WallMarks.cable(ink, Vector2(-130 + i * 130, -76), Vector2(i * 130, -76), 24.0, 13.0)


func _clock(ink: InkBatch, _rng: RandomNumberGenerator, options: Dictionary, _life: Array) -> void:
	var size: float = options.get("size", 40.0)
	ink.draw_circle(Vector2.ZERO, size + 6.0, InkArt.INK)
	ink.draw_circle(Vector2.ZERO, size, Color(0.94, 0.92, 0.86))
	for i: int in 12:
		ink.draw_line(Vector2.from_angle(TAU * i / 12.0) * size * 0.8, Vector2.from_angle(TAU * i / 12.0) * size * 0.92, InkArt.INK, 3.0)
	ink.draw_line(Vector2.ZERO, Vector2.from_angle(-1.1) * size * 0.72, InkArt.INK, 4.0)
	ink.draw_line(Vector2.ZERO, Vector2.from_angle(2.5) * size * 0.5, InkArt.INK, 6.0)


## A long banner with the closed eye. `y` is its upper edge.
func _banner(ink: InkBatch, _rng: RandomNumberGenerator, options: Dictionary, _life: Array) -> void:
	var color: Color = Color(options.get("color", "6d1626"))
	InkArt.box(ink, Rect2(-66, -12, 132, 12), GOLD, 4.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(-56, 0), Vector2(56, 0), Vector2(56, 236), Vector2(0, 272), Vector2(-56, 236)]), color, 5.0)
	ink.draw_rect(Rect2(-49, 0, 13, 232), color.darkened(0.3))
	ink.draw_arc(Vector2(0, 90), 33.0, 0.12 * PI, 0.88 * PI, 14, Color(0.95, 0.86, 0.7), 8.0)
	for i: int in 3:
		ink.draw_line(Vector2(-18 + i * 18, 120 + (6 if i == 1 else 0)), Vector2(-24 + i * 24, 142 + (7 if i == 1 else 0)), Color(0.95, 0.86, 0.7), 7.0)


func _hook(_ink: InkBatch, _rng: RandomNumberGenerator, options: Dictionary, life: Array) -> void:
	life.append(["swing", Vector2(0, -760), float(options.get("length", 330.0)), "hook", Color.WHITE])


func _hanging_lamp(_ink: InkBatch, _rng: RandomNumberGenerator, options: Dictionary, life: Array) -> void:
	life.append(["swing", Vector2(0, -760), float(options.get("length", 130.0)), "lamp", Color(options.get("color", "ffe0a0"))])


func _gears(ink: InkBatch, _rng: RandomNumberGenerator, _options: Dictionary, life: Array) -> void:
	InkArt.box(ink, Rect2(-96, -86, 192, 172), Color(0.18, 0.17, 0.2), 6.0)
	life.append(["gear", Vector2(-34, 14), 46.0, 0.7, Color(0.55, 0.4, 0.28)])
	life.append(["gear", Vector2(46, -28), 32.0, -1.02, Color(0.48, 0.5, 0.54)])


func _meat(ink: InkBatch, _rng: RandomNumberGenerator, _options: Dictionary, _life: Array) -> void:
	for i: int in 3:
		var x: float = -100.0 + i * 100.0
		ink.draw_line(Vector2(x, -700), Vector2(x, -330), InkArt.INK, 5.0)
		InkArt.shape(ink, InkArt.smooth(PackedVector2Array([Vector2(x - 12, -334), Vector2(x - 40, -250), Vector2(x - 30, -170), Vector2(x, -140), Vector2(x + 32, -176), Vector2(x + 38, -256), Vector2(x + 14, -334)])), Color(0.62, 0.28, 0.27), 5.0)
		for k: int in 4:
			ink.draw_arc(Vector2(x, -278 + k * 30), 26.0, 0.3, 2.8, 8, Color(0.9, 0.78, 0.7), 5.0)


func _scales(ink: InkBatch, _rng: RandomNumberGenerator, _options: Dictionary, _life: Array) -> void:
	_shade(ink, 52)
	InkArt.box(ink, Rect2(-44, -16, 88, 18), STEEL, 4.0)
	InkArt.box(ink, Rect2(-10, -170, 20, 156), STEEL.lightened(0.1), 4.0)
	ink.draw_circle(Vector2(0, -188), 34.0, InkArt.INK)
	ink.draw_circle(Vector2(0, -188), 28.0, Color(0.92, 0.9, 0.84))
	ink.draw_line(Vector2(0, -188), Vector2(15, -204), Color(0.8, 0.2, 0.2), 4.0)


func _flag(ink: InkBatch, _rng: RandomNumberGenerator, options: Dictionary, life: Array) -> void:
	ink.draw_line(Vector2(0, 0), Vector2(0, -250), InkArt.INK, 9.0)
	ink.draw_line(Vector2(0, 0), Vector2(0, -250), GOLD, 4.0)
	life.append(["sheet", Vector2(2, -244), Vector2(96, 96), Color(options.get("color", "2c4a78"))])

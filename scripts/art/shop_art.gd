class_name ShopArt
extends RefCounted
## Ground floors: shops of ten trades, entrances, garages and shutters. Every name is invented.

const TOP: float = 392.0
const BASE: float = 616.0
## Which goods lie in the window, found by a word in the name.
const TRADES: Dictionary = {
	"NOODLE": "food", "GROCER": "fruit", "DINER": "food", "LAUNDRY": "washers", "BARBER": "barber", "RECORD": "records", "PAWN": "pawn", "LOAN": "pawn", "HOTEL": "hall",
	"KEYS": "tools", "TOOLS": "tools", "BOOK": "records", "BAKERY": "food", "FISH": "fruit", "TAXI": "tools", "BAR": "bar", "TAILOR": "clothes", "CLOTHES": "clothes", "PHARMACY": "pharmacy",
}


static func front(ink: InkBatch, rng: RandomNumberGenerator, style: SceneryStyle, life: Array, x: float, size: float, wall: Color, words: String) -> void:
	var neon: Color = style.neons[rng.randi() % style.neons.size()]
	var trade: String = "goods"
	for word: String in TRADES:
		if word in words:
			trade = TRADES[word]
			break
	var is_shut: bool = rng.randf() < style.shut
	var frame: Color = [Color(0.2, 0.3, 0.3), Color(0.34, 0.16, 0.18), Color(0.17, 0.2, 0.34), Color(0.3, 0.22, 0.15)][rng.randi() % 4]
	InkArt.box(ink, Rect2(x, TOP + 8, size, BASE - TOP - 8), frame, 5.0)
	# Pillars, plinth and door.
	for side: float in [x, x + size - 20]:
		InkArt.box(ink, Rect2(side, TOP + 8, 20, BASE - TOP - 8), frame.lightened(0.14), 4.0)
	InkArt.box(ink, Rect2(x + 20, BASE - 32, size - 40, 32), frame.darkened(0.2), 4.0)
	var door_left: bool = rng.randf() < 0.4
	var door: Rect2 = Rect2(x + 28 if door_left else x + size - 112, TOP + 62, 84, BASE - TOP - 62)
	var glass: Rect2 = Rect2(x + 122 if door_left else x + 28, TOP + 62, size - 152, 124)
	_door(ink, rng, door, frame, neon, is_shut)
	if is_shut:
		shutter(ink, rng, style, glass, neon)
	else:
		var warm: Color = neon.lerp(Color(1.0, 0.84, 0.58), 0.65).darkened(0.2)
		InkArt.box(ink, glass, warm, 5.0)
		ink.draw_rect(Rect2(glass.position, Vector2(glass.size.x, 26)), warm.lightened(0.3))
		_goods(ink, rng, trade, glass, warm)
		for shift: float in [0.0, 56.0]:
			ink.draw_colored_polygon(PackedVector2Array([
				glass.position + Vector2(40 + shift, 0), glass.position + Vector2(72 + shift * 1.2, 0), glass.position + Vector2(22 + shift, 124), glass.position + Vector2(2 + shift, 124),
			]), Color(1, 1, 1, 0.13))
		ink.draw_line(Vector2(glass.get_center().x, glass.position.y), Vector2(glass.get_center().x, glass.end.y), InkArt.INK, 4.0)
		life.append(["spill", Vector2(glass.get_center().x, BASE), glass.size.x * 0.6, warm])
	_board(ink, rng, style, life, Rect2(x + 6, TOP + 6, size - 12, 46), words, neon, is_shut)
	if not is_shut and rng.randf() < 0.62:
		awning(ink, rng, Rect2(x + 6, TOP + 52, size - 12, 34))
	if trade == "barber":
		life.append(["barber", Vector2(door.position.x - 16 if not door_left else door.end.x + 16, TOP + 78)])


static func _door(ink: InkBatch, rng: RandomNumberGenerator, rect: Rect2, frame: Color, neon: Color, is_shut: bool) -> void:
	InkArt.box(ink, rect, frame.darkened(0.45), 5.0)
	InkArt.box(ink, Rect2(rect.position + Vector2(13, 14), Vector2(rect.size.x - 26, rect.size.y * 0.55)), Color(0.12, 0.13, 0.2) if is_shut else neon.lerp(Color(1.0, 0.85, 0.6), 0.75).darkened(0.3), 4.0)
	ink.draw_circle(Vector2(rect.end.x - 10, rect.position.y + rect.size.y * 0.62), 5.0, Color(0.88, 0.72, 0.36))
	InkArt.box(ink, Rect2(rect.position + Vector2(26, 34), Vector2(32, 16)), Color(0.75, 0.2, 0.2) if is_shut else Color(0.25, 0.6, 0.38), 2.5)
	InkArt.box(ink, Rect2(rect.position.x - 6, BASE - 9, rect.size.x + 12, 11), Color(0.46, 0.45, 0.5), 3.5)
	if rng.randf() < 0.3:
		ink.draw_rect(Rect2(rect.position + Vector2(24, rect.size.y * 0.78), Vector2(36, 7)), InkArt.INK)


## The name above the door. Old signs have lost letters, and lit ones may flicker.
static func _board(ink: InkBatch, rng: RandomNumberGenerator, style: SceneryStyle, life: Array, rect: Rect2, words: String, neon: Color, is_shut: bool) -> void:
	InkArt.box(ink, rect, Color(0.09, 0.07, 0.13), 4.5)
	ink.draw_rect(rect.grow(-6.0), Color(neon, 0.1 if is_shut else 0.2))
	var size: int = mini(30, int(30.0 * (rect.size.x - 28.0) / ThemeDB.fallback_font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x))
	var shown: String = words
	if is_shut and rng.randf() < style.decay + 0.2:
		var at: int = rng.randi_range(1, words.length() - 2)
		shown = words.substr(0, at) + " " + words.substr(at + 1)
	InkArt.text(ink, rect.get_center() + Vector2(0, 11), shown, size, neon.darkened(0.4) if is_shut else neon.lightened(0.32), 0, rect.size.x)
	if is_shut:
		return
	life.append(["neon", rect.grow(-3.0), neon, rng.randf() < 0.18 + style.decay * 0.3])
	# Lamps on swan necks light the board.
	for i: int in 2:
		var lamp: Vector2 = Vector2(rect.position.x + rect.size.x * (0.22 + i * 0.56), rect.position.y - 14)
		ink.draw_line(lamp + Vector2(0, 14), lamp + Vector2(0, -2), InkArt.INK, 5.0)
		InkArt.shape(ink, PackedVector2Array([lamp + Vector2(-13, 5), lamp + Vector2(-6, -7), lamp + Vector2(6, -7), lamp + Vector2(13, 5)]), Color(0.3, 0.32, 0.36), 3.0)


static func awning(ink: InkBatch, rng: RandomNumberGenerator, rect: Rect2) -> void:
	var pair: Array = [[Color(0.7, 0.2, 0.24), Color(0.88, 0.84, 0.76)], [Color(0.18, 0.44, 0.42), Color(0.86, 0.83, 0.72)], [Color(0.82, 0.56, 0.2), Color(0.34, 0.2, 0.2)], [Color(0.24, 0.3, 0.52), Color(0.8, 0.8, 0.82)]][rng.randi() % 4]
	var count: int = int(rect.size.x / 38.0)
	var wide: float = rect.size.x / count
	for i: int in count:
		var left: float = rect.position.x + i * wide
		ink.draw_colored_polygon(PackedVector2Array([Vector2(left, rect.position.y), Vector2(left + wide, rect.position.y), Vector2(left + wide, rect.end.y), Vector2(left, rect.end.y)]), pair[i % 2].darkened(0.12))
		ink.draw_circle(Vector2(left + wide * 0.5, rect.end.y), wide * 0.5, pair[i % 2])
	ink.draw_line(Vector2(rect.position.x, rect.end.y - 1), Vector2(rect.end.x, rect.end.y - 1), Color(InkArt.INK, 0.4), 4.0)
	ink.draw_line(rect.position, Vector2(rect.end.x, rect.position.y), InkArt.INK, 5.0)


static func shutter(ink: InkBatch, rng: RandomNumberGenerator, style: SceneryStyle, rect: Rect2, paint: Color) -> void:
	InkArt.box(ink, rect, Color(0.36, 0.37, 0.43), 5.0)
	var y: float = rect.position.y + 13.0
	while y < rect.end.y - 6.0:
		ink.draw_line(Vector2(rect.position.x + 3, y), Vector2(rect.end.x - 3, y), Color(InkArt.INK, 0.45), 3.0)
		ink.draw_line(Vector2(rect.position.x + 3, y + 4), Vector2(rect.end.x - 3, y + 4), Color(1, 1, 1, 0.07), 2.0)
		y += 13.0
	InkArt.box(ink, Rect2(rect.get_center().x - 12, rect.end.y - 18, 24, 14), Color(0.72, 0.58, 0.28), 3.0)
	if rng.randf() < 0.6:
		var words: String = style.graffiti[rng.randi() % style.graffiti.size()]
		WallMarks.graffiti(ink, rng, rect.get_center() + Vector2(0, 14), words, int(clampf(rect.size.x / words.length() * 1.35, 22, 48)), paint)
	else:
		WallMarks.tag(ink, rect.get_center(), rng.randi(), paint)
	if rng.randf() < style.decay:
		WallMarks.bullet_holes(ink, rng, rect.get_center() + Vector2(rect.size.x * 0.24, 0), 6, 50.0)


static func _goods(ink: InkBatch, rng: RandomNumberGenerator, trade: String, rect: Rect2, light: Color) -> void:
	var dark: Color = light.darkened(0.6)
	var floor_y: float = rect.end.y
	var count: int = maxi(int(rect.size.x / 62.0), 1)
	for i: int in count:
		var at: Vector2 = Vector2(rect.position.x + rect.size.x * (i + 0.5) / count, floor_y)
		match trade:
			"washers":
				InkArt.box(ink, Rect2(at.x - 26, floor_y - 66, 52, 66), Color(0.82, 0.84, 0.86), 3.5)
				ink.draw_circle(at + Vector2(0, -28), 18.0, InkArt.INK)
				ink.draw_circle(at + Vector2(0, -28), 13.0, Color(0.36, 0.56, 0.7))
				ink.draw_circle(at + Vector2(-14, -57), 3.5, Color(0.9, 0.4, 0.3))
			"records":
				var tone: Color = Color.from_hsv(rng.randf(), 0.5, 0.65)
				InkArt.box(ink, Rect2(at.x - 22, floor_y - 50, 44, 44), tone, 3.5)
				ink.draw_circle(at + Vector2(0, -28), 15.0, InkArt.INK)
				ink.draw_circle(at + Vector2(0, -28), 5.0, tone.lightened(0.4))
				ink.draw_line(Vector2(at.x - 24, rect.position.y + 48), Vector2(at.x + 24, rect.position.y + 48), dark, 5.0)
			"fruit":
				InkArt.shape(ink, PackedVector2Array([at + Vector2(-30, -26), at + Vector2(30, -26), at + Vector2(25, 0), at + Vector2(-25, 0)]), Color(0.52, 0.36, 0.22), 3.5)
				var ripe: Color = [Color(0.88, 0.5, 0.2), Color(0.5, 0.68, 0.3), Color(0.86, 0.74, 0.3), Color(0.62, 0.32, 0.5)][(i + rng.randi()) % 4]
				for k: int in 5:
					ink.draw_circle(at + Vector2(-20 + k * 10, -31 - (k % 2) * 7), 8.0, ripe.darkened(0.15 * (k % 2)))
			"food":
				ink.draw_line(Vector2(at.x, floor_y), Vector2(at.x, floor_y - 34), dark, 6.0)
				InkArt.shape(ink, FigureArt._oval(at + Vector2(0, -36), Vector2(27, 7)), Color(0.62, 0.32, 0.24), 3.0)
				InkArt.shape(ink, PackedVector2Array([at + Vector2(-12, -52), at + Vector2(12, -52), at + Vector2(7, -40), at + Vector2(-7, -40)]), Color(0.92, 0.9, 0.84), 2.5)
				ink.draw_circle(Vector2(at.x, rect.position.y + 30), 11.0, Color(0.95, 0.45, 0.28))
				ink.draw_line(Vector2(at.x, rect.position.y), Vector2(at.x, rect.position.y + 20), dark, 2.5)
			"pawn", "tools":
				ink.draw_line(Vector2(at.x - 26, floor_y - 44), Vector2(at.x + 26, floor_y - 44), dark, 5.0)
				if i % 3 == 0:
					ink.draw_circle(at + Vector2(0, -20), 14.0, Color(0.6, 0.3, 0.18))
					ink.draw_circle(at + Vector2(0, -20), 5.0, InkArt.INK)
					ink.draw_line(at + Vector2(0, -30), at + Vector2(0, -78), Color(0.4, 0.24, 0.16), 7.0)
				elif i % 3 == 1:
					InkArt.box(ink, Rect2(at.x - 21, floor_y - 34, 42, 34), Color(0.24, 0.25, 0.32), 3.0)
					ink.draw_rect(Rect2(at.x - 15, floor_y - 29, 26, 20), Color(0.5, 0.66, 0.74))
				else:
					ink.draw_circle(at + Vector2(0, -62), 13.0, Color(0.9, 0.84, 0.66))
					ink.draw_line(at + Vector2(0, -62), at + Vector2(6, -68), InkArt.INK, 3.0)
			"barber":
				InkArt.box(ink, Rect2(at.x - 18, floor_y - 40, 36, 14), Color(0.68, 0.22, 0.22), 3.5)
				InkArt.box(ink, Rect2(at.x - 18, floor_y - 78, 11, 40), Color(0.68, 0.22, 0.22), 3.5)
				ink.draw_line(Vector2(at.x, floor_y), Vector2(at.x, floor_y - 26), Color(0.72, 0.74, 0.8), 8.0)
			"clothes":
				ink.draw_line(Vector2(at.x, floor_y), Vector2(at.x, floor_y - 30), dark, 5.0)
				InkArt.shape(ink, PackedVector2Array([at + Vector2(-19, -84), at + Vector2(19, -84), at + Vector2(12, -52), at + Vector2(18, -26), at + Vector2(-18, -26), at + Vector2(-12, -52)]), Color.from_hsv(rng.randf(), 0.4, 0.6), 3.0)
				ink.draw_circle(at + Vector2(0, -94), 8.0, Color(0.86, 0.8, 0.7))
			"bar":
				for k: int in 3:
					var tone: Color = [Color(0.35, 0.6, 0.35), Color(0.7, 0.4, 0.2), Color(0.45, 0.55, 0.7)][k]
					InkArt.box(ink, Rect2(at.x - 21 + k * 15, floor_y - 40, 10, 40), tone, 2.5)
					ink.draw_rect(Rect2(at.x - 18 + k * 15, floor_y - 53, 4, 13), tone)
			"pharmacy":
				ink.draw_rect(Rect2(at.x - 8, floor_y - 74, 16, 46), Color(0.3, 0.75, 0.45))
				ink.draw_rect(Rect2(at.x - 23, floor_y - 59, 46, 16), Color(0.3, 0.75, 0.45))
			"hall":
				if i % 2 == 0:
					ink.draw_line(Vector2(at.x, floor_y), Vector2(at.x, floor_y - 58), dark, 5.0)
					InkArt.shape(ink, PackedVector2Array([at + Vector2(-10, -84), at + Vector2(10, -84), at + Vector2(20, -56), at + Vector2(-20, -56)]), Color(1.0, 0.9, 0.62), 3.0)
				else:
					InkArt.box(ink, Rect2(at.x - 28, floor_y - 30, 56, 24), Color(0.5, 0.2, 0.22), 3.5)
					InkArt.box(ink, Rect2(at.x - 28, floor_y - 56, 56, 28), Color(0.58, 0.24, 0.26), 3.5)
			_:
				var tall: float = rng.randf_range(24, 70)
				InkArt.box(ink, Rect2(at.x - 18, floor_y - tall, 36, tall), Color.from_hsv(rng.randf(), 0.35, 0.55), 3.0)


## An entrance to the flats above: steps, a lamp, bells and a number.
static func entrance(ink: InkBatch, rng: RandomNumberGenerator, style: SceneryStyle, life: Array, x: float, size: float, wall: Color) -> void:
	var middle: float = x + size * 0.5
	var stone: Color = wall.lightened(0.2)
	WallMarks.bricks(ink, rng, Rect2(x + 8, TOP + 10, size - 16, 190), wall)
	InkArt.box(ink, Rect2(middle - 66, TOP + 20, 132, BASE - TOP - 20), stone, 5.0)
	var is_boarded: bool = rng.randf() < style.decay * 0.6
	InkArt.box(ink, Rect2(middle - 44, TOP + 62, 88, BASE - TOP - 62), Color(0.3, 0.16, 0.15).lerp(Color(0.14, 0.24, 0.26), rng.randf()), 5.0)
	for i: int in 4:
		InkArt.box(ink, Rect2(middle - 34 + (i % 2) * 36, TOP + 76 + int(i / 2.0) * 62, 32, 50), Color(InkArt.INK, 0.25), 2.5)
	InkArt.box(ink, Rect2(middle - 44, TOP + 34, 88, 26), style.lights[0] if not is_boarded else Color(0.1, 0.11, 0.17), 4.0)
	InkArt.text(ink, Vector2(middle, TOP + 55), str(rng.randi_range(11, 98)), 20, InkArt.INK, 0, 80.0)
	if is_boarded:
		for i: int in 3:
			ink.draw_line(Vector2(middle - 54, TOP + 92 + i * 44), Vector2(middle + 54, TOP + 80 + i * 48), InkArt.INK, 24.0)
			ink.draw_line(Vector2(middle - 53, TOP + 92 + i * 44), Vector2(middle + 53, TOP + 80 + i * 48), Color(0.52, 0.38, 0.26), 16.0)
	else:
		life.append(["lamp", Vector2(middle + 84, TOP + 70), Color(1.0, 0.84, 0.52), rng.randf() < 0.3 + style.decay * 0.5])
	InkArt.box(ink, Rect2(middle - 88, TOP + 100, 16, 40), Color(0.66, 0.6, 0.45), 3.0)
	for i: int in 4:
		ink.draw_circle(Vector2(middle - 80, TOP + 108 + i * 8), 2.5, InkArt.INK)
	for i: int in 3:
		InkArt.box(ink, Rect2(middle - 74 - i * 13, BASE - 24 + i * 9, 148 + i * 26, 10), stone.darkened(0.08 * i), 3.5)
	for side: float in [x + 26, x + size - 104]:
		if size > 330.0 and rng.randf() < 0.8:
			WallMarks.poster(ink, rng, Vector2(side, TOP + 66), style.posters[rng.randi() % style.posters.size()], rng.randf() < style.decay + 0.15)


static func garage(ink: InkBatch, rng: RandomNumberGenerator, style: SceneryStyle, x: float, size: float, wall: Color) -> void:
	WallMarks.bricks(ink, rng, Rect2(x + 8, TOP + 10, size - 16, 190), wall)
	var gate: Rect2 = Rect2(x + size * 0.14, TOP + 44, size * 0.72, BASE - TOP - 44)
	InkArt.box(ink, gate.grow_individual(12, 12, 12, 0), wall.lightened(0.16), 4.5)
	shutter(ink, rng, style, gate, style.neons[rng.randi() % style.neons.size()])
	for side: float in [gate.position.x - 16, gate.end.x + 4]:
		for i: int in 4:
			ink.draw_rect(Rect2(side, BASE - 68 + i * 17, 12, 17), Color(0.92, 0.74, 0.2) if i % 2 == 0 else InkArt.INK)
	InkArt.text(ink, Vector2(gate.get_center().x, TOP + 34), ["NO PARKING", "DELIVERIES", "UNIT %d" % rng.randi_range(2, 9)][rng.randi() % 3], 22, Color(0.94, 0.86, 0.66), 0, size)

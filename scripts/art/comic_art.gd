class_name ComicArt
extends RefCounted
## Illustrations for story scenes, composed from the same characters and props as the game.
## Every picture is designed on a 1200 x 620 page and scaled to fit.

const PAGE: Vector2 = Vector2(1200, 620)
const PICTURES: Array[StringName] = [
	&"city", &"dinner", &"cake", &"promise", &"dark", &"broken", &"van", &"box", &"gate", &"fallen", &"walk", &"title",
]
## Pictures described as data: a backdrop, people, props and sound balloons.
const PATH: String = "res://data/dialogue/pictures.json"

static var _described: Dictionary = {}


static func get_described() -> Dictionary:
	if _described.is_empty():
		_described = (load(PATH) as JSON).data
	return _described


static func has_picture(id: StringName) -> bool:
	return id in PICTURES or get_described().has(String(id))


static func draw(canvas: InkBatch, page: Transform2D, id: StringName, time: float) -> void:
	canvas.draw_set_transform_matrix(page)
	if get_described().has(String(id)):
		_draw_described(canvas, page, get_described()[String(id)], time)
		canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	match id:
		&"city":
			_sky(canvas, Color(0.13, 0.12, 0.28), Color(0.42, 0.2, 0.38))
			canvas.draw_circle(Vector2(900, 150), 84, Color(0.95, 0.93, 0.84))
			_towers(canvas, 5, Color(0.2, 0.16, 0.33), 170)
			_towers(canvas, 9, Color(0.12, 0.1, 0.21), 330)
			# One warm window: theirs.
			InkArt.glow(canvas, Vector2(330, 440), 120, Color(1.0, 0.75, 0.35, 0.7))
			InkArt.box(canvas, Rect2(300, 410, 60, 60), Color(1.0, 0.82, 0.45), 6.0)
			_rain(canvas, time)
		&"dinner":
			_room(canvas, Color(0.66, 0.44, 0.34))
			_person(canvas, page, &"nia", Vector2(800, 640), Vector2(-1.75, 1.75), &"laughing", {"arm_f": 1.9, "elbow_f": 0.9})
			_person(canvas, page, &"mabullet", Vector2(330, 700), Vector2(2.4, 2.4), &"happy", {"arm_f": 0.7, "elbow_f": 1.3, "weapon": 0.0})
			_table(canvas, page, 560, false)
		&"cake":
			_room(canvas, Color(0.45, 0.28, 0.28))
			InkArt.glow(canvas, Vector2(610, 330), 400, Color(1.0, 0.7, 0.3, 0.45))
			_bust(canvas, page, &"nia", Vector2(860, 330), Vector2(-120, 120), &"tender")
			_bust(canvas, page, &"mabullet", Vector2(330, 290), Vector2(130, 130), &"tender")
			_table(canvas, page, 540, true)
		&"promise":
			canvas.draw_rect(Rect2(Vector2.ZERO, PAGE), Color(0.78, 0.55, 0.36))
			for i: int in 6:
				canvas.draw_circle(Vector2(600, 300), 620 - i * 95, Color(1.0, 0.86, 0.6, 0.16))
			_bust(canvas, page, &"amara", Vector2(740, 330), Vector2(-135, 135), &"tender")
			_bust(canvas, page, &"mabullet", Vector2(400, 300), Vector2(145, 145), &"sad")
			canvas.draw_set_transform_matrix(page)
			# Two hands holding one another, and the red thread.
			InkArt.limb(canvas, page, Vector2(330, 610), Vector2(585, 530), 42, 26, Cast.get_look(&"mabullet").skin)
			InkArt.limb(canvas, page, Vector2(870, 620), Vector2(610, 535), 32, 20, Cast.get_look(&"amara").skin)
			InkArt.limb(canvas, page, Vector2(515, 552), Vector2(520, 560), 34, 32, Color(0.85, 0.15, 0.18))
		&"dark":
			canvas.draw_rect(Rect2(Vector2.ZERO, PAGE), Color(0.03, 0.03, 0.08))
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(690, 60), Vector2(880, 60), Vector2(1080, 620), Vector2(560, 620)]), Color(0.55, 0.7, 1.0, 0.3))
			for i: int in 3:
				_person(canvas, page, &"thug", Vector2(690 + i * 105, 560 + i * 26), Vector2(-1.75, 1.75), &"angry", {"arm_f": 0.3}, 0.0)
			canvas.draw_set_transform_matrix(page)
			canvas.draw_rect(Rect2(560, 0, 640, 620), Color(0.02, 0.02, 0.07, 0.62))
			_bust(canvas, page, &"mabullet", Vector2(290, 320), Vector2(150, 150), &"shocked")
			canvas.draw_set_transform_matrix(page)
			canvas.draw_rect(Rect2(0, 0, 560, 620), Color(0.02, 0.03, 0.12, 0.35))
			_burst(canvas, Vector2(960, 150), 130, "CRASH!", Color(1.0, 0.85, 0.25))
		&"broken":
			_room(canvas, Color(0.24, 0.24, 0.38))
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(760, 60), Vector2(940, 60), Vector2(800, 620), Vector2(200, 620)]), Color(0.6, 0.75, 1.0, 0.2))
			InkArt.box(canvas, Rect2(760, 60, 180, 420), Color(0.13, 0.17, 0.34), 9.0)
			_prop(canvas, page, "chair", Vector2(1010, 540), 1.6, true)
			_prop(canvas, page, "sketchbook", Vector2(640, 560), 2.2, false)
			_person(canvas, page, &"mabullet", Vector2(380, 640), Vector2(2.1, 2.1), &"worried", {"drop": 46.0, "leg_f": 1.5, "knee_f": 1.9, "leg_b": -0.3, "knee_b": 1.6, "lean": 0.5, "arm_f": 0.8, "elbow_f": 0.4})
		&"van":
			_sky(canvas, Color(0.08, 0.08, 0.2), Color(0.25, 0.16, 0.32))
			_towers(canvas, 3, Color(0.13, 0.11, 0.23), 170)
			canvas.draw_rect(Rect2(0, 440, 1200, 180), Color(0.2, 0.2, 0.28))
			_prop(canvas, page, "van", Vector2(800, 540), 1.55, false)
			canvas.draw_set_transform_matrix(page)
			for i: int in 9:
				canvas.draw_line(Vector2(20 + i * 22, 300 + i * 30), Vector2(330 + i * 22, 300 + i * 30), Color(1, 1, 1, 0.5), 5.0)
			_rain(canvas, time)
			_burst(canvas, Vector2(210, 150), 125, "SCREECH", Color(0.95, 0.4, 0.3))
		&"box":
			canvas.draw_rect(Rect2(Vector2.ZERO, PAGE), Color(0.15, 0.13, 0.24))
			InkArt.glow(canvas, Vector2(720, 470), 430, Color(1.0, 0.7, 0.3, 0.45))
			_prop(canvas, page, "lockbox", Vector2(740, 560), 3.4, true)
			for i: int in 3:
				WeaponArt.draw(canvas, page * Transform2D(-0.5 - i * 0.35, Vector2(2.1, 2.1), 0.0, Vector2(660 + i * 75, 450)), [&"katana", &"axe", &"rifle"][i])
			_bust(canvas, page, &"mabullet", Vector2(260, 290), Vector2(150, 150), &"determined")
		&"gate":
			_sky(canvas, Color(0.16, 0.08, 0.16), Color(0.5, 0.18, 0.16))
			_towers(canvas, 7, Color(0.16, 0.08, 0.16), 210)
			canvas.draw_rect(Rect2(0, 500, 1200, 120), Color(0.2, 0.16, 0.2))
			_person(canvas, page, &"street_enforcer", Vector2(800, 640), Vector2(-2.45, 2.45), &"angry", {"arm_f": 0.4, "elbow_f": 0.5, "weapon": 1.1}, 0.0, &"chain")
			_person(canvas, page, &"mabullet", Vector2(230, 610), Vector2(1.7, 1.7), &"determined", {}, 0.0, &"katana")
			canvas.draw_set_transform_matrix(page)
			_rain(canvas, time)
		&"fallen":
			_sky(canvas, Color(0.1, 0.09, 0.2), Color(0.3, 0.2, 0.32))
			canvas.draw_rect(Rect2(0, 430, 1200, 190), Color(0.22, 0.2, 0.28))
			_person(canvas, page, &"street_enforcer", Vector2(760, 590), Vector2(-2.2, 2.2), &"worried", {"drop": 52.0, "leg_f": 1.6, "knee_f": 1.9, "leg_b": 0.2, "knee_b": 1.9, "lean": 0.35, "head": 0.1, "arm_f": 0.5, "elbow_f": 0.2})
			_person(canvas, page, &"mabullet", Vector2(330, 620), Vector2(2.35, 2.35), &"angry", {"arm_f": 1.2, "elbow_f": 0.25, "weapon": 0.1}, 0.0, &"katana")
			canvas.draw_set_transform_matrix(page)
			_rain(canvas, time)
		&"walk", &"title":
			_sky(canvas, Color(0.16, 0.13, 0.3), Color(0.85, 0.42, 0.32))
			_towers(canvas, 4, Color(0.3, 0.18, 0.33), 190)
			_towers(canvas, 6, Color(0.15, 0.1, 0.2), 340)
			canvas.draw_rect(Rect2(0, 520, 1200, 100), Color(0.12, 0.09, 0.16))
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(520, 520), Vector2(680, 520), Vector2(800, 620), Vector2(380, 620)]), Color(0.9, 0.5, 0.35, 0.25))
			_person(canvas, page, &"mabullet", Vector2(600 if id == &"walk" else 1010, 600), Vector2(1.8, 1.8), &"determined", {"leg_f": 0.5, "leg_b": -0.5, "arm_f": -0.3, "elbow_f": 0.4, "arm_b": 0.4, "weapon": 1.9}, 0.0, &"katana")
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _draw_described(canvas: InkBatch, page: Transform2D, spec: Dictionary, time: float) -> void:
	_backdrop(canvas, spec.set, time)
	for prop: Array in spec.get("props", []):
		_prop(canvas, page, prop[0], Vector2(prop[1], prop[2]), prop[3], prop.size() > 4 and prop[4])
	for person: Array in spec.get("people", []):
		var pose: Dictionary = person[5] if person.size() > 5 else {}
		var weapon: StringName = StringName(person[6]) if person.size() > 6 else &""
		_person(canvas, page, StringName(person[0]), Vector2(person[1], person[2]), Vector2(person[3], absf(person[3])), StringName(person[4]), pose, 0.0, weapon)
	for bust: Array in spec.get("busts", []):
		_bust(canvas, page, StringName(bust[0]), Vector2(bust[1], bust[2]), Vector2(bust[3], absf(bust[3])), StringName(bust[4]))
	canvas.draw_set_transform_matrix(page)
	if spec.get("rain", false):
		_rain(canvas, time)
	if spec.has("burst"):
		_burst(canvas, Vector2(spec.burst[0], spec.burst[1]), 120.0, spec.burst[2], Color(1.0, 0.8, 0.25))


## Kinds: sky (top, bottom, ground), room (wall), spot (light), fire, and paper (one of Nia's drawings).
static func _backdrop(canvas: InkBatch, parts: Array, time: float) -> void:
	var page: Rect2 = Rect2(Vector2.ZERO, PAGE)
	match parts[0]:
		"sky":
			_sky(canvas, Color(parts[1]), Color(parts[2]))
			_towers(canvas, hash(parts[1]) % 50, Color(parts[1]).lerp(Color(parts[2]), 0.3), 190)
			canvas.draw_rect(Rect2(0, 480, 1200, 140), Color(parts[3]))
			canvas.draw_line(Vector2(0, 480), Vector2(1200, 480), InkArt.INK, 6.0)
		"room":
			_room(canvas, Color(parts[1]))
		"spot":
			canvas.draw_rect(page, Color(0.04, 0.035, 0.08))
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(500, 0), Vector2(700, 0), Vector2(1080, 620), Vector2(120, 620)]), Color(Color(parts[1]), 0.28))
		"fire":
			_sky(canvas, Color(0.3, 0.08, 0.06), Color(0.95, 0.42, 0.1))
			for i: int in 13:
				var x: float = i * 100.0
				var height: float = 210.0 + 90.0 * sin(i * 2.1 + time * 5.0)
				canvas.draw_colored_polygon(PackedVector2Array([Vector2(x - 80, 620), Vector2(x - 50, 620 - height * 0.5), Vector2(x, 620 - height), Vector2(x + 46, 620 - height * 0.42), Vector2(x + 80, 620)]), Color(1.0, 0.62 if i % 2 == 0 else 0.42, 0.12, 0.85))
		"paper":
			canvas.draw_rect(page, Color(0.2, 0.16, 0.22))
			InkArt.shape(canvas, PackedVector2Array([Vector2(210, 60), Vector2(1010, 30), Vector2(1040, 570), Vector2(180, 590)]), Color(0.97, 0.95, 0.88), 8.0)
			_doodle(canvas, parts[1])


## Crayon drawings in a child's hand. Each one is a clue.
static func _doodle(canvas: InkBatch, kind: String) -> void:
	var red: Color = Color(0.85, 0.25, 0.25)
	var blue: Color = Color(0.25, 0.4, 0.8)
	var yellow: Color = Color(0.95, 0.72, 0.15)
	var dark: Color = Color(0.2, 0.2, 0.28)
	match kind:
		"van":
			canvas.draw_polyline(PackedVector2Array([Vector2(360, 420), Vector2(364, 220), Vector2(720, 210), Vector2(800, 310), Vector2(870, 320), Vector2(868, 424), Vector2(360, 420)]), dark, 14.0)
			for x: float in [470.0, 760.0]:
				canvas.draw_arc(Vector2(x, 430), 46.0, 0.0, TAU, 20, dark, 13.0)
			InkArt.text(canvas, Vector2(560, 350), "6", 120, red, 0, 200.0)
		"tracks":
			canvas.draw_line(Vector2(280, 250), Vector2(930, 230), dark, 14.0)
			for i: int in 5:
				canvas.draw_line(Vector2(330 + i * 135, 250), Vector2(336 + i * 135, 480), dark, 13.0)
			canvas.draw_polyline(PackedVector2Array([Vector2(400, 235), Vector2(400, 140), Vector2(780, 130), Vector2(784, 226)]), red, 14.0)
		"eye":
			canvas.draw_arc(Vector2(610, 280), 190.0, 0.12 * PI, 0.88 * PI, 24, red, 17.0)
			for i: int in 5:
				canvas.draw_line(Vector2(470 + i * 70, 440 + (22 if i in [1, 2, 3] else 0)), Vector2(445 + i * 82, 520 + (14 if i in [1, 2, 3] else 0)), red, 14.0)
		"ship":
			canvas.draw_polyline(PackedVector2Array([Vector2(300, 350), Vector2(400, 470), Vector2(820, 465), Vector2(920, 340), Vector2(300, 350)]), dark, 14.0)
			canvas.draw_polyline(PackedVector2Array([Vector2(480, 345), Vector2(480, 210), Vector2(690, 205), Vector2(694, 342)]), blue, 13.0)
			for i: int in 4:
				canvas.draw_arc(Vector2(350 + i * 170, 520), 50.0, PI, TAU, 14, blue, 12.0)
		"rings":
			var hand: Color = Color(0.72, 0.5, 0.36)
			canvas.draw_line(Vector2(430, 440), Vector2(330, 330), hand, 44.0)
			for i: int in 4:
				canvas.draw_line(Vector2(480 + i * 72, 420), Vector2(450 + i * 92, 150 + absi(i - 1) * 34), hand, 46.0)
			canvas.draw_circle(Vector2(590, 450), 130.0, hand)
			canvas.draw_line(Vector2(590, 480), Vector2(600, 590), Color(0.42, 0.16, 0.26), 170.0)
			for i: int in 3:
				canvas.draw_arc(Vector2(466 + i * 84, 296 + i * 6), 33.0, 0.0, TAU, 18, Color(0.45, 0.5, 0.62), 15.0)
				canvas.draw_circle(Vector2(466 + i * 84, 262 + i * 6), 12.0, blue)
		"tower":
			canvas.draw_polyline(PackedVector2Array([Vector2(480, 540), Vector2(500, 130), Vector2(720, 125), Vector2(738, 540)]), dark, 14.0)
			for i: int in 8:
				canvas.draw_rect(Rect2(530 + (i % 2) * 90, 170 + int(i / 2.0) * 90, 50, 50), yellow if i == 0 else blue)
			canvas.draw_circle(Vector2(555, 195), 13.0, red)
		"family":
			for figure: Array in [[Vector2(500, 260), 58.0, dark, 210.0], [Vector2(700, 350), 42.0, yellow, 130.0]]:
				var at: Vector2 = figure[0]
				canvas.draw_arc(at, figure[1], 0.0, TAU, 20, Color(0.4, 0.26, 0.18), 14.0)
				canvas.draw_line(at + Vector2(0, figure[1]), at + Vector2(0, figure[1] + figure[3] * 0.6), figure[2], 22.0)
				for side: float in [-1.0, 1.0]:
					canvas.draw_line(at + Vector2(0, figure[1] + figure[3] * 0.6), at + Vector2(side * 36, figure[1] + figure[3]), figure[2], 13.0)
			canvas.draw_line(Vector2(510, 370), Vector2(690, 420), red, 11.0)
			canvas.draw_arc(Vector2(890, 150), 52.0, 0.0, TAU, 20, yellow, 17.0)


static func _sky(canvas: InkBatch, top: Color, bottom: Color) -> void:
	canvas.draw_polygon(
		PackedVector2Array([Vector2.ZERO, Vector2(1200, 0), Vector2(1200, 620), Vector2(0, 620)]), PackedColorArray([top, top, bottom, bottom])
	)


static func _towers(canvas: InkBatch, variant: int, color: Color, top: float) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = variant
	var x: float = 0.0
	while x < 1200.0:
		var size: float = minf(rng.randf_range(80, 170), 1200.0 - x)
		var y: float = top + rng.randf_range(0, 150)
		canvas.draw_rect(Rect2(x, y, size + 1.0, 620 - y), color)
		for i: int in 7:
			var at: Vector2 = Vector2(x + 12 + rng.randf() * maxf(size - 34, 1.0), y + 18 + rng.randi_range(0, 8) * 26.0)
			canvas.draw_rect(Rect2(at, Vector2(10, 14)), Color(1.0, 0.8, 0.45, 0.5))
		x += size


static func _room(canvas: InkBatch, wall: Color) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, PAGE), wall)
	for i: int in 20:
		canvas.draw_rect(Rect2(i * 60.0, 0, 28, 500), Color(1, 1, 1, 0.035))
	canvas.draw_rect(Rect2(0, 480, 1200, 140), wall.darkened(0.45))
	canvas.draw_line(Vector2(0, 480), Vector2(1200, 480), InkArt.INK, 6.0)


static func _table(canvas: InkBatch, page: Transform2D, y: float, has_candles: bool) -> void:
	canvas.draw_set_transform_matrix(page)
	InkArt.box(canvas, Rect2(180, y - 30, 840, 130), Color(0.92, 0.87, 0.78), 6.0)
	canvas.draw_rect(Rect2(180, y + 10, 840, 90), Color(0.78, 0.7, 0.66))
	_prop(canvas, page, "cake", Vector2(610, y - 26), 2.0, has_candles)


static func _prop(canvas: InkBatch, page: Transform2D, kind: String, at: Vector2, size: float, open: bool) -> void:
	PropArt.paint(canvas, page * Transform2D(0.0, Vector2(size, size), 0.0, at), kind, open)


static func _person(
	canvas: InkBatch, page: Transform2D, id: StringName, at: Vector2, size: Vector2, mood: StringName, pose: Dictionary,
	flash: float = 0.0, weapon: StringName = &""
) -> void:
	FigureArt.draw(canvas, page * Transform2D(0.0, size, 0.0, at), Cast.get_look(id), Pose.make(pose), weapon, flash, mood)


## Head and shoulders. `at` is the centre of the head and `size` its radius; a negative x looks left.
static func _bust(canvas: InkBatch, page: Transform2D, id: StringName, at: Vector2, size: Vector2, mood: StringName) -> void:
	var look: FigureLook = Cast.get_look(id)
	var body: float = size.y / (FigureArt.HEAD_RADIUS * look.head_size)
	var neck: float = FigureArt.TORSO + 6.0 + 27.0 * lerpf(1.0, look.head_size, 0.6)
	var place: Transform2D = page * Transform2D(0.0, Vector2(body * signf(size.x), body), 0.0, at + Vector2(0, body * neck))
	canvas.draw_set_transform_matrix(place)
	TorsoArt.paint(canvas, place, look)
	canvas.draw_set_transform_matrix(place * Transform2D(-PI * 0.5, Vector2(1, -78)))
	FigureArt._neck(canvas, look, 0.0)
	if look.tattoos:
		canvas.draw_set_transform_matrix(place)
		canvas.draw_polyline(PackedVector2Array([Vector2(-8, -80), Vector2(-2, -88), Vector2(3, -79), Vector2(9, -87)]), Color(0.1, 0.12, 0.2, 0.8), 2.0)
	FigureArt.draw_head(canvas, page * Transform2D(0.0, size, 0.0, at), look, mood)
	canvas.draw_set_transform_matrix(place)
	TorsoArt.paint_collar(canvas, look, 0.0)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _rain(canvas: InkBatch, time: float) -> void:
	for i: int in 46:
		var x: float = fmod(i * 173.0, 1260.0)
		var y: float = fmod(i * 97.0 + time * 760.0, 700.0) - 40.0
		canvas.draw_line(Vector2(x, y), Vector2(x - 9, y + 38), Color(0.8, 0.88, 1.0, 0.32), 2.5)


## A jagged sound-effect balloon.
static func _burst(canvas: InkBatch, at: Vector2, radius: float, words: String, color: Color) -> void:
	var points: PackedVector2Array = []
	for i: int in 22:
		points.append(at + Vector2.from_angle(TAU * i / 22.0) * Vector2(radius * 1.5, radius) * (1.0 if i % 2 == 0 else 0.68))
	InkArt.shape(canvas, points, color, 7.0)
	InkArt.text(canvas, at + Vector2(0, 20), words, 54, Color.WHITE, 16, 500.0)

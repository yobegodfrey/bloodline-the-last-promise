class_name BreakableArt
extends RefCounted
## Things that can be smashed. A thin golden line along the top sets them apart from scenery, and cracks show how much
## they have taken.


static func paint(ink: InkBatch, at: Vector2, kind: StringName, damage: float) -> void:
	var size: Vector2 = Breakable.KINDS[kind].size
	ink.draw_colored_polygon(FigureArt._oval(at + Vector2(0, 2), Vector2(size.x * 0.62, 13)), Color(0, 0, 0, 0.42))
	match kind:
		&"booth":
			StreetKit.paint(ink, at, "phone_booth", 4, SceneryStyle.new(), {"hanging": true})
		&"vending":
			StreetKit.paint(ink, at, "vending", 7, SceneryStyle.new(), {"words": "SNACKS"})
		&"stack":
			StreetKit.paint(ink, at, "crates", 9, SceneryStyle.new(), {"words": "GOODS"})
		&"shelf":
			_shelf(ink, at)
		&"statue":
			InteriorKit.paint(ink, at, "statue", 3, {"scale": 0.9})
		&"tank":
			_tank(ink, at)
		&"window":
			_window(ink, at)
		&"slots":
			InteriorKit.paint(ink, at, "slots", 5, {"count": 1})
		&"arcade":
			_arcade(ink, at)
		&"machine":
			_machine(ink, at)
		&"dryer":
			_dryer(ink, at)
		&"servers":
			InteriorKit.paint(ink, at, "servers", 5, {"count": 1})
		&"medicine":
			_medicine(ink, at)
		&"keg":
			_keg(ink, at)
		&"pew":
			_pew(ink, at)
		&"cargo":
			_cargo(ink, at)
		&"generator":
			StreetKit.paint(ink, at, "generator", 5, SceneryStyle.new(), {})
		&"parked_car":
			VehicleArt.paint(ink, Transform2D(0.0, at), "car", 5, {"color": "7a3640", "dirt": 0.2}, [])
		&"hollow":
			_hollow(ink, at)
		&"barricade":
			_barricade(ink, at)
		&"grille":
			_grille(ink, at)
	var top: float = -size.y - 5.0
	ink.draw_line(at + Vector2(-size.x * 0.5, top), at + Vector2(size.x * 0.5, top), ObjectArt.EDGE, 4.0)
	if damage > 0.0:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 12
		for i: int in 1 + int(damage * 4.0):
			WallMarks.crack(ink, rng, at + Vector2(rng.randf_range(-0.3, 0.2) * size.x, -size.y * rng.randf_range(0.5, 0.95)), size.y * 0.3)


static func _shelf(ink: InkBatch, at: Vector2) -> void:
	for x: float in [-72.0, 62.0]:
		InkArt.box(ink, Rect2(at.x + x, at.y - 188, 10, 188), InteriorKit.WOOD, 4.0)
	for row: int in 3:
		var y: float = at.y - 16.0 - row * 62.0
		for i: int in 5:
			var tall: float = 22.0 + (i * 13 + row * 7) % 24
			InkArt.box(ink, Rect2(at.x - 58 + i * 24, y - tall, 19, tall), Color.from_hsv(fmod(i * 0.19 + row * 0.31, 1.0), 0.4, 0.55), 3.0)
		InkArt.box(ink, Rect2(at.x - 74, y, 148, 10), InteriorKit.WOOD.lightened(0.15), 4.0)


## Fish that belong to somebody rich.
static func _tank(ink: InkBatch, at: Vector2) -> void:
	InkArt.box(ink, Rect2(at.x - 58, at.y - 74, 116, 74), InteriorKit.WOOD.darkened(0.2), 5.0)
	InkArt.box(ink, Rect2(at.x - 64, at.y - 200, 128, 126), Color(0.3, 0.68, 0.76, 0.9), 5.5)
	for i: int in 4:
		var spot: Vector2 = at + Vector2(-34 + i * 24, -110 - (i % 3) * 27)
		InkArt.shape(ink, PackedVector2Array([spot + Vector2(-11, 0), spot + Vector2(0, -7), spot + Vector2(10, 0), spot + Vector2(18, -7), spot + Vector2(18, 7), spot + Vector2(10, 0), spot + Vector2(0, 7)]), [Color(0.95, 0.55, 0.2), Color(0.95, 0.85, 0.4)][i % 2], 2.0)
	for i: int in 5:
		ink.draw_line(at + Vector2(-46 + i * 22, -78), at + Vector2(-52 + i * 24, -118), Color(0.2, 0.48, 0.34), 6.0)
	ink.draw_line(at + Vector2(-44, -96), at + Vector2(-20, -188), Color(1, 1, 1, 0.35), 8.0)
	InkArt.box(ink, Rect2(at.x - 68, at.y - 210, 136, 13), InteriorKit.WOOD, 4.0)


## A shop window in its frame, with the light on behind it.
static func _window(ink: InkBatch, at: Vector2) -> void:
	InkArt.box(ink, Rect2(at.x - 95, at.y - 260, 190, 260), Color(0.24, 0.2, 0.24), 6.0)
	InkArt.box(ink, Rect2(at.x - 82, at.y - 244, 164, 196), Color(0.62, 0.82, 0.88), 4.0)
	for i: int in 3:
		ink.draw_line(at + Vector2(-70 + i * 44, -60), at + Vector2(-28 + i * 44, -232), Color(1, 1, 1, 0.4 - i * 0.1), 10.0 - i * 3)
	InkArt.box(ink, Rect2(at.x - 95, at.y - 48, 190, 48), Color(0.4, 0.26, 0.22), 5.0)


static func paint_cabinet(ink: InkBatch, at: Vector2, seed_: int, size: float) -> void:
	ink.draw_set_transform_matrix(Transform2D(0.0, Vector2(size, size), 0.0, at))
	_arcade(ink, Vector2.ZERO, [Color(0.36, 0.2, 0.6), Color(0.62, 0.18, 0.28), Color(0.14, 0.4, 0.5), Color(0.66, 0.42, 0.16)][seed_ % 4])
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _arcade(ink: InkBatch, at: Vector2, color: Color = Color(0.36, 0.2, 0.6)) -> void:
	InkArt.shape(ink, PackedVector2Array([at + Vector2(-50, 0), at + Vector2(-50, -200), at + Vector2(44, -208), at + Vector2(52, -164), at + Vector2(30, -110), at + Vector2(52, -92), at + Vector2(52, 0)]), color, 6.0)
	InkArt.box(ink, Rect2(at.x - 38, at.y - 196, 78, 24), Color(1.0, 0.82, 0.3), 3.5)
	InkArt.box(ink, Rect2(at.x - 38, at.y - 164, 70, 54), Color(0.1, 0.14, 0.2), 4.0)
	for i: int in 5:
		ink.draw_rect(Rect2(at.x - 30 + i * 12, at.y - 152 + (i * 17) % 28, 8, 8), [Color(0.4, 1.0, 0.6), Color(1.0, 0.4, 0.5), Color(0.4, 0.8, 1.0)][i % 3])
	ink.draw_line(at + Vector2(8, -96), at + Vector2(8, -114), InkArt.INK, 5.0)
	ink.draw_circle(at + Vector2(8, -116), 7.0, Color(0.9, 0.2, 0.24))
	InkArt.box(ink, Rect2(at.x - 26, at.y - 60, 44, 34), Color(0.2, 0.12, 0.3), 3.5)


static func _machine(ink: InkBatch, at: Vector2) -> void:
	InkArt.box(ink, Rect2(at.x - 84, at.y - 150, 168, 150), Color(0.4, 0.46, 0.5), 6.5)
	InkArt.box(ink, Rect2(at.x - 40, at.y - 190, 60, 44), Color(0.5, 0.36, 0.28), 5.0)
	for i: int in 3:
		ink.draw_circle(at + Vector2(-54 + i * 40, -112), 15.0, InkArt.INK)
		ink.draw_circle(at + Vector2(-54 + i * 40, -112), 11.0, Color(0.92, 0.9, 0.8))
		ink.draw_line(at + Vector2(-54 + i * 40, -112), at + Vector2(-48 + i * 40, -121), Color(0.8, 0.15, 0.15), 3.0)
	for i: int in 5:
		ink.draw_line(at + Vector2(-66, -72 + i * 14), at + Vector2(38, -72 + i * 14), InkArt.INK, 5.0)
	InkArt.box(ink, Rect2(at.x + 50, at.y - 84, 24, 60), Color(0.88, 0.7, 0.24), 4.0)


static func _dryer(ink: InkBatch, at: Vector2) -> void:
	InkArt.box(ink, Rect2(at.x - 64, at.y - 158, 128, 158), Color(0.84, 0.87, 0.9), 6.0)
	InkArt.box(ink, Rect2(at.x - 56, at.y - 150, 112, 24), Color(0.6, 0.66, 0.72), 3.5)
	ink.draw_circle(at + Vector2(0, -66), 46.0, InkArt.INK)
	ink.draw_circle(at + Vector2(0, -66), 39.0, Color(0.7, 0.74, 0.8))
	ink.draw_circle(at + Vector2(0, -66), 30.0, Color(0.24, 0.34, 0.46))
	ink.draw_arc(at + Vector2(0, -66), 22.0, 2.6, 4.4, 10, Color(1, 1, 1, 0.5), 6.0)
	ink.draw_circle(at + Vector2(-36, -138), 6.0, Color(0.9, 0.3, 0.26))


static func _medicine(ink: InkBatch, at: Vector2) -> void:
	InkArt.box(ink, Rect2(at.x - 60, at.y - 200, 120, 200), Color(0.88, 0.92, 0.9), 6.0)
	for row: int in 3:
		InkArt.box(ink, Rect2(at.x - 50, at.y - 188 + row * 48, 100, 40), Color(0.56, 0.74, 0.76), 3.5)
		for i: int in 5:
			InkArt.box(ink, Rect2(at.x - 44 + i * 18, at.y - 172 + row * 48 - (i * 5) % 9, 12, 22 + (i * 5) % 9), [Color(0.9, 0.5, 0.3), Color(0.95, 0.95, 0.9), Color(0.4, 0.5, 0.8)][(i + row) % 3], 2.5)
	ink.draw_rect(Rect2(at.x - 7, at.y - 42, 14, 34), Color(0.84, 0.16, 0.2))
	ink.draw_rect(Rect2(at.x - 17, at.y - 32, 34, 14), Color(0.84, 0.16, 0.2))


static func _keg(ink: InkBatch, at: Vector2) -> void:
	for i: int in 2:
		var x: float = at.x - 30 + i * 60
		InkArt.shape(ink, InkArt.smooth(PackedVector2Array([Vector2(x - 25, at.y), Vector2(x - 31, at.y - 40), Vector2(x - 25, at.y - 82), Vector2(x + 25, at.y - 82), Vector2(x + 31, at.y - 40), Vector2(x + 25, at.y)])), Color(0.58, 0.36, 0.2), 5.0)
		for y: float in [-18.0, -62.0]:
			ink.draw_line(Vector2(x - 28, at.y + y), Vector2(x + 28, at.y + y), InkArt.INK, 7.0)
	InkArt.box(ink, Rect2(at.x - 26, at.y - 130, 52, 48), Color(0.66, 0.44, 0.26), 5.0)


static func _pew(ink: InkBatch, at: Vector2) -> void:
	InkArt.box(ink, Rect2(at.x - 100, at.y - 98, 200, 46), Color(0.46, 0.29, 0.19), 5.0)
	InkArt.box(ink, Rect2(at.x - 100, at.y - 46, 200, 16), Color(0.56, 0.36, 0.24), 4.0)
	for x: float in [-96.0, 80.0]:
		InkArt.box(ink, Rect2(at.x + x, at.y - 98, 16, 98), Color(0.38, 0.24, 0.16), 4.5)


static func _cargo(ink: InkBatch, at: Vector2) -> void:
	for spot: Vector2 in [Vector2(-84, -84), Vector2(2, -84), Vector2(-44, -168)]:
		InkArt.box(ink, Rect2(at + spot, Vector2(82, 82)), Color(0.44, 0.18, 0.22), 5.5)
		ink.draw_line(at + spot + Vector2(5, 12), at + spot + Vector2(77, 12), Color(InkArt.INK, 0.5), 5.0)
		ink.draw_circle(at + spot + Vector2(41, 46), 17.0, InkArt.INK)
		ink.draw_circle(at + spot + Vector2(41, 46), 12.0, Color(0.9, 0.72, 0.3))
		ink.draw_circle(at + spot + Vector2(41, 46), 5.0, InkArt.INK)


## Bricks laid in a hurry over an old opening. The cracks give it away.
static func _hollow(ink: InkBatch, at: Vector2) -> void:
	InkArt.box(ink, Rect2(at.x - 90, at.y - 300, 180, 300), Color(0.56, 0.4, 0.35), 5.0)
	for row: int in 12:
		var y: float = at.y - 300 + row * 25
		ink.draw_line(Vector2(at.x - 88, y), Vector2(at.x + 88, y), Color(InkArt.INK, 0.35), 3.0)
		for i: int in 4:
			var x: float = at.x - 88 + fmod(i * 45.0 + (22.0 if row % 2 == 0 else 0.0), 176.0)
			ink.draw_line(Vector2(x, y), Vector2(x, y + 25), Color(InkArt.INK, 0.35), 3.0)
	for line: Array in [[Vector2(-20, -250), Vector2(6, -196), Vector2(-14, -150), Vector2(18, -96), Vector2(4, -40)], [Vector2(6, -196), Vector2(52, -170), Vector2(66, -120)], [Vector2(-14, -150), Vector2(-58, -118)]]:
		var points: PackedVector2Array = []
		for point: Vector2 in line:
			points.append(at + point)
		ink.draw_polyline(points, InkArt.INK, 6.0)
	ink.draw_circle(at + Vector2(18, -96), 11.0, Color(0.06, 0.04, 0.07))


static func _barricade(ink: InkBatch, at: Vector2) -> void:
	for x: float in [-56.0, 40.0]:
		InkArt.box(ink, Rect2(at.x + x, at.y - 330, 16, 332), Color(0.4, 0.28, 0.2), 5.0)
	for i: int in 7:
		ink.draw_set_transform_matrix(Transform2D([0.07, -0.1, 0.04, -0.05, 0.12, -0.06, 0.03][i], at + Vector2(0, -26 - i * 44)))
		InkArt.box(ink, Rect2(-70, -17, 140, 34), Color(0.62, 0.45, 0.29).darkened((i % 3) * 0.12), 5.0)
		for x: float in [-56.0, 54.0]:
			ink.draw_circle(Vector2(x, 0), 4.0, InkArt.INK)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)
	InkArt.text(ink, at + Vector2(0, -140), "KEEP OUT", 30, Color(0.82, 0.16, 0.16), 6, 130.0)


static func _grille(ink: InkBatch, at: Vector2) -> void:
	for i: int in 5:
		ink.draw_line(at + Vector2(-36 + i * 18, 0), at + Vector2(-36 + i * 18, -330), InkArt.INK, 13.0)
		ink.draw_line(at + Vector2(-36 + i * 18, -2), at + Vector2(-36 + i * 18, -328), Color(0.56, 0.59, 0.66), 6.0)
	for y: float in [-20.0, -160.0, -310.0]:
		InkArt.box(ink, Rect2(at.x - 45, at.y + y - 9, 90, 18), Color(0.4, 0.42, 0.48), 4.0)
	InkArt.box(ink, Rect2(at.x + 6, at.y - 176, 34, 42), Color(0.88, 0.7, 0.24), 5.0)
	ink.draw_circle(at + Vector2(23, -152), 6.0, InkArt.INK)

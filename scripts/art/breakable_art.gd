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

class_name InteriorArt
extends SceneryBlock
## Rooms. Every theme has its own walls, furniture, light and floor, and neighbouring blocks of the same theme differ.

@export_enum(
	"pawnshop", "warehouse", "cells", "club_hall", "ring", "foundry", "records", "corridor", "casino", "vault", "lounge", "bunker",
	"garage", "lobby", "penthouse"
) var theme: String = "warehouse"
## Burning rooms glow, with flames along the wall.
@export var is_burning: bool = false:
	set(value):
		is_burning = value
		queue_redraw()


func _paint() -> void:
	call("_paint_" + theme)
	_near_shade()


func paint_front(front: InkBatch) -> void:
	super(front)
	if has_method("_front_" + theme):
		call("_front_" + theme, front)
	if is_burning:
		_fire(front)


## Stands a row of pieces along the wall. Each entry is [kind, share of the width, options].
func _furnish(front: InkBatch, rows: Array) -> void:
	for row: Array in rows:
		var x: float = width * float(row[1])
		if is_free(x, 60.0):
			set_piece(front, row[0], x, row[2] if row.size() > 2 else {"y": 640.0})


func _put(kind: String, x: float, y: float, options: Dictionary = {}) -> void:
	InteriorKit.paint(ink, Vector2(x, y), kind, variant * 7 + int(x), options, life)


## Wall and floor meet the veil, then the lettering goes on top.
func _finish_wall(strength: float = 0.8) -> void:
	_veil(strength)
	ink.flush()


# --- Moreau Loans

func _paint_pawnshop() -> void:
	_wall(Color(0.32, 0.28, 0.24), 70.0)
	for i: int in int(width / 90.0):
		WallMarks.tag(ink, Vector2(45 + i * 90, 60), 3, Color(0.5, 0.42, 0.3, 0.25))
	for row: int in 3:
		var y: float = 190.0 + row * 120.0
		var x: float = 80.0
		while x < width - 430.0:
			x += _pledge(Vector2(x, y)) + _rng.randf_range(10, 30)
		InkArt.box(ink, Rect2(60, y, width - 420, 14), Color(0.5, 0.34, 0.22), 4.0)
	# Guitars and a stuffed fish on the wall.
	for i: int in 4:
		var at: Vector2 = Vector2(150 + i * 270, 66)
		InkArt.shape(ink, InkArt.smooth(PackedVector2Array([at + Vector2(-17, 30), at + Vector2(-11, 8), at + Vector2(11, 8), at + Vector2(17, 30), at + Vector2(0, 46)])), [Color(0.68, 0.36, 0.18), Color(0.6, 0.2, 0.18), Color(0.25, 0.24, 0.3), Color(0.76, 0.6, 0.34)][i], 4.0)
		ink.draw_line(at + Vector2(0, 12), at + Vector2(0, -58), InkArt.INK, 9.0)
		ink.draw_circle(at + Vector2(0, 26), 5.0, InkArt.INK)
	InkArt.box(ink, Rect2(width - 340, 180, 250, 340), Color(0.12, 0.14, 0.22), 7.0)
	_put("window", width - 215, 330, {"width": 210.0, "height": 250.0, "rain": style.is_wet})
	for i: int in 7:
		ink.draw_line(Vector2(width - 316 + i * 34, 184), Vector2(width - 316 + i * 34, 516), InkArt.INK, 11.0)
		ink.draw_line(Vector2(width - 316 + i * 34, 184), Vector2(width - 316 + i * 34, 516), Color(0.55, 0.57, 0.64), 5.0)
	_finish_wall()
	_sign(Vector2(width - 215, 150), "MOREAU LOANS", 32, Color(1.0, 0.8, 0.35))
	_floor(Color(0.34, 0.24, 0.19), 90.0)
	_skirting(Color(0.24, 0.17, 0.13))
	_wear(8, Color(0.16, 0.1, 0.08, 0.4))
	var rug: PackedVector2Array = [Vector2(width * 0.34, 760), Vector2(width * 0.7, 760), Vector2(width * 0.66, 900), Vector2(width * 0.29, 900)]
	InkArt.shape(ink, rug, Color(0.42, 0.16, 0.2), 5.0)


## One thing somebody gave up. Returns its width.
func _pledge(at: Vector2) -> float:
	var color: Color = Color.from_hsv(_rng.randf(), 0.4, 0.55)
	match _rng.randi() % 8:
		0:
			ink.draw_circle(at + Vector2(28, -30), 28.0, InkArt.INK)
			ink.draw_circle(at + Vector2(28, -30), 23.0, Color(0.9, 0.86, 0.74))
			ink.draw_line(at + Vector2(28, -30), at + Vector2(39, -40), InkArt.INK, 4.0)
			ink.draw_line(at + Vector2(28, -30), at + Vector2(24, -14), InkArt.INK, 4.0)
			return 58.0
		1:
			InkArt.box(ink, Rect2(at.x, at.y - 56, 72, 56), Color(0.26, 0.2, 0.18), 4.0)
			InkArt.box(ink, Rect2(at.x + 7, at.y - 49, 42, 40), Color(0.42, 0.52, 0.54), 3.0)
			ink.draw_circle(at + Vector2(60, -38), 4.0, Color(0.8, 0.7, 0.5))
			return 74.0
		2:
			InkArt.shape(ink, PackedVector2Array([at + Vector2(6, -60), at + Vector2(44, -60), at + Vector2(32, -30), at + Vector2(18, -30)]), Color(0.86, 0.68, 0.3), 3.5)
			InkArt.box(ink, Rect2(at.x + 12, at.y - 14, 27, 14), InkArt.INK, 2.0)
			ink.draw_line(at + Vector2(25, -30), at + Vector2(25, -12), Color(0.7, 0.54, 0.24), 7.0)
			return 50.0
		3:
			InkArt.box(ink, Rect2(at.x, at.y - 40, 62, 40), color, 4.0)
			ink.draw_circle(at + Vector2(31, -20), 14.0, InkArt.INK)
			ink.draw_circle(at + Vector2(31, -20), 9.0, Color(0.4, 0.5, 0.6))
			return 64.0
		4:
			for i: int in 4:
				InkArt.box(ink, Rect2(at.x + i * 13, at.y - 46 - (i * 7) % 15, 12, 46 + (i * 7) % 15), Color.from_hsv(_rng.randf(), 0.4, 0.5), 2.5)
			return 54.0
		5:
			InkArt.shape(ink, InkArt.smooth(PackedVector2Array([at + Vector2(8, 0), at + Vector2(3, -36), at + Vector2(18, -54), at + Vector2(16, -74), at + Vector2(34, -74), at + Vector2(32, -54), at + Vector2(47, -36), at + Vector2(42, 0)])), color, 3.5)
			ink.draw_line(at + Vector2(6, -34), at + Vector2(44, -34), color.lightened(0.35), 5.0)
			return 52.0
		6:
			InkArt.shape(ink, PackedVector2Array([at + Vector2(0, -8), at + Vector2(16, -40), at + Vector2(66, -52), at + Vector2(74, -34), at + Vector2(24, 0)]), Color(0.82, 0.64, 0.28), 3.5)
			return 76.0
	InkArt.box(ink, Rect2(at.x, at.y - 66, 34, 66), color, 3.5)
	ink.draw_rect(Rect2(at.x + 7, at.y - 56, 20, 22), color.lightened(0.3))
	return 38.0


func _front_pawnshop(front: InkBatch) -> void:
	# The counter and its glass case.
	var x: float = width * 0.4
	InkArt.box(front, Rect2(x - 260, 566, 520, 94), Color(0.4, 0.26, 0.18), 5.5)
	InkArt.box(front, Rect2(x - 244, 578, 330, 58), Color(0.5, 0.66, 0.68, 0.6), 4.0)
	for i: int in 9:
		front.draw_circle(Vector2(x - 220 + i * 35, 622), 7.0, Color(0.9, 0.74, 0.32))
		front.draw_circle(Vector2(x - 220 + i * 35, 622), 3.0, InkArt.INK)
	InkArt.box(front, Rect2(x + 120, 520, 92, 46), Color(0.3, 0.33, 0.36), 4.5)
	front.draw_rect(Rect2(x + 132, 528, 44, 13), Color(0.5, 0.95, 0.6))
	_taken.append(Vector2(x - 280, x + 280))
	_furnish(front, [["hanging_lamp", 0.3, {"length": 210.0, "y": 640.0}], ["safe", 0.08, {"y": 650.0, "open": variant % 2 == 0}], ["statue", 0.66, {"y": 652.0, "scale": 0.8, "color": "8a7a5c"}], ["boxes", 0.76, {"y": 668.0}], ["clothes_rack", 0.92, {"y": 664.0}]])


# --- Warehouse

func _paint_warehouse() -> void:
	_wall(Color(0.2, 0.24, 0.3).lerp(style.walls[variant % style.walls.size()], 0.35), 46.0)
	for i: int in 4:
		var x: float = width * (i + 0.5) / 4.0
		InkArt.box(ink, Rect2(x - 92, 40, 184, 62), Color(0.5, 0.62, 0.72, 0.5) if _rng.randf() < 0.75 else Color(0.06, 0.07, 0.12), 5.0)
		for k: int in 3:
			ink.draw_line(Vector2(x - 46 + k * 46, 42), Vector2(x - 46 + k * 46, 100), InkArt.INK, 4.0)
	WallMarks.streaks(ink, _rng, Vector2(0, 104), width, 14, Color(InkArt.INK, 0.2))
	match variant % 3:
		0:
			_put("shelf", width * 0.24, BACK_EDGE, {"width": width * 0.4})
			_put("shelf", width * 0.74, BACK_EDGE, {"width": width * 0.38})
		1:
			_put("shelf", width * 0.22, BACK_EDGE, {"width": width * 0.36})
			var gate: Rect2 = Rect2(width * 0.54, 250, width * 0.34, BACK_EDGE - 250)
			InkArt.box(ink, gate.grow_individual(14, 14, 14, 0), Color(0.85, 0.66, 0.2), 5.0)
			ShopArt.shutter(ink, _rng, style, gate, Color(0.8, 0.78, 0.7))
		2:
			_office_box(width * 0.3)
			_put("shelf", width * 0.76, BACK_EDGE, {"width": width * 0.36, "rows": 3})
	for x: float in [30.0, width * 0.5 - 20.0]:
		InkArt.box(ink, Rect2(x, -400, 40, BACK_EDGE + 400), Color(0.5, 0.32, 0.18), 5.0)
		for i: int in 5:
			ink.draw_colored_polygon(PackedVector2Array([Vector2(x + 3, 520 + i * 18), Vector2(x + 37, 506 + i * 18), Vector2(x + 37, 515 + i * 18), Vector2(x + 3, 529 + i * 18)]), InkArt.INK)
	_finish_wall(0.9)
	_sign(Vector2(width * 0.5, 158), "BAY %d" % (variant % 9 + 1), 46, Color(0.95, 0.85, 0.5), Color(0.2, 0.22, 0.28))
	_floor(Color(0.29, 0.3, 0.33), 260.0)
	for i: int in int(width / 90.0):
		ink.draw_colored_polygon(PackedVector2Array([Vector2(i * 90, 1040), Vector2(i * 90 + 45, 1040), Vector2(i * 90 + 25, 1062), Vector2(i * 90 - 20, 1062)]), Color(0.9, 0.72, 0.2, 0.55))
	ink.draw_line(Vector2(0, 700), Vector2(width, 700), Color(0.9, 0.72, 0.2, 0.45), 9.0)
	StreetKit.paint(ink, Vector2(width * 0.6, 940), "skid", variant, style, {"width": 520.0})
	_wear(14, Color(0.1, 0.1, 0.13, 0.4))


## The foreman's glass box on stilts, light still burning.
func _office_box(x: float) -> void:
	for side: float in [-170.0, 158.0]:
		InkArt.box(ink, Rect2(x + side, 400, 14, BACK_EDGE - 400), Color(0.3, 0.32, 0.36), 4.0)
	InkArt.box(ink, Rect2(x - 190, 230, 380, 176), Color(0.34, 0.38, 0.4), 6.0)
	InkArt.box(ink, Rect2(x - 172, 250, 226, 96), Color(1.0, 0.86, 0.56), 5.0)
	ink.draw_circle(Vector2(x - 90, 300), 17.0, Color(InkArt.INK, 0.8))
	ink.draw_rect(Rect2(x - 116, 316, 52, 30), Color(InkArt.INK, 0.8))
	for i: int in 3:
		ink.draw_line(Vector2(x - 172 + 56 * (i + 1), 250), Vector2(x - 172 + 56 * (i + 1), 346), InkArt.INK, 4.0)
	InkArt.box(ink, Rect2(x + 84, 262, 76, 142), Color(0.22, 0.26, 0.3), 5.0)
	for i: int in 9:
		InkArt.box(ink, Rect2(x + 150 + i * 19, 404 + i * 23, 34, 8), Color(0.5, 0.52, 0.56), 3.0)
	StreetKit.paint(ink, Vector2(x - 40, BACK_EDGE), "pallets", variant, style, {"count": 6})


func _front_warehouse(front: InkBatch) -> void:
	_furnish(front, [
		["hanging_lamp", 0.27, {"length": 90.0, "y": 640.0, "color": "cfe4ff"}], ["hanging_lamp", 0.77, {"length": 90.0, "y": 640.0, "color": "cfe4ff"}],
		[["forklift", "conveyor", "crates"][variant % 3], 0.18, {"y": 690.0}], [["pallets", "boxes", "cable_reel"][variant % 3], 0.42, {"y": 676.0}],
		[["crates", "forklift", "conveyor"][variant % 3], 0.63, {"y": 690.0}], [["hook", "crates", "hook"][variant % 3], 0.88, {"y": 680.0, "length": 420.0}],
	])
	life.append(["bird", Vector2(width * 0.5, 100)])


# --- Where they were kept

func _paint_cells() -> void:
	_wall(Color(0.22, 0.25, 0.25), 0.0)
	WallMarks.panels(ink, Rect2(0, 0, width, 610), Color(0.22, 0.25, 0.25), Vector2(190, 74))
	WallMarks.streaks(ink, _rng, Vector2(0, 130), width, 20, Color(0.1, 0.14, 0.12, 0.35))
	_pipes(70, Color(0.45, 0.4, 0.35))
	for i: int in 3:
		var x: float = 90.0 + i * width / 3.0
		InkArt.box(ink, Rect2(x, 220, 330, BACK_EDGE - 220), Color(0.09, 0.1, 0.14), 8.0)
		InkArt.box(ink, Rect2(x + 34, 516, 180, 26), Color(0.35, 0.36, 0.42), 4.0)
		InkArt.box(ink, Rect2(x + 40, 502, 50, 16), Color(0.6, 0.6, 0.58), 3.0)
		match (i + variant) % 4:
			0:
				# Days scratched into the wall, in fives.
				for k: int in 9:
					ink.draw_line(Vector2(x + 60 + k * 15 + int(k / 4.0) * 12, 330), Vector2(x + 58 + k * 15 + int(k / 4.0) * 12, 372), Color(0.8, 0.8, 0.74, 0.8), 3.5)
				ink.draw_line(Vector2(x + 48, 366), Vector2(x + 118, 336), Color(0.8, 0.8, 0.74, 0.8), 3.5)
			1:
				_put("drawings", x + 160, 420, {"count": 3})
			2:
				_put("bunk", x + 170, BACK_EDGE, {"scale": 0.9})
			3:
				WallMarks.graffiti(ink, _rng, Vector2(x + 160, 400), "NOBODY", 38, Color(0.75, 0.72, 0.66))
		for bar: int in 9:
			ink.draw_line(Vector2(x + 20 + bar * 36, 224), Vector2(x + 20 + bar * 36, 612), InkArt.INK, 14.0)
			ink.draw_line(Vector2(x + 20 + bar * 36, 224), Vector2(x + 20 + bar * 36, 612), Color(0.5, 0.53, 0.58), 7.0)
		for y: float in [300.0, 470.0]:
			ink.draw_line(Vector2(x, y), Vector2(x + 330, y), InkArt.INK, 12.0)
		InkArt.box(ink, Rect2(x + 260, 440, 50, 46), Color(0.6, 0.5, 0.28), 4.0)
	_finish_wall()
	for i: int in 3:
		_sign(Vector2(90.0 + i * width / 3.0 + 165, 196), "%02d" % (variant * 3 + i), 34, Color(0.9, 0.9, 0.85), Color(0.3, 0.12, 0.12))
	_floor(Color(0.26, 0.27, 0.29), 200.0)
	InkArt.box(ink, Rect2(width * 0.46, 760, 120, 20), Color(0.1, 0.1, 0.13), 4.0)
	_puddles(4, Color(0.6, 0.8, 0.8))
	_wear(14, Color(0.08, 0.1, 0.1, 0.45))


func _front_cells(front: InkBatch) -> void:
	_furnish(front, [["hanging_lamp", 0.5, {"length": 100.0, "y": 640.0, "color": "ffc890"}], ["chair", 0.3, {"y": 664.0, "fallen": variant % 2 == 0}], ["sink", 0.635, {"y": 640.0}], ["bin", 0.96, {"y": 668.0}]])
	life.append(["drip", Vector2(width * 0.18, 140), 520.0])
	life.append(["drip", Vector2(width * 0.82, 140), 520.0])


# --- The Pit

func _paint_club_hall() -> void:
	_wall(Color(0.27, 0.12, 0.17).lerp(style.walls[variant % style.walls.size()], 0.3), 0.0)
	WallMarks.bricks(ink, _rng, Rect2(0, 130, width, 470), Color(0.27, 0.12, 0.17))
	_pipes(40, Color(0.35, 0.3, 0.36))
	for i: int in 5:
		WallMarks.poster(ink, _rng, Vector2(90 + i * 310 + _rng.randf_range(-20, 20), 190), ["FIGHT NITE", "MABULLET", "BUTCHER", "NO REFUNDS"][(i + variant) % 4], _rng.randf() < 0.3)
	for i: int in 6:
		var x: float = 60.0 + i * width / 6.0
		match (i + variant) % 4:
			0:
				InkArt.box(ink, Rect2(x, 330, 180, BACK_EDGE - 330), Color(0.1, 0.07, 0.1), 7.0)
				InkArt.box(ink, Rect2(x + 50, 296, 80, 26), Color(0.2, 0.08, 0.1), 4.0)
				InkArt.text(ink, Vector2(x + 90, 317), "EXIT" if i % 2 == 0 else "RING", 21, Color(1.0, 0.4, 0.36), 0, 90)
				life.append(["neon", Rect2(x - 4, 326, 188, 292), Color(1.0, 0.25, 0.3), i % 2 == 1])
			1:
				for k: int in 3:
					InkArt.box(ink, Rect2(x + k * 66, 370, 66, BACK_EDGE - 370), Color(0.26, 0.32, 0.4), 5.0)
					for line: int in 3:
						ink.draw_line(Vector2(x + 14 + k * 66, 392 + line * 10), Vector2(x + 52 + k * 66, 392 + line * 10), InkArt.INK, 3.0)
					ink.draw_circle(Vector2(x + 54 + k * 66, 496), 5.0, Color(0.8, 0.7, 0.4))
				ink.draw_line(Vector2(x + 90, 372), Vector2(x + 84, 330), Color(0.7, 0.66, 0.58), 15.0)
			2:
				_put("trophies", x + 90, BACK_EDGE)
			3:
				_put("painting", x + 90, 420, {"width": 170.0, "height": 130.0, "motif": 2})
	_finish_wall()
	_sign(Vector2(width * 0.5, 160), "THE PIT  >>" if variant % 2 == 0 else "LAST CHANCE BAR", 44, Color(1.0, 0.4, 0.4))
	_floor(Color(0.2, 0.16, 0.2), 130.0)
	_wear(16, Color(0.24, 0.06, 0.08, 0.4))
	_puddles(3, Color(1.0, 0.4, 0.45))


func _front_club_hall(front: InkBatch) -> void:
	_furnish(front, [
		["hanging_lamp", 0.3, {"length": 80.0, "y": 640.0, "color": "ff8a80"}], ["hanging_lamp", 0.8, {"length": 80.0, "y": 640.0, "color": "ffc07a"}], ["punch_bag", 0.18, {"y": 640.0}],
		[["bar", "speakers", "gurney"][variant % 3], 0.42, {"y": 650.0, "width": 380.0}], ["scales", 0.62, {"y": 656.0}], [["speakers", "bench", "bar"][variant % 3], 0.88, {"y": 652.0, "width": 300.0}],
	])
	_spectators(front, 3)


## People who stand about and watch, drawn once.
func _spectators(front: InkBatch, count: int) -> void:
	for i: int in count:
		var x: float = width * (0.08 + _rng.randf() * 0.84)
		if is_free(x, 34.0):
			_bystander(front, Vector2(x, 648), Color.from_hsv(_rng.randf(), 0.3, 0.32), _rng.randi() % 3)
			_taken.append(Vector2(x - 40, x + 40))


func _bystander(front: InkBatch, at: Vector2, coat: Color, pose: int) -> void:
	var skin: Color = [Color(0.36, 0.25, 0.2), Color(0.56, 0.42, 0.33), Color(0.46, 0.32, 0.25)][_rng.randi() % 3].darkened(0.15)
	front.draw_colored_polygon(FigureArt._oval(at, Vector2(34, 7)), Color(0, 0, 0, 0.35))
	for x: float in [-11.0, 11.0]:
		front.draw_line(at + Vector2(x * 0.6, -80), at + Vector2(x, -4), InkArt.INK, 19.0)
		front.draw_line(at + Vector2(x * 0.6, -80), at + Vector2(x, -6), coat.darkened(0.45), 12.0)
	InkArt.shape(front, PackedVector2Array([at + Vector2(-22, -148), at + Vector2(22, -148), at + Vector2(25, -72), at + Vector2(-25, -72)]), coat, 4.5)
	front.draw_circle(at + Vector2(2, -168), 20.0, InkArt.INK)
	front.draw_circle(at + Vector2(2, -168), 16.0, skin)
	front.draw_colored_polygon(PackedVector2Array([at + Vector2(-15, -170), at + Vector2(-11, -186), at + Vector2(10, -187), at + Vector2(18, -174)]), InkArt.INK)
	var hand: Vector2 = [Vector2(34, -206), Vector2(28, -112), Vector2(-12, -108)][pose]
	front.draw_line(at + Vector2(19, -138), at + hand, InkArt.INK, 15.0)
	front.draw_line(at + Vector2(19, -138), at + hand, coat.lightened(0.06), 9.0)
	front.draw_circle(at + hand, 8.0, skin)
	if pose == 1:
		InkArt.box(front, Rect2(at + hand + Vector2(-6, -21), Vector2(12, 19)), Color(0.8, 0.6, 0.26), 2.5)


## The crowd stands behind the cage.
func _paint_ring() -> void:
	_wall(Color(0.1, 0.07, 0.12))
	for i: int in 5:
		_put("banner", width * (i + 0.5) / 5.0, 20, {"color": ["6d1626", "2a2238"][i % 2], "scale": 0.8})
	for row: int in 4:
		var y: float = 262.0 + row * 88.0
		InkArt.box(ink, Rect2(-4, y + 84, width + 8, 20), Color(0.16, 0.12, 0.18), 4.0)
		for i: int in int(width / 74.0) + 1:
			var at: Vector2 = Vector2(i * 74.0 + (37.0 if row % 2 == 1 else 0.0) + _rng.randf_range(-9, 9), y + _rng.randf_range(-12, 12))
			var color: Color = Color.from_hsv(_rng.randf(), 0.35, 0.18 + row * 0.07)
			var skin: Color = [Color(0.42, 0.3, 0.24), Color(0.58, 0.43, 0.34), Color(0.32, 0.22, 0.18)][_rng.randi() % 3].darkened(0.5 - row * 0.1)
			InkArt.shape(ink, PackedVector2Array([at + Vector2(-34, 96), at + Vector2(-26, 28), at + Vector2(26, 28), at + Vector2(34, 96)]), color, 3.0)
			ink.draw_circle(at, 25.0, InkArt.INK)
			ink.draw_circle(at, 21.5, skin)
			ink.draw_colored_polygon(PackedVector2Array([at + Vector2(-22, -4), at + Vector2(-15, -24), at + Vector2(13, -25), at + Vector2(23, -6)]), InkArt.INK)
			if _rng.randf() < 0.4:
				ink.draw_line(at + Vector2(24, 40), at + Vector2(38, -46), InkArt.INK, 19.0)
				ink.draw_line(at + Vector2(24, 40), at + Vector2(38, -46), color, 13.0)
				ink.draw_circle(at + Vector2(38, -50), 11.0, skin)
			elif _rng.randf() < 0.4:
				ink.draw_colored_polygon(FigureArt._oval(at + Vector2(2, 9), Vector2(8, 6)), InkArt.INK)
			if _rng.randf() < 0.06:
				life.append(["blink", at + Vector2(0, 14), Color(1.0, 1.0, 0.95)])
	_veil(1.3)
	for i: int in int(width / 46.0) + 1:
		ink.draw_line(Vector2(i * 46.0, 180), Vector2(i * 46.0 + 46, 612), Color(0.75, 0.78, 0.85, 0.32), 3.0)
		ink.draw_line(Vector2(i * 46.0 + 46, 180), Vector2(i * 46.0, 612), Color(0.75, 0.78, 0.85, 0.32), 3.0)
	for i: int in 5:
		InkArt.box(ink, Rect2(i * width / 4.0 - 10, 160, 20, BACK_EDGE - 160), Color(0.6, 0.15, 0.17), 5.0)
	InkArt.box(ink, Rect2(-4, 160, width + 8, 18), Color(0.6, 0.15, 0.17), 5.0)
	_floor(Color(0.5, 0.44, 0.37), 0.0)
	ink.draw_arc(Vector2(width * 0.5, 840), 300.0, 0.0, TAU, 40, Color(0.6, 0.12, 0.14, 0.35), 16.0)
	InkArt.text(ink, Vector2(width * 0.5, 960), "THE PIT", 90, Color(0.6, 0.12, 0.14, 0.4), 0, 900)
	for i: int in 9:
		ink.draw_colored_polygon(FigureArt._oval(Vector2(_rng.randf_range(0, width), _rng.randf_range(680, 1030)), Vector2(_rng.randf_range(20, 70), 9)), Color(0.35, 0.12, 0.1, 0.35))
	for x: float in [width * 0.2, width * 0.5, width * 0.8]:
		ink.draw_colored_polygon(PackedVector2Array([Vector2(x - 24, -400), Vector2(x + 24, -400), Vector2(x + 250, 900), Vector2(x - 250, 900)]), Color(1.0, 0.92, 0.7, 0.07))


# --- Steelworks

func _paint_foundry() -> void:
	_wall(Color(0.25, 0.15, 0.14), 64.0)
	for i: int in 5:
		var x: float = width * (i + 0.5) / 5.0
		InkArt.box(ink, Rect2(x - 60, 150, 120, 56), Color(1.0, 0.55, 0.2, 0.5), 4.0)
		ink.draw_line(Vector2(x, 150), Vector2(x, 206), InkArt.INK, 4.0)
	_pipes(60, Color(0.5, 0.32, 0.2))
	for i: int in 2:
		var x: float = 160.0 + i * width * 0.5
		if (variant + i) % 3 == 2:
			_put("press", x + 120, BACK_EDGE)
			_put("control_desk", x + 330, BACK_EDGE)
			_put("gears", x + 330, 370)
			continue
		InkArt.glow(ink, Vector2(x + 200, 430), 330.0, Color(1.0, 0.45, 0.1, 0.5))
		InkArt.box(ink, Rect2(x, 230, 400, BACK_EDGE - 230), Color(0.3, 0.27, 0.3), 7.0)
		WallMarks.bricks(ink, _rng, Rect2(x + 8, 240, 384, 360), Color(0.3, 0.27, 0.3))
		InkArt.shape(ink, PackedVector2Array([Vector2(x + 70, 560), Vector2(x + 70, 400), Vector2(x + 130, 330), Vector2(x + 270, 330), Vector2(x + 330, 400), Vector2(x + 330, 560)]), Color(1.0, 0.5, 0.12), 8.0)
		ink.draw_colored_polygon(PackedVector2Array([Vector2(x + 110, 556), Vector2(x + 120, 440), Vector2(x + 190, 380), Vector2(x + 285, 450), Vector2(x + 290, 556)]), Color(1.0, 0.88, 0.4))
		life.append(["fire", Vector2(x + 200, 560), 1.9])
		InkArt.box(ink, Rect2(x + 56, 556, 290, 18), Color(0.4, 0.38, 0.4), 4.0)
		ink.draw_line(Vector2(x + 200, 230), Vector2(x + 200, -400), InkArt.INK, 66.0)
		ink.draw_line(Vector2(x + 200, 230), Vector2(x + 200, -400), Color(0.38, 0.33, 0.36), 52.0)
		for k: int in 4:
			ink.draw_line(Vector2(x + 172, 20 + k * 58), Vector2(x + 228, 20 + k * 58), InkArt.INK, 7.0)
	# The crane rail under the roof.
	InkArt.box(ink, Rect2(-4, 124, width + 8, 24), Color(0.7, 0.48, 0.16), 5.0)
	_finish_wall(0.7)
	_floor(Color(0.23, 0.19, 0.2), 150.0)
	# A channel of slag glows in the floor.
	InkArt.box(ink, Rect2(-4, 672, width + 8, 22), Color(0.95, 0.42, 0.1), 5.0)
	ink.draw_line(Vector2(0, 683), Vector2(width, 683), Color(1.0, 0.8, 0.35), 6.0)
	for i: int in int(width / 60.0):
		ink.draw_line(Vector2(i * 60.0, 670), Vector2(i * 60.0, 696), Color(0.14, 0.11, 0.13), 7.0)
	for i: int in 6:
		ink.draw_colored_polygon(FigureArt._oval(Vector2(_rng.randf_range(80, width - 80), _rng.randf_range(720, 1040)), Vector2(110, 14)), Color(1.0, 0.5, 0.15, 0.13))
	_wear(12, Color(0.08, 0.05, 0.06, 0.5), 710.0)


func _front_foundry(front: InkBatch) -> void:
	life.append(["swing", Vector2(width * 0.47, 146), 120.0, "hook", Color.WHITE])
	InteriorKit.paint(front, Vector2(width * (0.48 if variant % 2 == 0 else 0.96), 420), "ladle", variant, {"scale": 0.8}, life)
	life.append(["sparks", Vector2(width * 0.36, 520)])
	life.append(["steam", Vector2(width * 0.72, 640), 1.2])
	_furnish(front, [["pallets", 0.06, {"y": 664.0}], ["cable_reel", 0.53, {"y": 662.0}], ["crates", 0.94, {"y": 664.0, "words": "INGOTS"}]])


# --- Police annex

func _paint_records() -> void:
	_wall(Color(0.34, 0.4, 0.4), 0.0)
	ink.draw_rect(Rect2(0, 430, width, 186), Color(0.24, 0.3, 0.31))
	ink.draw_line(Vector2(0, 430), Vector2(width, 430), Color(0.16, 0.21, 0.23), 8.0)
	var x: float = 40.0
	var index: int = variant
	while x < width - 340.0:
		match index % 4 if x < width - 480.0 else 1:
			0, 2:
				var count: int = 4
				for k: int in count:
					PropArt.paint(ink, Transform2D(0.0, Vector2(1.15, 1.15), 0.0, Vector2(x + 60 + k * 112, 614)), "cabinet", _rng.randf() < 0.5)
					ink.draw_set_transform_matrix(Transform2D.IDENTITY)
					InkArt.box(ink, Rect2(x + 16 + k * 112, 372 + (k % 2) * 14, 74, 48 - (k % 2) * 14), Color(0.62, 0.48, 0.32), 3.5)
				x += count * 112.0 + 20.0
			1:
				_put("window", x + 160, 300, {"width": 260.0, "height": 200.0, "rain": style.is_wet})
				PropArt.paint(ink, Transform2D(0.0, Vector2(1.1, 1.1), 0.0, Vector2(x + 160, 614)), "desk", false)
				ink.draw_set_transform_matrix(Transform2D.IDENTITY)
				life.append(["screen", Rect2(x + 108, 452, 62, 44), Color(0.5, 0.9, 0.75)])
				InkArt.box(ink, Rect2(x + 100, 444, 78, 60), Color(0.7, 0.7, 0.64), 4.0)
				x += 330.0
			3:
				_put("case_board", x + 190, 300)
				_put("cooler", x + 60, BACK_EDGE)
				_put("chair", x + 210, BACK_EDGE)
				x += 380.0
		index += 1
	_finish_wall()
	_sign(Vector2(width * 0.5, 120), "RECORDS %s" % ["A-F", "G-M", "N-S", "T-Z"][variant % 4], 40, Color(0.95, 0.95, 0.9), Color(0.15, 0.22, 0.4))
	_floor(Color(0.31, 0.35, 0.39), 110.0)
	_skirting(Color(0.2, 0.25, 0.28))
	_wear(8, Color(0.14, 0.17, 0.2, 0.35))
	StreetKit._litter(ink, _rng, Vector2(width * 0.5, 720), 14)


func _front_records(front: InkBatch) -> void:
	_furnish(front, [["hanging_lamp", 0.22, {"length": 90.0, "y": 640.0, "color": "dcefff"}], ["hanging_lamp", 0.78, {"length": 90.0, "y": 640.0, "color": "dcefff"}], ["boxes", 0.34, {"y": 668.0}], ["ladder", 0.62, {"y": 664.0, "height": 300.0}], ["boxes", 0.9, {"y": 670.0}]])


func _paint_corridor() -> void:
	_wall(Color(0.2, 0.25, 0.38), 0.0)
	WallMarks.panels(ink, Rect2(0, 100, width, 250), Color(0.2, 0.25, 0.38), Vector2(260, 9999))
	ink.draw_rect(Rect2(0, 360, width, 256), Color(0.13, 0.17, 0.29))
	ink.draw_line(Vector2(0, 360), Vector2(width, 360), Color(0.85, 0.75, 0.35), 8.0)
	var names: Array = ["HOMICIDE", "EVIDENCE", "BRIEFING", "ARMOURY", "CELLS", "COMMANDER HAYES"]
	for i: int in 3:
		var x: float = 130.0 + i * width / 3.0
		if (variant + i) % 5 == 4:
			_put("case_board", x + 130, 330, {"width": 300.0})
			_put("chair", x + 60, BACK_EDGE)
			_put("chair", x + 180, BACK_EDGE)
			continue
		InkArt.box(ink, Rect2(x - 14, 240, 228, BACK_EDGE - 240), Color(0.3, 0.24, 0.2), 5.0)
		InkArt.box(ink, Rect2(x, 254, 200, BACK_EDGE - 254), Color(0.42, 0.32, 0.26), 5.0)
		var lit: bool = _rng.randf() < 0.55
		InkArt.box(ink, Rect2(x + 36, 285, 128, 100), Color(0.86, 0.9, 0.8) if lit else Color(0.2, 0.27, 0.34), 5.0)
		if lit:
			ink.draw_circle(Vector2(x + 110, 344), 16.0, Color(InkArt.INK, 0.55))
			ink.draw_rect(Rect2(x + 88, 360, 46, 25), Color(InkArt.INK, 0.55))
			for k: int in 8:
				ink.draw_line(Vector2(x + 38, 292 + k * 12), Vector2(x + 162, 292 + k * 12), Color(0.4, 0.42, 0.42, 0.5), 3.0)
		ink.draw_circle(Vector2(x + 172, 450), 9.0, Color(0.9, 0.78, 0.4))
		InkArt.box(ink, Rect2(x + 40, 576, 120, 18), Color(0.7, 0.6, 0.36), 3.0)
	# Wanted sheets between the doors.
	for i: int in 3:
		var x: float = 130.0 + i * width / 3.0 + 256.0
		for k: int in 2:
			WallMarks.poster(ink, _rng, Vector2(x + k * 92, 384), ["WANTED", "MISSING", "REWARD"][(i + k) % 3], _rng.randf() < 0.2)
	_finish_wall()
	for i: int in 3:
		if (variant + i) % 5 != 4:
			_sign(Vector2(130.0 + i * width / 3.0 + 100, 222), names[(variant + i) % 6], 24, Color(0.92, 0.92, 0.9), Color(0.1, 0.13, 0.25))
	_floor(Color(0.38, 0.4, 0.45), 0.0)
	for row: int in 4:
		for i: int in int(width / 120.0) + 1:
			if (i + row) % 2 == 0:
				var y: float = [622.0, 690.0, 790.0, 930.0][row]
				var end: float = [690.0, 790.0, 930.0, 1080.0][row]
				ink.draw_colored_polygon(PackedVector2Array([Vector2(i * 120 - (y - 616) * 0.3, y), Vector2(i * 120 + 120 - (y - 616) * 0.3, y), Vector2(i * 120 + 120 - (end - 616) * 0.3, end), Vector2(i * 120 - (end - 616) * 0.3, end)]), Color(0.28, 0.3, 0.36, 0.55))
	_skirting(Color(0.1, 0.13, 0.22))
	for x: float in [width * 0.18, width * 0.5, width * 0.82]:
		InkArt.box(ink, Rect2(x - 100, 60, 200, 22), Color(0.95, 1.0, 1.0), 4.0)
		life.append(["lamp", Vector2(x, 90), Color(0.8, 0.95, 1.0), x > width * 0.7])


func _front_corridor(front: InkBatch) -> void:
	var kinds: Array = [["vending", {"y": 652.0, "words": "COFFEE", "color": "4a3a34"}], ["bench", {"y": 660.0}], ["cooler", {"y": 650.0}], ["planter", {"y": 656.0}], ["flag", {"y": 654.0}], ["boxes", {"y": 664.0}]]
	for i: int in 3:
		var entry: Array = kinds[(variant + i * 2) % kinds.size()]
		var x: float = 130.0 + i * width / 3.0 + 330.0
		if is_free(x, 50.0):
			set_piece(front, entry[0], x, entry[1])


# --- Casino

func _paint_casino() -> void:
	_wall(Color(0.34, 0.08, 0.14), 0.0)
	for i: int in int(width / 60.0):
		for row: int in 7:
			var at: Vector2 = Vector2(i * 60.0 + (30.0 if row % 2 == 1 else 0.0), 110 + row * 70)
			ink.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -15), at + Vector2(10, 0), at + Vector2(0, 15), at + Vector2(-10, 0)]), Color(0.6, 0.24, 0.24, 0.3))
	InkArt.box(ink, Rect2(-4, 92, width + 8, 16), Color(0.8, 0.62, 0.3), 4.0)
	for i: int in 4:
		var x: float = i * width / 4.0
		match (i + variant) % 4:
			0:
				_put("slots", x + 205, BACK_EDGE, {"count": 3})
				InkArt.text(ink, Vector2(x + 205, 330), "JACKPOT", 44, Color(1.0, 0.85, 0.45), 8, 320)
				life.append(["neon", Rect2(x + 60, 284, 290, 64), Color(1.0, 0.75, 0.3), true])
			1:
				_put("painting", x + 205, 320, {"width": 240.0, "height": 190.0})
				_put("sofa", x + 205, BACK_EDGE, {"scale": 0.85})
			2:
				_put("bar", x + 205, BACK_EDGE, {"width": 320.0, "color": "ffb45a"})
			3:
				_put("curtain", x + 120, BACK_EDGE, {"width": 110.0, "height": 500.0})
				_put("curtain", x + 300, BACK_EDGE, {"width": 110.0, "height": 500.0})
				_put("statue", x + 210, BACK_EDGE, {"color": "c9a24e"})
		InkArt.box(ink, Rect2(x - 26, -400, 52, BACK_EDGE + 400), Color(0.76, 0.6, 0.3), 5.0)
		ink.draw_rect(Rect2(x - 26, -400, 15, BACK_EDGE + 400), Color(0.54, 0.38, 0.2))
		for y: float in [104.0, 560.0]:
			InkArt.box(ink, Rect2(x - 38, y, 76, 26), Color(0.86, 0.7, 0.38), 4.5)
	_finish_wall(0.7)
	_floor(Color(0.4, 0.1, 0.17), 0.0)
	for i: int in int(width / 160.0) + 1:
		for row: int in 4:
			var at: Vector2 = Vector2(i * 160.0 + row * 60, [660, 740, 850, 990][row])
			var size: Vector2 = Vector2(44 + row * 9, 11 + row * 4)
			ink.draw_colored_polygon(PackedVector2Array([at - Vector2(size.x, 0), at - Vector2(0, size.y), at + Vector2(size.x, 0), at + Vector2(0, size.y)]), Color(0.84, 0.62, 0.26, 0.45))
			ink.draw_colored_polygon(PackedVector2Array([at - Vector2(size.x * 0.5, 0), at - Vector2(0, size.y * 0.5), at + Vector2(size.x * 0.5, 0), at + Vector2(0, size.y * 0.5)]), Color(0.24, 0.05, 0.12, 0.7))


func _front_casino(front: InkBatch) -> void:
	_furnish(front, [["chandelier", 0.3, {"y": 90.0}], ["chandelier", 0.8, {"y": 90.0}]])
	_taken.clear()
	_furnish(front, [[["roulette", "table_card_", "rope_posts"][variant % 3], 0.5, {"y": 676.0}], ["planter", 0.02, {"y": 660.0}], ["rope_posts", 0.86, {"y": 664.0}]].filter(func(row: Array) -> bool: return not row[0].ends_with("_")))
	_spectators(front, 3)


func _paint_vault() -> void:
	_wall(Color(0.28, 0.3, 0.36), 0.0)
	var has_door: bool = variant % 2 == 0
	for column: int in int(width / 66.0):
		for row: int in 7:
			var x: float = column * 66.0
			if has_door and x > width * 0.34 and x < width * 0.62:
				continue
			var brass: Color = Color(0.5, 0.46, 0.36).darkened(_rng.randf_range(0, 0.25))
			if _rng.randf() < 0.07:
				# Somebody was here first.
				InkArt.box(ink, Rect2(x + 4, 120 + row * 68, 58, 60), Color(0.06, 0.06, 0.1), 3.0)
				InkArt.shape(ink, PackedVector2Array([Vector2(x + 4, 120 + row * 68), Vector2(x - 16, 130 + row * 68), Vector2(x - 16, 184 + row * 68), Vector2(x + 4, 180 + row * 68)]), brass, 3.0)
				continue
			InkArt.box(ink, Rect2(x + 4, 120 + row * 68, 58, 60), brass, 3.0)
			ink.draw_circle(Vector2(x + 33, 154 + row * 68), 6.0, InkArt.INK)
			ink.draw_rect(Rect2(x + 20, 130 + row * 68, 26, 8), Color(0.86, 0.82, 0.7))
	if has_door:
		_vault_door(Vector2(width * 0.5, 380))
	_finish_wall(0.7)
	_floor(Color(0.36, 0.37, 0.42), 100.0)
	for i: int in int(width / 100.0):
		ink.draw_colored_polygon(PackedVector2Array([Vector2(i * 100, 650), Vector2(i * 100 + 50, 650), Vector2(i * 100 + 40, 664), Vector2(i * 100 - 10, 664)]), Color(0.86, 0.7, 0.3, 0.5))


func _vault_door(middle: Vector2) -> void:
	ink.draw_circle(middle, 226.0, InkArt.INK)
	ink.draw_circle(middle, 216.0, Color(0.46, 0.49, 0.56))
	ink.draw_circle(middle, 160.0, InkArt.INK)
	ink.draw_circle(middle, 154.0, Color(0.38, 0.41, 0.48))
	for i: int in 12:
		var at: Vector2 = middle + Vector2.from_angle(TAU * i / 12.0) * 188.0
		ink.draw_circle(at, 16.0, InkArt.INK)
		ink.draw_circle(at, 12.0, Color(0.82, 0.68, 0.35))
	life.append(["gear", middle + Vector2(0, 104), 27.0, 0.5, Color(0.62, 0.52, 0.32)])
	for i: int in 5:
		ink.draw_line(middle, middle + Vector2.from_angle(TAU * i / 5.0) * 88.0, InkArt.INK, 22.0)
		ink.draw_line(middle, middle + Vector2.from_angle(TAU * i / 5.0) * 84.0, Color(0.74, 0.76, 0.82), 12.0)
		ink.draw_circle(middle + Vector2.from_angle(TAU * i / 5.0) * 88.0, 14.0, Color(0.82, 0.68, 0.35))
	ink.draw_circle(middle, 22.0, InkArt.INK)
	ink.draw_arc(middle, 206.0, -2.6, -1.4, 12, Color(1, 1, 1, 0.3), 8.0)


func _front_vault(front: InkBatch) -> void:
	_furnish(front, [["gold", 0.14, {"y": 660.0}], ["safe", 0.3, {"y": 660.0, "open": true}], ["cart", 0.68, {"y": 668.0}], ["gold", 0.84, {"y": 664.0, "scale": 0.8}]])
	life.append(["scan", Vector2(width * 0.5, 0), Color(1.0, 0.3, 0.25)])


func _paint_lounge() -> void:
	_wall(Color(0.16, 0.13, 0.26), 0.0)
	for i: int in 3:
		var x: float = 60.0 + i * width / 3.0
		_put("window", x + 200, 286, {"width": 380.0, "height": 330.0, "frame": "8a6a38", "sky": "1a1638"})
		for side: float in [x - 14.0, x + 414.0]:
			_put("curtain", side, 540, {"width": 74.0, "height": 470.0, "color": "5c1a30"})
	_finish_wall(0.7)
	_floor(Color(0.27, 0.14, 0.25), 0.0)
	for i: int in int(width / 130.0) + 1:
		ink.draw_line(Vector2(i * 130.0, BACK_EDGE), Vector2(i * 130.0 - 170, 1080), Color(0.7, 0.5, 0.3, 0.2), 6.0)
	_skirting(Color(0.62, 0.48, 0.26))
	_sign(Vector2(width * 0.5, 66), "PRIVATE TABLES", 34, Color(1.0, 0.82, 0.4), Color(0.2, 0.07, 0.16))


func _front_lounge(front: InkBatch) -> void:
	_furnish(front, [["chandelier", 0.5, {"y": 120.0}]])
	_taken.clear()
	_furnish(front, [["piano" if variant % 2 == 0 else "bar", 0.18, {"y": 660.0, "width": 340.0, "color": "c48aff"}], ["sofa", 0.5, {"y": 660.0, "color": "3a2a5c"}], ["roulette", 0.8, {"y": 668.0}]])
	_spectators(front, 2)


# --- The Fortress

func _paint_bunker() -> void:
	var stone: Color = Color(0.25, 0.28, 0.27)
	_wall(stone, 0.0)
	WallMarks.panels(ink, Rect2(0, 60, width, 550), stone, Vector2(236, 125))
	for i: int in 24:
		ink.draw_circle(Vector2(_rng.randi_range(0, int(width / 118.0)) * 118.0 + 18, 78 + _rng.randi_range(0, 4) * 125), 5.0, Color(InkArt.INK, 0.55))
	WallMarks.streaks(ink, _rng, Vector2(0, 110), width, 16, Color(0.1, 0.14, 0.12, 0.4))
	_pipes(20, Color(0.36, 0.42, 0.38))
	match variant % 4:
		0:
			_blast_door(width * 0.28)
			_put("monitors", width * 0.72, BACK_EDGE)
		1:
			_put("gun_rack", width * 0.18, BACK_EDGE)
			_put("gun_rack", width * 0.36, BACK_EDGE)
			_put("map_table", width * 0.7, BACK_EDGE)
			_put("big_screen", width * 0.7, 330, {"width": 340.0, "height": 150.0, "color": "7dffb0"})
		2:
			_put("servers", width * 0.24, BACK_EDGE, {"count": 5})
			_blast_door(width * 0.74)
		3:
			_put("bunk", width * 0.18, BACK_EDGE)
			_put("bunk", width * 0.38, BACK_EDGE)
			_put("wall_fan", width * 0.66, 350, {"size": 92.0})
			_put("workbench", width * 0.86, BACK_EDGE)
	_finish_wall()
	_sign(Vector2(width * 0.5, 190), "SECTOR %d" % (variant % 7 + 1), 44, Color(0.85, 0.95, 0.85), Color(0.16, 0.2, 0.18))
	_floor(Color(0.28, 0.3, 0.31), 180.0)
	ink.draw_line(Vector2(0, 690), Vector2(width, 690), Color(0.9, 0.3, 0.2, 0.5), 8.0)
	ink.draw_line(Vector2(0, 706), Vector2(width, 706), Color(0.9, 0.74, 0.2, 0.5), 8.0)
	_puddles(3, Color(0.7, 0.9, 0.8))
	_wear(12, Color(0.08, 0.1, 0.1, 0.45), 720.0)


func _blast_door(x: float) -> void:
	InkArt.box(ink, Rect2(x - 140, 236, 280, BACK_EDGE - 236), Color(0.34, 0.38, 0.36), 9.0)
	for side: float in [-1.0, 1.0]:
		InkArt.box(ink, Rect2(x + (0 if side > 0 else -120), 256, 120, BACK_EDGE - 256), Color(0.4, 0.44, 0.42), 6.0)
		for i: int in 3:
			ink.draw_line(Vector2(x + side * 18, 310 + i * 90), Vector2(x + side * 106, 310 + i * 90), InkArt.INK, 9.0)
	for i: int in 7:
		ink.draw_colored_polygon(PackedVector2Array([Vector2(x - 118 + i * 36, 580), Vector2(x - 100 + i * 36, 580), Vector2(x - 112 + i * 36, 612), Vector2(x - 118 + maxf(i * 36 - 12, 0), 612)]), Color(0.92, 0.74, 0.2))
	ink.draw_circle(Vector2(x, 420), 34.0, InkArt.INK)
	ink.draw_circle(Vector2(x, 420), 27.0, Color(0.6, 0.62, 0.6))
	for i: int in 3:
		ink.draw_line(Vector2(x, 420) + Vector2.from_angle(i * PI / 3.0) * 27.0, Vector2(x, 420) - Vector2.from_angle(i * PI / 3.0) * 27.0, InkArt.INK, 6.0)
	life.append(["hazard", Vector2(x, 208), Color(1.0, 0.24, 0.16)])


func _front_bunker(front: InkBatch) -> void:
	_furnish(front, [["hanging_lamp", 0.5, {"length": 60.0, "y": 640.0, "color": "e8ffd8"}], ["crates", 0.08, {"y": 666.0, "words": "7.62"}], ["sandbags", 0.54, {"y": 668.0}], ["cable_reel", 0.95, {"y": 668.0}]])
	StreetKit.paint(front, Vector2(width * 0.62, 130), "camera", variant, style, {}, life)
	life.append(["steam", Vector2(width * 0.6, 96), 0.8])


# --- Where Mabullet and Victor began

func _paint_garage() -> void:
	var brick: Color = Color(0.38, 0.26, 0.19)
	_wall(brick, 0.0)
	WallMarks.bricks(ink, _rng, Rect2(0, 60, width, 540), brick)
	match variant % 3:
		0:
			_garage_door(90.0)
			_put("workbench", 90.0 + 640.0, BACK_EDGE)
			_garage_door(90.0 + width * 0.5)
		1:
			_put("workbench", width * 0.16, BACK_EDGE)
			_put("window", width * 0.42, 330, {"width": 300.0, "height": 190.0, "rain": style.is_wet})
			_put("shelf", width * 0.76, BACK_EDGE, {"width": 440.0, "rows": 4})
		2:
			_garage_door(90.0)
			_put("big_screen", width * 0.52, 330, {"width": 130.0, "height": 90.0, "color": "ff9a5a"})
			_put("sofa", width * 0.52, BACK_EDGE, {"color": "4a5a44", "scale": 0.9})
			_put("painting", width * 0.72, 330, {"width": 150.0, "height": 110.0, "motif": 0})
			_put("workbench", width * 0.86, BACK_EDGE)
	WallMarks.drainpipe(ink, width * 0.985, -20, 590, Color(0.44, 0.4, 0.38))
	_finish_wall()
	_sign(Vector2(width * 0.5, 150), "CROSS & M.  AUTO REPAIR" if variant % 2 == 0 else "WE FIX WHAT OTHERS BREAK", 40, Color(0.95, 0.85, 0.6), Color(0.35, 0.12, 0.12))
	_floor(Color(0.31, 0.29, 0.29), 220.0)
	for i: int in 5:
		ink.draw_colored_polygon(FigureArt._oval(Vector2(_rng.randf_range(100, width - 100), _rng.randf_range(700, 1030)), Vector2(_rng.randf_range(50, 110), 16)), Color(0.08, 0.07, 0.1, 0.55))
	_wear(12, Color(0.1, 0.08, 0.1, 0.4))


func _garage_door(x: float) -> void:
	InkArt.box(ink, Rect2(x - 12, 178, 494, BACK_EDGE - 178), Color(0.3, 0.2, 0.16), 5.0)
	InkArt.box(ink, Rect2(x, 190, 470, BACK_EDGE - 190), Color(0.46, 0.49, 0.52), 7.0)
	for k: int in 9:
		ink.draw_line(Vector2(x, 235 + k * 42), Vector2(x + 470, 235 + k * 42), Color(InkArt.INK, 0.6), 5.0)
	for k: int in 4:
		InkArt.box(ink, Rect2(x + 30 + k * 108, 244, 86, 28), Color(0.16, 0.2, 0.32), 3.5)
	WallMarks.streaks(ink, _rng, Vector2(x + 8, 196), 450, 6, Color(0.4, 0.24, 0.16, 0.35))
	InkArt.text(ink, Vector2(x + 235, 440), "KEEP CLEAR", 44, Color(0.75, 0.2, 0.18, 0.7), 0, 460)


func _front_garage(front: InkBatch) -> void:
	_furnish(front, [["hanging_lamp", 0.25, {"length": 90.0, "y": 640.0}], ["hanging_lamp", 0.75, {"length": 90.0, "y": 640.0}]])
	_taken.clear()
	super.paint_front(front)
	_furnish(front, [["car_lift" if variant % 3 == 1 else "tyres", 0.36, {"y": 676.0, "seed": variant}], ["tyres", 0.6, {"y": 664.0}], ["bike" if variant % 2 == 0 else "cart", 0.9, {"y": 690.0}]])


# --- The Don's tower

func _paint_lobby() -> void:
	_wall(Color(0.5, 0.47, 0.46), 0.0)
	WallMarks.panels(ink, Rect2(0, 60, width, 540), Color(0.5, 0.47, 0.46), Vector2(width / 8.0, 180))
	for i: int in 5:
		# Veins in the marble.
		var line: PackedVector2Array = [Vector2(_rng.randf() * width, 80)]
		for k: int in 6:
			line.append(line[-1] + Vector2(_rng.randf_range(-40, 60), 80))
		ink.draw_polyline(line, Color(1, 1, 1, 0.13), 4.0)
	for i: int in 4:
		var x: float = 40.0 + i * width / 4.0
		match (i + variant) % 4:
			0, 2:
				InkArt.box(ink, Rect2(x + 118, 198, 234, BACK_EDGE - 198), Color(0.34, 0.27, 0.2), 5.0)
				InkArt.box(ink, Rect2(x + 130, 210, 210, 400), Color(0.62, 0.48, 0.25), 7.0)
				ink.draw_line(Vector2(x + 235, 214), Vector2(x + 235, 608), InkArt.INK, 6.0)
				for side: float in [170.0, 300.0]:
					ink.draw_arc(Vector2(x + side, 400), 34.0, 0.0, TAU, 20, Color(0.86, 0.7, 0.4), 6.0)
				InkArt.box(ink, Rect2(x + 190, 158, 90, 32), Color(0.12, 0.1, 0.12), 4.0)
				InkArt.text(ink, Vector2(x + 235, 184), str(30 + _rng.randi() % 20), 26, Color(1.0, 0.4, 0.3), 0, 90.0)
			1:
				_put("banner", x + 235, 170, {"scale": 1.25})
			3:
				_put("painting", x + 235, 330, {"width": 180.0, "height": 230.0, "motif": 1})
				_put("sofa", x + 235, BACK_EDGE, {"scale": 0.75})
	for i: int in 4:
		var x: float = 40.0 + i * width / 4.0
		InkArt.box(ink, Rect2(x, -400, 74, BACK_EDGE + 400), Color(0.68, 0.65, 0.61), 6.0)
		ink.draw_rect(Rect2(x, -400, 22, BACK_EDGE + 400), Color(0.46, 0.42, 0.45))
		for k: int in 3:
			ink.draw_line(Vector2(x + 30 + k * 13, -400), Vector2(x + 30 + k * 13, 560), Color(InkArt.INK, 0.16), 4.0)
		InkArt.box(ink, Rect2(x - 14, 556, 102, 60), Color(0.58, 0.54, 0.52), 5.0)
		InkArt.box(ink, Rect2(x - 12, 88, 98, 34), Color(0.8, 0.64, 0.34), 5.0)
	_finish_wall(0.7)
	_floor(Color(0.46, 0.44, 0.46), 0.0)
	for i: int in int(width / 200.0) + 1:
		for row: int in 3:
			if (i + row) % 2 == 0:
				var y: float = 640.0 + row * 140.0
				ink.draw_colored_polygon(PackedVector2Array([Vector2(i * 200 - row * 60, y), Vector2(i * 200 + 200 - row * 60, y), Vector2(i * 200 + 140 - row * 60, y + 140), Vector2(i * 200 - 60 - row * 60, y + 140)]), Color(0.2, 0.18, 0.22, 0.45))
	# Polished stone mirrors the columns.
	for i: int in 4:
		ink.draw_rect(Rect2(40.0 + i * width / 4.0, 620, 74, 150), Color(1, 1, 1, 0.07))


func _front_lobby(front: InkBatch) -> void:
	_furnish(front, [["chandelier", 0.5, {"y": 70.0, "scale": 1.3}]])
	_taken.clear()
	_furnish(front, [["statue", 0.2, {"y": 656.0}], ["planter", 0.37, {"y": 660.0}], ["rope_posts", 0.56, {"y": 660.0}], ["statue", 0.94, {"y": 656.0, "flip": true}]])


func _paint_penthouse() -> void:
	ink.draw_polygon(PackedVector2Array([Vector2(0, -400), Vector2(width, -400), Vector2(width, BACK_EDGE), Vector2(0, BACK_EDGE)]), PackedColorArray([Color(0.09, 0.07, 0.2), Color(0.09, 0.07, 0.2), Color(0.42, 0.2, 0.32), Color(0.42, 0.2, 0.32)]))
	var solid: bool = variant % 3 == 2
	for layer: int in 3:
		var x: float = 0.0
		while x < width:
			var size: float = minf(_rng.randf_range(70, 160), width - x)
			var top: float = _rng.randf_range(210, 390) + layer * 84.0
			ink.draw_rect(Rect2(x, top, size + 1.0, BACK_EDGE - top), [Color(0.28, 0.18, 0.36), Color(0.2, 0.13, 0.28), Color(0.12, 0.09, 0.2)][layer])
			if _rng.randf() < 0.3:
				ink.draw_line(Vector2(x + size * 0.5, top), Vector2(x + size * 0.5, top - 50), Color(0.2, 0.13, 0.28), 5.0)
			for i: int in 6:
				ink.draw_rect(Rect2(x + 10 + _rng.randf() * maxf(size - 30, 1.0), top + 16 + _rng.randi_range(0, 8) * 24, 8, 12), Color(1.0, 0.8, 0.45, 0.25 + layer * 0.2))
			x += size
	if solid:
		# A panelled wall between two windows.
		var wood: Color = Color(0.34, 0.2, 0.17)
		InkArt.box(ink, Rect2(width * 0.25, -400, width * 0.5, BACK_EDGE + 400), wood, 6.0)
		for i: int in 4:
			InkArt.box(ink, Rect2(width * 0.25 + 20 + i * width * 0.122, 90, width * 0.105, 500), wood.lightened(0.05), 4.0)
		_put("fireplace", width * 0.5, BACK_EDGE)
		_put("painting", width * 0.5, 190, {"width": 230.0, "height": 150.0, "motif": 1})
		_put("bookcase", width * 0.33, BACK_EDGE, {"width": 200.0})
		_put("bookcase", width * 0.67, BACK_EDGE, {"width": 200.0})
	for i: int in 5:
		if solid and i == 2:
			continue
		InkArt.box(ink, Rect2(i * width / 4.0 - 14, -400, 28, BACK_EDGE + 400), Color(0.7, 0.55, 0.3), 5.0)
	InkArt.box(ink, Rect2(-4, 40, width + 8, 26), Color(0.7, 0.55, 0.3), 5.0)
	for i: int in 4:
		if not (solid and i in [1, 2]):
			ink.draw_colored_polygon(PackedVector2Array([Vector2(i * width / 4.0 + 60, 612), Vector2(i * width / 4.0 + 190, 70), Vector2(i * width / 4.0 + 250, 70), Vector2(i * width / 4.0 + 120, 612)]), Color(1, 1, 1, 0.05))
	_finish_wall(0.6)
	_floor(Color(0.45, 0.32, 0.27), 0.0)
	# Parquet.
	for i: int in int(width / 100.0) + 2:
		for row: int in 4:
			var y: float = [620.0, 690.0, 790.0, 930.0][row]
			var end: float = [690.0, 790.0, 930.0, 1080.0][row]
			ink.draw_line(Vector2(i * 100 + (50 if row % 2 == 1 else 0) - (y - 616) * 0.3, y), Vector2(i * 100 + (50 if row % 2 == 1 else 0) - (end - 616) * 0.3, end), Color(InkArt.INK, 0.24), 3.0)
	_skirting(Color(0.72, 0.68, 0.62))
	var rug: Rect2 = Rect2(width * 0.12, 760, width * 0.76, 200)
	for step: Array in [[0.0, Color(0.5, 0.1, 0.16)], [18.0, Color(0.74, 0.54, 0.28)], [30.0, Color(0.42, 0.08, 0.14)]]:
		var inner: Rect2 = rug.grow(-step[0])
		InkArt.shape(ink, PackedVector2Array([inner.position + Vector2(50, 0), Vector2(inner.end.x, inner.position.y), inner.end - Vector2(50, 0), Vector2(inner.position.x, inner.end.y)]), step[1], 5.0 if step[0] == 0.0 else 0.0)


func _front_penthouse(front: InkBatch) -> void:
	_furnish(front, [["chandelier", 0.5, {"y": 60.0, "scale": 1.2}]])
	_taken.clear()
	match variant % 3:
		0:
			_furnish(front, [["statue", 0.1, {"y": 654.0}], ["dining", 0.46, {"y": 676.0}], ["planter", 0.84, {"y": 658.0}]])
		1:
			_furnish(front, [["piano", 0.24, {"y": 668.0}], ["sofa", 0.56, {"y": 660.0, "color": "7a2a3a"}], ["statue", 0.88, {"y": 654.0, "color": "c9a24e"}]])
		2:
			_furnish(front, [["planter", 0.08, {"y": 658.0}], ["chair", 0.42, {"y": 664.0}], ["planter", 0.92, {"y": 658.0}]])


func _fire(front: InkBatch) -> void:
	front.draw_rect(Rect2(0, -400, width, 1016), Color(0.75, 0.18, 0.02, 0.2))
	var x: float = 0.0
	var index: int = 0
	while x < width:
		var size: float = _rng.randf_range(60, 130)
		# Only every third one throws light: large see-through circles are the dearest thing to draw.
		life.append(["fire", Vector2(x + size * 0.5, 634), _rng.randf_range(1.6, 3.6), index % 3 == 0])
		index += 1
		x += size * _rng.randf_range(1.3, 2.6)

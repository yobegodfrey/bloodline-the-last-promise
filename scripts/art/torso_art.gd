class_name TorsoArt
extends RefCounted
## Draws the chest and what is worn on it, with the hip at the origin and up toward -y.

const BODY: Array[Vector2] = [
	Vector2(-15, 10), Vector2(-17, -10), Vector2(-25, -36), Vector2(-33, -58), Vector2(-30, -74), Vector2(-14, -86),
	Vector2(10, -87), Vector2(25, -79), Vector2(33, -63), Vector2(30, -42), Vector2(19, -12), Vector2(17, 10),
]
const SOFT_BODY: Array[Vector2] = [
	Vector2(-20, 12), Vector2(-18, -14), Vector2(-20, -44), Vector2(-24, -64), Vector2(-18, -78), Vector2(-6, -84),
	Vector2(10, -84), Vector2(20, -78), Vector2(24, -62), Vector2(20, -42), Vector2(18, -14), Vector2(20, 12),
]


static func paint(canvas: InkBatch, place: Transform2D, look: FigureLook, flash: float = 0.0) -> void:
	canvas.draw_set_transform_matrix(place)
	var b: float = look.bulk
	var body: PackedVector2Array = _get_body(look)
	var is_bare: bool = look.straps and look.bare_arms and not look.vest
	var color: Color = FigureArt.lit(look.skin if is_bare else look.top, flash)
	FigureArt.solid(canvas, body, color, Vector2(-21 * b, 3), 3.8)
	if is_bare:
		_muscles(canvas, b)
	if look.vest:
		_vest(canvas, look, color, flash)
	elif look.suit:
		_suit(canvas, look, flash)
	elif look.coat:
		_coat(canvas, look, flash)
	elif not is_bare:
		_shirt(canvas, look, flash)
	if look.apron:
		_apron(canvas, look, flash)
	if look.straps:
		for ends: Array in [[Vector2(-24, -80), Vector2(17, -8)], [Vector2(24, -78), Vector2(-15, -6)]]:
			canvas.draw_line(ends[0] * Vector2(b, 1), ends[1] * Vector2(b, 1), InkArt.INK, 12.0)
			canvas.draw_line(ends[0] * Vector2(b, 1), ends[1] * Vector2(b, 1), FigureArt.lit(Color(0.36, 0.24, 0.16), flash), 7.0)
		canvas.draw_circle(Vector2(1 * b, -42), 7.0, InkArt.INK)
		canvas.draw_circle(Vector2(1 * b, -42), 4.8, FigureArt.lit(look.accent, flash))
	if look.chains:
		var links: PackedVector2Array = [Vector2(-18 * b, -76), Vector2(-9 * b, -56), Vector2(5 * b, -48), Vector2(17 * b, -58), Vector2(22 * b, -76)]
		canvas.draw_polyline(links, InkArt.INK, 8.0)
		canvas.draw_polyline(links, FigureArt.lit(look.accent, flash), 4.5)
	# Worn over the heart: on the far side of the chest when he looks right, on the near one when he looks left.
	var heart: float = -23.0 * b if FigureArt.faces_left else 14.0 * b
	if look.medals:
		for i: int in 3:
			canvas.draw_rect(Rect2(heart + i * 5, -62, 4, 9), FigureArt.lit([Color(0.85, 0.2, 0.2), Color(0.95, 0.8, 0.3), Color(0.3, 0.5, 0.85)][i], flash))
			canvas.draw_circle(Vector2(heart + 2.0 * b + i * 5, -51), 2.6, FigureArt.lit(Color(0.95, 0.8, 0.35), flash))
	if look.flower:
		var flower: Vector2 = Vector2(-16.0 * b if FigureArt.faces_left else 21.0 * b, -62)
		canvas.draw_circle(flower, 6.0, InkArt.INK)
		canvas.draw_circle(flower, 4.5, FigureArt.lit(look.accent, flash))
	# Belt.
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(-17 * b, -3), Vector2(18 * b, -4), Vector2(18 * b, 6), Vector2(-17 * b, 7)]), InkArt.INK)
	FigureArt.solid(canvas, PackedVector2Array([Vector2(4 * b, -5), Vector2(4 * b + 12, -5), Vector2(4 * b + 12, 7), Vector2(4 * b, 7)]), FigureArt.lit(Color(0.78, 0.7, 0.5), flash), Vector2(-5, 3), 1.8)


## Collars, fur and scarves cover the jaw line, so they are drawn after the head.
static func paint_collar(canvas: InkBatch, look: FigureLook, flash: float) -> void:
	var b: float = look.bulk
	if FigureLook.has_color(look.fur):
		var tufts: PackedVector2Array = []
		for i: int in 13:
			var share: float = i / 12.0
			tufts.append(Vector2(lerpf(-31, 30, share) * b, -74 - sin(share * PI) * 11.0 - (7.0 if i % 2 == 0 else 0.0)))
		for i: int in 13:
			var share: float = 1.0 - i / 12.0
			tufts.append(Vector2(lerpf(-29, 27, share) * b, -60 - sin(share * PI) * 8.0 + (8.0 if i % 2 == 0 else 0.0)))
		FigureArt.solid(canvas, tufts, FigureArt.lit(look.fur, flash), Vector2(-9, 6), 3.0)
	elif FigureLook.has_color(look.scarf):
		FigureArt.solid(canvas, PackedVector2Array([
			Vector2(-22 * b, -74), Vector2(-17 * b, -90), Vector2(2, -86), Vector2(20 * b, -91), Vector2(25 * b, -76), Vector2(14 * b, -66), Vector2(-9 * b, -63),
		]), FigureArt.lit(look.scarf, flash), Vector2(-9, 6), 3.0)
		FigureArt.stroke(canvas, Vector2(19 * b, -82), Vector2(-7 * b, -73), 4.0)
	elif look.collar:
		FigureArt.solid(canvas, PackedVector2Array([Vector2(-23 * b, -70), Vector2(-22 * b, -99), Vector2(-9 * b, -88), Vector2(-3 * b, -72), Vector2(-9 * b, -62)]), FigureArt.lit(look.top.lightened(0.06), flash), Vector2(-6, 2), 3.0)
		FigureArt.solid(canvas, PackedVector2Array([Vector2(26 * b, -70), Vector2(27 * b, -92), Vector2(17 * b, -84), Vector2(10 * b, -70), Vector2(15 * b, -60)]), FigureArt.lit(look.top, flash), Vector2(-5, 2), 3.0)


static func _get_body(look: FigureLook) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for point: Vector2 in SOFT_BODY if look.soft else BODY:
		points.append(Vector2(point.x * look.bulk, point.y))
	return points


static func _muscles(canvas: InkBatch, b: float) -> void:
	FigureArt.stroke(canvas, Vector2(26 * b, -52), Vector2(3 * b, -46), 5.0)
	FigureArt.stroke(canvas, Vector2(-20 * b, -50), Vector2(0, -46), 4.0)
	FigureArt.stroke(canvas, Vector2(4 * b, -74), Vector2(4 * b, -12), 3.0)
	for y: float in [-34.0, -22.0]:
		FigureArt.stroke(canvas, Vector2(14 * b, y), Vector2(-4 * b, y + 2), 2.8)


static func _shirt(canvas: InkBatch, look: FigureLook, flash: float) -> void:
	var b: float = look.bulk
	if look.soft:
		canvas.draw_line(Vector2(3 * b, -80), Vector2(4 * b, 8), InkArt.INK, 2.4)
		return
	# A band across the chest and folds that pull toward the belt.
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(-28 * b, -52), Vector2(32 * b, -58), Vector2(30 * b, -46), Vector2(-24 * b, -40)]), Color(FigureArt.lit(look.accent, flash), 0.95))
	FigureArt.stroke(canvas, Vector2(17 * b, -8), Vector2(6 * b, -34), 4.5)
	FigureArt.stroke(canvas, Vector2(-13 * b, -8), Vector2(-3 * b, -28), 4.0)
	FigureArt.stroke(canvas, Vector2(-10 * b, -84), Vector2(6 * b, -68), 4.0)
	FigureArt.stroke(canvas, Vector2(22 * b, -80), Vector2(6 * b, -68), 4.0)


static func _vest(canvas: InkBatch, look: FigureLook, color: Color, flash: float) -> void:
	var b: float = look.bulk
	# An open neck, a zip and pouches.
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(-6 * b, -87), Vector2(17 * b, -84), Vector2(9 * b, -56)]), FigureArt.lit(look.skin.darkened(0.15) if look.bare_arms else look.top.darkened(0.5), flash))
	canvas.draw_polyline(PackedVector2Array([Vector2(-7 * b, -87), Vector2(9 * b, -56), Vector2(18 * b, -84)]), InkArt.INK, 3.6)
	canvas.draw_line(Vector2(9 * b, -56), Vector2(8 * b, 0), InkArt.INK, 3.2)
	var plate: Color = color.lightened(0.09)
	FigureArt.solid(canvas, PackedVector2Array([Vector2(12 * b, -50), Vector2(28 * b, -52), Vector2(25 * b, -33), Vector2(12 * b, -31)]), plate, Vector2(-6, 5), 2.4)
	FigureArt.solid(canvas, PackedVector2Array([Vector2(12 * b, -26), Vector2(22 * b, -27), Vector2(18 * b, -10), Vector2(12 * b, -9)]), plate, Vector2(-5, 5), 2.4)
	FigureArt.solid(canvas, PackedVector2Array([Vector2(-15 * b, -48), Vector2(4 * b, -48), Vector2(4 * b, -31), Vector2(-13 * b, -31)]), plate, Vector2(-6, 5), 2.4)
	if FigureArt.faces_left:
		# On this side hangs the radio.
		FigureArt.solid(canvas, PackedVector2Array([Vector2(-20 * b, -70), Vector2(-9 * b, -71), Vector2(-8 * b, -51), Vector2(-19 * b, -50)]), Color(0.16, 0.17, 0.2), Vector2(-4, 3), 2.2)
		canvas.draw_line(Vector2(-18 * b, -70), Vector2(-20 * b, -88), InkArt.INK, 3.4)
		canvas.draw_circle(Vector2(-12 * b, -65), 1.8, Color(0.95, 0.3, 0.2))
		return
	canvas.draw_line(Vector2(-24 * b, -80), Vector2(-18 * b, -54), InkArt.INK, 9.0)
	canvas.draw_line(Vector2(-24 * b, -80), Vector2(-18 * b, -54), FigureArt.lit(color.lightened(0.2), flash), 4.5)


static func _suit(canvas: InkBatch, look: FigureLook, flash: float) -> void:
	var b: float = look.bulk
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(-1 * b, -87), Vector2(21 * b, -83), Vector2(12 * b, -30)]), FigureArt.lit(Color(0.93, 0.91, 0.86), flash))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(8 * b, -82), Vector2(14 * b, -82), Vector2(16 * b, -46), Vector2(12 * b, -35), Vector2(8 * b, -46)]), FigureArt.lit(look.accent, flash))
	# Broad, sharp lapels.
	var cloth: Color = FigureArt.lit(look.top.lightened(0.1), flash)
	FigureArt.solid(canvas, PackedVector2Array([Vector2(-10 * b, -87), Vector2(0, -87), Vector2(12 * b, -29), Vector2(-7 * b, -52), Vector2(-1 * b, -58), Vector2(-13 * b, -66)]), cloth, Vector2(-5, 2), 2.6)
	FigureArt.solid(canvas, PackedVector2Array([Vector2(20 * b, -84), Vector2(27 * b, -79), Vector2(28 * b, -66), Vector2(21 * b, -60), Vector2(24 * b, -54), Vector2(12 * b, -29)]), cloth, Vector2(-4, 2), 2.6)
	canvas.draw_line(Vector2(12 * b, -29), Vector2(11 * b, 2), InkArt.INK, 3.0)
	canvas.draw_circle(Vector2(6 * b, -18), 2.8, InkArt.INK)
	if FigureArt.faces_left:
		# A handkerchief over the heart.
		canvas.draw_line(Vector2(-22 * b, -54), Vector2(-10 * b, -55), InkArt.INK, 3.0)
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(-20 * b, -55), Vector2(-17 * b, -62), Vector2(-15 * b, -57), Vector2(-12 * b, -62), Vector2(-11 * b, -56)]), FigureArt.lit(Color(0.93, 0.91, 0.86), flash))


static func _coat(canvas: InkBatch, look: FigureLook, flash: float) -> void:
	var b: float = look.bulk
	if look.soft:
		canvas.draw_line(Vector2(5 * b, -82), Vector2(6 * b, 10), InkArt.INK, 2.4)
		for y: float in [-60.0, -38.0, -16.0]:
			canvas.draw_circle(Vector2(11 * b, y), 3.0, InkArt.INK)
		return
	# Worn open over a dark shirt.
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(-3 * b, -87), Vector2(19 * b, -84), Vector2(16 * b, -40), Vector2(14 * b, 4), Vector2(3 * b, 4), Vector2(1 * b, -40)]), FigureArt.lit(look.top.darkened(0.62), flash))
	canvas.draw_polyline(PackedVector2Array([Vector2(-4 * b, -87), Vector2(1 * b, -40), Vector2(3 * b, 4)]), InkArt.INK, 3.4)
	canvas.draw_polyline(PackedVector2Array([Vector2(20 * b, -84), Vector2(16 * b, -40), Vector2(14 * b, 4)]), InkArt.INK, 3.4)
	FigureArt.stroke(canvas, Vector2(-14 * b, -14), Vector2(-6 * b, -44), 4.5)
	if FigureArt.faces_left:
		# The other side of the coat: a flap with a button instead of the slit.
		canvas.draw_polyline(PackedVector2Array([Vector2(-23 * b, -30), Vector2(-8 * b, -27), Vector2(-9 * b, -18), Vector2(-22 * b, -20)]), InkArt.INK, 2.6)
		canvas.draw_circle(Vector2(-15 * b, -23), 2.0, InkArt.INK)
	else:
		canvas.draw_line(Vector2(-22 * b, -28), Vector2(-7 * b, -24), InkArt.INK, 3.0)


static func _apron(canvas: InkBatch, look: FigureLook, flash: float) -> void:
	var b: float = look.bulk
	var cloth: Color = FigureArt.lit(look.accent.lightened(0.2), flash)
	FigureArt.solid(canvas, PackedVector2Array([Vector2(-6 * b, -64), Vector2(24 * b, -66), Vector2(23 * b, -10), Vector2(24 * b, 34), Vector2(12 * b, 28), Vector2(2 * b, 38), Vector2(-12 * b, 30), Vector2(-11 * b, -12)]), cloth, Vector2(-13 * b, 3), 3.0)
	canvas.draw_line(Vector2(-6 * b, -64), Vector2(-14 * b, -84), InkArt.INK, 4.0)
	canvas.draw_line(Vector2(23 * b, -66), Vector2(20 * b, -82), InkArt.INK, 4.0)

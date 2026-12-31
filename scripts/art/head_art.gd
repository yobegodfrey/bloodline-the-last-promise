class_name HeadArt
extends RefCounted
## Draws a head of radius 1 around the origin, turned three quarters to the right.

const LINE: float = 0.085
## Brow tilt (positive is angry), eye height, mouth curve (positive smiles), mouth opening.
const MOODS: Dictionary = {
	&"neutral": [0.05, 0.1, 0.0, 0.0], &"determined": [0.13, 0.085, -0.04, 0.0], &"happy": [-0.04, 0.12, 0.13, 0.09],
	&"laughing": [-0.05, 0.0, 0.15, 0.19], &"tender": [-0.07, 0.09, 0.08, 0.0], &"worried": [-0.13, 0.15, -0.08, 0.06],
	&"sad": [-0.15, 0.09, -0.11, 0.0], &"angry": [0.2, 0.085, -0.12, 0.17], &"shocked": [-0.1, 0.19, -0.04, 0.22],
}
## Size of a shining eye and of the light around it.
const GLOW_CORE: float = 0.19
const GLOW: float = 0.5
const FACE: Array[Vector2] = [
	Vector2(-0.25, -1.0), Vector2(0.4, -0.98), Vector2(0.74, -0.62), Vector2(0.77, -0.2), Vector2(0.87, 0.06), Vector2(0.78, 0.38),
	Vector2(0.73, 0.78), Vector2(0.5, 1.08), Vector2(0.08, 1.12), Vector2(-0.36, 0.88), Vector2(-0.62, 0.42), Vector2(-0.78, -0.05), Vector2(-0.8, -0.55), Vector2(-0.6, -0.88),
]
const SOFT_FACE: Array[Vector2] = [
	Vector2(-0.1, -1.0), Vector2(0.45, -0.9), Vector2(0.78, -0.5), Vector2(0.82, 0.05), Vector2(0.76, 0.42),
	Vector2(0.54, 0.8), Vector2(0.25, 0.97), Vector2(-0.12, 0.92), Vector2(-0.52, 0.68), Vector2(-0.78, 0.2), Vector2(-0.84, -0.3), Vector2(-0.62, -0.78),
]
const CAP: Array[Vector2] = [
	Vector2(-0.84, 0.1), Vector2(-0.95, -0.45), Vector2(-0.68, -0.98), Vector2(-0.08, -1.2), Vector2(0.52, -1.08), Vector2(0.84, -0.58),
	Vector2(0.55, -0.66), Vector2(0.1, -0.7), Vector2(-0.35, -0.6), Vector2(-0.52, -0.24), Vector2(-0.6, 0.12),
]


## The middle of both eyes, the near one first. Faces are drawn here, and so is anything that shines from them.
const EYES: Array[Vector2] = [Vector2(0.09, -0.09), Vector2(0.57, -0.1)]
const VISOR_EYES: Array[Vector2] = [Vector2(0.1, -0.12), Vector2(0.58, -0.12)]


static func get_face(look: FigureLook = null) -> PackedVector2Array:
	return InkArt.smooth(PackedVector2Array(SOFT_FACE)) if look != null and look.soft else PackedVector2Array(FACE)


static func paint(canvas: InkBatch, look: FigureLook, mood: StringName, flash: float) -> void:
	var seen: Array = Blinker.read(mood)
	mood = seen[0]
	var skin: Color = FigureArt.lit(look.skin, flash)
	var hair: Color = FigureArt.lit(look.hair_color, flash)
	_back_hair(canvas, look, hair, flash)
	FigureArt.solid(canvas, PackedVector2Array([Vector2(-0.9, -0.2), Vector2(-0.7, -0.22), Vector2(-0.6, 0.3), Vector2(-0.74, 0.38), Vector2(-0.9, 0.12)]), skin.darkened(0.15), Vector2(-0.08, 0), 0.07, 0.0)
	FigureArt.solid(canvas, get_face(look), skin, Vector2(-0.95, 0.1) if not look.soft else Vector2(-1.15, 0.05), 0.12)
	if not look.soft:
		# The hollow under the cheekbone.
		FigureArt.stroke(canvas, Vector2(-0.36, 0.2), Vector2(0.06, 0.52), 0.13, FigureArt.deep(skin))
	if look.beard:
		_beard(canvas, FigureArt.lit(look.beard_color, flash) if FigureLook.has_color(look.beard_color) else hair)
	if look.mask:
		_mask(canvas, look, flash)
	_eyes(canvas, look, skin, mood, flash, seen[1])
	if not look.mask:
		_nose_and_mouth(canvas, look, skin, mood, seen[2])
	_front_hair(canvas, look, hair, flash)
	_extras(canvas, look, flash)


## Eyes that shine in the dark, drawn over the eyes of a head in `place`. They turn, grow and blink with it.
static func paint_glow(canvas: InkBatch, place: Transform2D, look: FigureLook, color: Color, openness: float) -> void:
	for eye: Vector2 in get_eyes(look, place.determinant() < 0.0):
		canvas.draw_set_transform_matrix(place * Transform2D(0.0, Vector2(1.0, openness), 0.0, eye))
		canvas.draw_circle(Vector2.ZERO, GLOW, Color(color, color.a * 0.25))
		canvas.draw_circle(Vector2.ZERO, GLOW_CORE, color)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


## The eyes that can be seen. A patch is always on his left eye: the far one when he looks right, the near one when he looks
## left.
static func get_eyes(look: FigureLook, is_left: bool = false) -> Array[Vector2]:
	if FigureLook.has_color(look.visor):
		return VISOR_EYES
	return [EYES[1 if is_left else 0]] if look.eyepatch else EYES


static func _beard(canvas: InkBatch, hair: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(-0.66, 0.1), Vector2(-0.48, 0.3), Vector2(-0.2, 0.52), Vector2(0.06, 0.5), Vector2(0.18, 0.36), Vector2(0.5, 0.34), Vector2(0.72, 0.42),
		Vector2(0.8, 0.5), Vector2(0.72, 0.9), Vector2(0.54, 1.22), Vector2(0.1, 1.26), Vector2(-0.38, 0.94), Vector2(-0.62, 0.5),
	]), hair)
	for i: int in 3:
		FigureArt.stroke(canvas, Vector2(-0.3 + i * 0.24, 0.72), Vector2(-0.16 + i * 0.24, 1.04), 0.07, hair.lightened(0.16))


static func _mask(canvas: InkBatch, look: FigureLook, flash: float) -> void:
	var shape: PackedVector2Array = [
		Vector2(-0.74, 0.02), Vector2(-0.1, 0.16), Vector2(0.44, 0.02), Vector2(0.88, 0.08), Vector2(0.78, 0.74), Vector2(0.52, 1.14), Vector2(0.06, 1.17), Vector2(-0.4, 0.9), Vector2(-0.64, 0.42),
	]
	if look.grille:
		FigureArt.solid(canvas, shape, FigureArt.lit(Color(0.62, 0.62, 0.66), flash), Vector2(-0.7, 0.05), 0.09)
		for i: int in 4:
			canvas.draw_line(Vector2(0.02 + i * 0.2, 0.3), Vector2(0.02 + i * 0.17, 0.94), InkArt.INK, 0.09)
		return
	FigureArt.solid(canvas, shape, FigureArt.lit(look.top.darkened(0.35), flash), Vector2(-0.72, 0.05), 0.09)
	FigureArt.stroke(canvas, Vector2(0.74, 0.18), Vector2(0.1, 0.46), 0.07)
	FigureArt.stroke(canvas, Vector2(0.7, 0.62), Vector2(0.06, 0.66), 0.07)


static func _eyes(canvas: InkBatch, look: FigureLook, skin: Color, mood: StringName, flash: float, openness: float = 1.0) -> void:
	var face: Array = MOODS.get(mood, MOODS[&"neutral"])
	if FigureLook.has_color(look.visor):
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(-0.4, -0.32), Vector2(0.8, -0.34), Vector2(0.84, 0.08), Vector2(-0.34, 0.1)]), InkArt.INK)
		for eye: Vector2 in VISOR_EYES:
			canvas.draw_circle(eye, 0.2, Color(look.visor, 0.35))
			canvas.draw_circle(eye, 0.12, look.visor.lerp(Color.WHITE, 0.35))
		return
	if not look.soft:
		# Heavy brows throw the eyes into shadow.
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(-0.16, -0.3), Vector2(0.34, -0.2), Vector2(0.76, -0.3), Vector2(0.74, 0.02), Vector2(0.4, 0.04), Vector2(0.3, -0.02), Vector2(-0.1, 0.06)]), FigureArt.deep(skin))
	var eye_size: float = 1.35 if look.soft else 1.0
	for eye: Vector2 in EYES:
		var is_near: bool = eye.x < 0.3
		var inner: float = 1.0 if is_near else -1.0
		var width: float = (0.17 if is_near else 0.14) * lerpf(1.0, eye_size, 0.4)
		var height: float = face[1] * eye_size
		if look.eyepatch and is_near and FigureArt.faces_left:
			canvas.draw_line(Vector2(-0.8, -0.02), Vector2(0.8, -0.5), InkArt.INK, 0.1)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-0.16, -0.24), Vector2(0.32, -0.32), Vector2(0.32, 0.08), Vector2(0.1, 0.2), Vector2(-0.12, 0.08)]), InkArt.INK)
			continue
		if look.eyepatch and not is_near and not FigureArt.faces_left:
			canvas.draw_line(Vector2(-0.8, -0.5), Vector2(0.8, -0.16), InkArt.INK, 0.1)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(0.36, -0.3), Vector2(0.78, -0.26), Vector2(0.74, 0.1), Vector2(0.52, 0.18), Vector2(0.36, 0.02)]), InkArt.INK)
			continue
		if height <= 0.0:
			canvas.draw_arc(eye + Vector2(0, 0.06), width, PI * 1.1, PI * 1.9, 8, InkArt.INK, LINE)
		elif openness <= 0.0:
			# The lid, in the colour of the skin, with the lashes where the eye was.
			var lid: Color = skin.darkened(0.2)
			canvas.draw_colored_polygon(FigureArt._oval(eye, Vector2(width, height * 0.9)), lid)
			canvas.draw_arc(eye + Vector2(0, -height * 0.55), width * 1.05, PI * 0.18, PI * 0.82, 8, InkArt.INK, LINE)
		else:
			height *= openness
			var white: PackedVector2Array = FigureArt._oval(eye, Vector2(width, height)) if look.soft else PackedVector2Array([
				eye + Vector2(-width, -height * (0.2 + inner * 0.5)), eye + Vector2(width, -height * (0.2 - inner * 0.5)), eye + Vector2(width * 0.7, height), eye + Vector2(-width * 0.7, height),
			])
			canvas.draw_colored_polygon(white, FigureArt.lit(Color(0.98, 0.95, 0.88), flash))
			canvas.draw_circle(eye + Vector2(0.04, 0.02), minf(height * 0.82, 0.14 if look.soft else 0.085), InkArt.INK)
			if look.soft:
				canvas.draw_circle(eye + Vector2(0.07, -0.03), 0.04, Color.WHITE)
				canvas.draw_line(eye + Vector2(-width, -height * 0.7), eye + Vector2(width, -height * 0.8), InkArt.INK, LINE)
		var brow: Vector2 = eye + Vector2(0, -0.26 if look.soft else -0.2)
		var tilt: float = (minf(face[0], 0.02) if look.soft else face[0]) * inner
		if look.soft:
			canvas.draw_line(brow + Vector2(-0.18, -tilt), brow + Vector2(0.18, tilt), InkArt.INK, LINE * 1.2)
		else:
			var outer: Vector2 = brow + Vector2(-0.25 * inner, -face[0])
			var middle: Vector2 = brow + Vector2(0.22 * inner, face[0])
			canvas.draw_colored_polygon(PackedVector2Array([outer, middle + Vector2(0, -0.13), middle + Vector2(0, 0.06), outer + Vector2(0.02 * inner, 0.07)]), look.hair_color.darkened(0.5) if look.hair_color.v > 0.7 else InkArt.INK)
	if look.brow_scar:
		# Through his left brow, so it is close to us when he looks left.
		if FigureArt.faces_left:
			FigureArt.stroke(canvas, Vector2(0.24, -0.64), Vector2(0.0, 0.18), 0.12, skin.lightened(0.42))
		else:
			FigureArt.stroke(canvas, Vector2(0.7, -0.62), Vector2(0.5, 0.16), 0.1, skin.lightened(0.42))
	if look.glasses:
		for x: float in [0.09, 0.57]:
			if not look.soft and look.suit:
				canvas.draw_circle(Vector2(x, -0.08), 0.23, InkArt.INK)
				canvas.draw_line(Vector2(x - 0.1, -0.2), Vector2(x + 0.06, -0.04), Color(1, 1, 1, 0.55), 0.07)
			else:
				canvas.draw_arc(Vector2(x, -0.08), 0.22, 0.0, TAU, 14, InkArt.INK, LINE * 0.8)
		canvas.draw_line(Vector2(-0.14, -0.1), Vector2(-0.74, -0.16), InkArt.INK, LINE * 0.7)


## `talk` is how far the mouth is open while he speaks, or -1.
static func _nose_and_mouth(canvas: InkBatch, look: FigureLook, skin: Color, mood: StringName, talk: float = -1.0) -> void:
	var face: Array = MOODS.get(mood, MOODS[&"neutral"])
	if talk >= 0.0:
		face = [face[0], face[1], face[2], 0.05 + 0.24 * talk]
	if look.soft:
		canvas.draw_polyline(PackedVector2Array([Vector2(0.4, 0.04), Vector2(0.5, 0.24), Vector2(0.36, 0.28)]), FigureArt.deep(skin), LINE)
	else:
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(0.34, -0.12), Vector2(0.44, 0.06), Vector2(0.55, 0.3), Vector2(0.4, 0.36), Vector2(0.22, 0.3)]), FigureArt.deep(skin))
		FigureArt.stroke(canvas, Vector2(0.56, 0.3), Vector2(0.24, 0.36), 0.08)
	var mouth: Vector2 = Vector2(0.38, 0.62)
	var curve: float = face[2]
	if face[3] > 0.03:
		var open: PackedVector2Array = [
			mouth + Vector2(-0.28, -curve), mouth + Vector2(0, -curve * 0.3 - 0.03), mouth + Vector2(0.27, -curve),
			mouth + Vector2(0.19, face[3] + maxf(-curve, 0.0)), mouth + Vector2(-0.17, face[3] + maxf(-curve, 0.0)),
		]
		canvas.draw_colored_polygon(open, Color(0.24, 0.05, 0.07))
		# Teeth, clenched in anger and bared in laughter.
		canvas.draw_line(mouth + Vector2(-0.2, -curve * 0.5 + 0.03), mouth + Vector2(0.21, -curve * 0.5 + 0.03), Color(0.97, 0.94, 0.86), 0.09)
		if mood == &"angry":
			canvas.draw_line(mouth + Vector2(-0.13, face[3] + 0.06), mouth + Vector2(0.15, face[3] + 0.06), Color(0.97, 0.94, 0.86), 0.08)
	else:
		var lips: Color = InkArt.INK if not look.beard else skin.lightened(0.12)
		canvas.draw_polyline(PackedVector2Array([mouth + Vector2(-0.25, -curve), mouth + Vector2(0, curve * 0.4), mouth + Vector2(0.24, -curve)]), lips, LINE)
		if not look.soft and not look.beard:
			FigureArt.stroke(canvas, mouth + Vector2(0.14, 0.15), mouth + Vector2(-0.12, 0.16), 0.07, FigureArt.deep(skin))


static func _back_hair(canvas: InkBatch, look: FigureLook, hair: Color, flash: float) -> void:
	match look.hair:
		FigureLook.Hair.LOCS:
			# Bound high at the crown, then falling in thick ropes with brass rings.
			for i: int in 6:
				var root: Vector2 = Vector2(-0.5 - i * 0.07, -0.98 + i * 0.12)
				var bend: Vector2 = Vector2(-1.2 - i * 0.03, -1.0 + i * 0.26)
				var end: Vector2 = Vector2(-1.62 + i * 0.16, 0.12 + i * 0.22)
				canvas.draw_polyline(PackedVector2Array([root, bend, end]), InkArt.INK, 0.37)
			for i: int in 6:
				var root: Vector2 = Vector2(-0.5 - i * 0.07, -0.98 + i * 0.12)
				var bend: Vector2 = Vector2(-1.2 - i * 0.03, -1.0 + i * 0.26)
				var end: Vector2 = Vector2(-1.62 + i * 0.16, 0.12 + i * 0.22)
				canvas.draw_polyline(PackedVector2Array([root, bend, end]), hair.lightened(0.05 if i % 2 == 0 else 0.16), 0.2)
				if i % 2 == 1:
					canvas.draw_line(bend.lerp(end, 0.55), bend.lerp(end, 0.72), FigureArt.lit(Color(0.88, 0.66, 0.28), flash), 0.24)
		FigureLook.Hair.PUFFS:
			for at: Vector2 in [Vector2(-0.8, -0.72), Vector2(0.62, -0.92)]:
				canvas.draw_circle(at, 0.52, InkArt.INK)
				canvas.draw_circle(at, 0.43, hair)
				canvas.draw_circle(at + Vector2(0.1, -0.12), 0.16, hair.lightened(0.14))
		FigureLook.Hair.HOOD:
			FigureArt.solid(canvas, PackedVector2Array([
				Vector2(-0.3, -1.42), Vector2(0.5, -1.3), Vector2(1.0, -0.62), Vector2(0.92, 0.3), Vector2(0.62, 1.1), Vector2(-0.4, 1.35), Vector2(-1.1, 0.9), Vector2(-1.3, 0.1), Vector2(-1.12, -0.86),
			]), FigureArt.lit(look.top.darkened(0.12), flash), Vector2(-0.8, 0.1), 0.12)


static func _front_hair(canvas: InkBatch, look: FigureLook, hair: Color, flash: float) -> void:
	var dark: Vector2 = Vector2(-0.5, 0.14)
	match look.hair:
		FigureLook.Hair.LOCS:
			# Shaved at the side, with the ropes drawn back over the top.
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-0.8, 0.1), Vector2(-0.88, -0.5), Vector2(-0.55, -0.62), Vector2(-0.4, -0.3), Vector2(-0.56, 0.14)]), hair.lerp(FigureArt.lit(look.skin, flash), 0.35))
			FigureArt.solid(canvas, PackedVector2Array([Vector2(-0.94, -0.42), Vector2(-0.78, -1.02), Vector2(-0.12, -1.28), Vector2(0.52, -1.18), Vector2(0.86, -0.72), Vector2(0.62, -0.6), Vector2(0.1, -0.62), Vector2(-0.42, -0.5)]), hair, dark, 0.09)
			for i: int in 7:
				# From the hairline over the crown to the tie, each rope lying on the one before.
				var rope: PackedVector2Array = [Vector2(-0.5 + i * 0.2, -0.46 - i * 0.035), Vector2(-0.52 + i * 0.17, -0.78 - i * 0.055), Vector2(-0.62 + i * 0.06, -0.92 - i * 0.05), Vector2(-0.74, -0.88)]
				canvas.draw_polyline(rope, InkArt.INK, 0.27)
				canvas.draw_circle(rope[0], 0.125, InkArt.INK)
				canvas.draw_polyline(rope, hair.lightened(0.06 if i % 2 == 0 else 0.17), 0.15)
				canvas.draw_circle(rope[0], 0.075, hair.lightened(0.06 if i % 2 == 0 else 0.17))
			canvas.draw_line(Vector2(-0.6, -1.12), Vector2(-0.82, -0.56), InkArt.INK, 0.26)
			canvas.draw_line(Vector2(-0.61, -1.08), Vector2(-0.81, -0.6), FigureArt.lit(Color(0.88, 0.66, 0.28), flash), 0.15)
		FigureLook.Hair.SHORT, FigureLook.Hair.PUFFS:
			FigureArt.solid(canvas, PackedVector2Array(CAP), hair, dark, 0.09)
			if look.hair == FigureLook.Hair.PUFFS:
				canvas.draw_line(Vector2(0.0, -1.14), Vector2(0.1, -0.72), hair.lightened(0.25), 0.05)
		FigureLook.Hair.SLICK:
			FigureArt.solid(canvas, PackedVector2Array([
				Vector2(-0.84, 0.2), Vector2(-1.08, 0.0), Vector2(-1.0, -0.6), Vector2(-0.68, -1.06), Vector2(0.0, -1.3), Vector2(0.56, -1.22), Vector2(0.88, -0.84), Vector2(0.62, -0.7), Vector2(0.2, -0.78), Vector2(-0.3, -0.62), Vector2(-0.52, -0.2), Vector2(-0.58, 0.16),
			]), hair, dark, 0.09)
			for i: int in 3:
				canvas.draw_polyline(PackedVector2Array([Vector2(0.62 - i * 0.2, -0.98 + i * 0.06), Vector2(0.0 - i * 0.1, -1.06 + i * 0.12), Vector2(-0.8, -0.52 + i * 0.2)]), hair.lightened(0.32), 0.05)
		FigureLook.Hair.BEANIE:
			FigureArt.solid(canvas, PackedVector2Array([
				Vector2(-0.95, -0.3), Vector2(-1.0, -0.9), Vector2(-0.55, -1.36), Vector2(0.28, -1.34), Vector2(0.8, -0.86), Vector2(0.9, -0.42),
			]), hair, dark, 0.1)
			FigureArt.solid(canvas, PackedVector2Array([Vector2(-1.02, -0.56), Vector2(0.9, -0.72), Vector2(0.94, -0.36), Vector2(-1.0, -0.18)]), hair.lightened(0.15), Vector2(-0.4, 0.12), 0.08)
		FigureLook.Hair.CAP, FigureLook.Hair.PEAKED_CAP:
			var is_officer: bool = look.hair == FigureLook.Hair.PEAKED_CAP
			FigureArt.solid(canvas, PackedVector2Array([
				Vector2(-0.96, -0.32), Vector2(-1.22, -1.0), Vector2(-0.3, -1.46), Vector2(0.8, -1.5), Vector2(1.08, -1.12), Vector2(0.86, -0.42),
			]) if is_officer else PackedVector2Array([
				Vector2(-0.95, -0.28), Vector2(-0.92, -0.88), Vector2(-0.36, -1.26), Vector2(0.42, -1.18), Vector2(0.84, -0.66), Vector2(0.84, -0.4),
			]), hair, dark, 0.1)
			if is_officer:
				canvas.draw_line(Vector2(-0.98, -0.5), Vector2(0.9, -0.68), FigureArt.lit(look.accent, flash), 0.18)
				canvas.draw_circle(Vector2(0.5, -1.06), 0.17, FigureArt.lit(look.accent, flash))
			FigureArt.solid(canvas, PackedVector2Array([Vector2(0.12, -0.54), Vector2(0.86, -0.64), Vector2(1.42, -0.36), Vector2(1.36, -0.24), Vector2(0.24, -0.3)]), hair.darkened(0.35), Vector2(-0.2, 0.1), 0.09)
		FigureLook.Hair.HAT, FigureLook.Hair.TOP_HAT:
			var height: float = 2.3 if look.hair == FigureLook.Hair.TOP_HAT else 1.62
			FigureArt.solid(canvas, PackedVector2Array([
				Vector2(-0.86, -0.6), Vector2(-0.82, -height * 0.92), Vector2(-0.2, -height), Vector2(0.15, -height * 0.93), Vector2(0.6, -height * 0.98), Vector2(0.76, -0.7),
			]), hair, dark, 0.1)
			canvas.draw_line(Vector2(-0.84, -0.86), Vector2(0.75, -0.98), FigureArt.lit(look.accent, flash), 0.2)
			FigureArt.solid(canvas, PackedVector2Array([Vector2(-1.5, -0.36), Vector2(-0.8, -0.74), Vector2(0.75, -0.86), Vector2(1.55, -0.58), Vector2(0.8, -0.46), Vector2(-0.7, -0.34)]), hair.darkened(0.15), Vector2(-0.3, 0.12), 0.1)
		FigureLook.Hair.HARD_HAT:
			FigureArt.solid(canvas, PackedVector2Array([Vector2(-0.98, -0.42), Vector2(-0.94, -0.94), Vector2(-0.42, -1.38), Vector2(0.36, -1.36), Vector2(0.84, -0.9), Vector2(0.92, -0.5)]), hair, dark, 0.1)
			canvas.draw_line(Vector2(-0.2, -1.36), Vector2(0.24, -0.62), hair.darkened(0.3), 0.14)
			FigureArt.solid(canvas, PackedVector2Array([Vector2(-1.1, -0.52), Vector2(0.8, -0.68), Vector2(1.4, -0.44), Vector2(1.34, -0.3), Vector2(-1.08, -0.3)]), hair, Vector2(-0.3, 0.12), 0.09)
		FigureLook.Hair.HOOD:
			FigureArt.solid(canvas, PackedVector2Array([
				Vector2(-0.78, 0.9), Vector2(-1.14, 0.1), Vector2(-0.98, -0.8), Vector2(-0.3, -1.3), Vector2(0.48, -1.2), Vector2(0.94, -0.56), Vector2(0.68, -0.6), Vector2(0.2, -0.76), Vector2(-0.4, -0.62), Vector2(-0.62, 0.0), Vector2(-0.5, 0.62),
			]), FigureArt.lit(look.top.lightened(0.04), flash), Vector2(-0.24, 0.1), 0.1)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(0.72, -0.58), Vector2(0.2, -0.74), Vector2(-0.4, -0.6), Vector2(-0.6, 0.0), Vector2(-0.34, -0.2), Vector2(0.2, -0.46), Vector2(0.72, -0.4)]), InkArt.INK)
		FigureLook.Hair.MOHAWK:
			FigureArt.solid(canvas, PackedVector2Array([
				Vector2(0.66, -0.76), Vector2(0.92, -1.42), Vector2(0.46, -1.28), Vector2(0.34, -1.82), Vector2(-0.06, -1.38), Vector2(-0.4, -1.78),
				Vector2(-0.52, -1.24), Vector2(-1.02, -1.3), Vector2(-0.92, -0.78), Vector2(-1.16, -0.4), Vector2(-0.78, -0.4), Vector2(-0.3, -0.86), Vector2(0.2, -0.94),
			]), hair, Vector2(-0.3, 0.2), 0.1)
		FigureLook.Hair.SPIKES:
			FigureArt.solid(canvas, PackedVector2Array([
				Vector2(-0.6, 0.12), Vector2(-1.3, 0.28), Vector2(-0.98, -0.2), Vector2(-1.5, -0.42), Vector2(-1.0, -0.72), Vector2(-1.2, -1.32), Vector2(-0.56, -1.12), Vector2(-0.3, -1.7), Vector2(0.06, -1.22),
				Vector2(0.6, -1.62), Vector2(0.62, -1.06), Vector2(1.16, -0.92), Vector2(0.72, -0.58), Vector2(0.84, -0.3), Vector2(0.34, -0.66), Vector2(0.3, -0.4), Vector2(-0.1, -0.66), Vector2(-0.46, -0.34),
			]), hair, dark, 0.1)


static func _extras(canvas: InkBatch, look: FigureLook, flash: float) -> void:
	if look.goggles:
		canvas.draw_line(Vector2(-0.95, -0.5), Vector2(0.86, -0.72), InkArt.INK, 0.24)
		for x: float in [0.16, 0.62]:
			canvas.draw_circle(Vector2(x, -0.68), 0.27, InkArt.INK)
			canvas.draw_circle(Vector2(x, -0.68), 0.19, FigureArt.lit(look.accent, flash))
			canvas.draw_line(Vector2(x - 0.08, -0.76), Vector2(x + 0.05, -0.64), Color(1, 1, 1, 0.7), 0.06)
	if look.cigar:
		canvas.draw_line(Vector2(0.52, 0.64), Vector2(1.1, 0.74), InkArt.INK, 0.2)
		canvas.draw_line(Vector2(0.52, 0.64), Vector2(1.06, 0.73), Color(0.45, 0.28, 0.16), 0.12)
		canvas.draw_circle(Vector2(1.1, 0.74), 0.09, Color(1.0, 0.5, 0.15))

class_name FigureArt
extends RefCounted
## Draws any character from a FigureLook and a Pose. The figure stands on (0, 0), faces right and is
## about 215 pixels tall at scale 1.

const HIP_HEIGHT: float = 104.0
const THIGH: float = 50.0
const SHIN: float = 50.0
const TORSO: float = 74.0
const UPPER_ARM: float = 38.0
const FOREARM: float = 36.0
const HEAD_RADIUS: float = 25.0


## Draws the figure. `weapon` is an id from WeaponArt or empty, and `off_weapon` goes in the other hand.
static func draw(
	canvas: InkBatch, base: Transform2D, look: FigureLook, pose: PackedFloat32Array, weapon: StringName = &"",
	flash: float = 0.0, mood: StringName = &"determined", off_weapon: StringName = &""
) -> void:
	# Few steps of brightness, so stored parts can be reused.
	flash = snappedf(flash, 0.125)
	base = base * Transform2D(pose[Pose.ROOT], Vector2(0.0, pose[Pose.ROOT_Y]))
	var tint: Callable = func(color: Color) -> Color: return color.lerp(Color.WHITE, flash)
	var bulk: float = look.bulk
	var hip: Vector2 = Vector2(0.0, -HIP_HEIGHT + pose[Pose.HIP_DROP])
	var up: Vector2 = Vector2.UP.rotated(pose[Pose.LEAN])
	var shoulder: Vector2 = hip + up * TORSO
	var arm_color: Color = tint.call(look.skin if look.bare_arms else look.top)
	var trousers: Color = tint.call(look.trousers)
	var boots: Color = tint.call(look.boots)
	var back_hand: Vector2 = _arm(canvas, base, look, shoulder + Vector2(-9, 2), pose[Pose.ARM_B], pose[Pose.ELBOW_B], arm_color.darkened(0.22), tint)
	if off_weapon != &"":
		WeaponArt.draw(canvas, base * Transform2D(pose[Pose.WEAPON], back_hand), off_weapon)
	_leg(canvas, base, hip + Vector2(-7, 0), pose[Pose.LEG_B], pose[Pose.KNEE_B], bulk, trousers.darkened(0.22), boots.darkened(0.2))
	_leg(canvas, base, hip + Vector2(7, 0), pose[Pose.LEG_F], pose[Pose.KNEE_F], bulk, trousers, boots)
	var key: int = hash(["torso", look.get_instance_id(), flash])
	var place: Transform2D = base * Transform2D(pose[Pose.LEAN], hip)
	if not canvas.reuse(key, place):
		canvas.stamp(key, place, func() -> void: _torso(canvas, Transform2D.IDENTITY, look, tint))
	var neck: Vector2 = shoulder + up * 6.0
	var head: Vector2 = neck + up.rotated(pose[Pose.HEAD]) * 27.0 * lerpf(1.0, look.head_size, 0.6) + Vector2(4, 0)
	InkArt.limb(canvas, base, neck - up * 6.0, head, 11.0 * bulk, 10.0 * bulk, tint.call(look.skin.darkened(0.12)))
	var size: float = HEAD_RADIUS * look.head_size
	draw_head(canvas, base * Transform2D(pose[Pose.LEAN] * 0.4 + pose[Pose.HEAD], Vector2.ONE * size, 0.0, head), look, mood, flash)
	var hand: Vector2 = _arm(canvas, base, look, shoulder + Vector2(5, 4), pose[Pose.ARM_F], pose[Pose.ELBOW_F], arm_color, tint, weapon, pose[Pose.WEAPON])
	if look.bracelet:
		canvas.draw_set_transform_matrix(base * Transform2D(0.0, hand))
		canvas.draw_circle(Vector2(-3, -4), 7.0, InkArt.INK)
		canvas.draw_circle(Vector2(-3, -4), 5.0, look.accent)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


## Where the front hand is, so effects can start there.
static func get_hand(pose: PackedFloat32Array) -> Vector2:
	var hip: Vector2 = Vector2(0.0, -HIP_HEIGHT + pose[Pose.HIP_DROP])
	var shoulder: Vector2 = hip + Vector2.UP.rotated(pose[Pose.LEAN]) * TORSO + Vector2(5, 4)
	var elbow: Vector2 = shoulder + _down(pose[Pose.ARM_F]) * UPPER_ARM
	return elbow + _down(pose[Pose.ARM_F] + pose[Pose.ELBOW_F]) * FOREARM


static func _down(angle: float) -> Vector2:
	return Vector2.DOWN.rotated(-angle)


static func _leg(
	canvas: InkBatch, base: Transform2D, hip: Vector2, angle: float, bend: float, bulk: float, color: Color, boots: Color
) -> void:
	var knee: Vector2 = hip + _down(angle) * THIGH
	var ankle: Vector2 = knee + _down(angle - bend) * SHIN
	InkArt.limb(canvas, base, ankle + Vector2(-2, -3), ankle + Vector2(17, 0).rotated(-(angle - bend) * 0.4), 9.0, 7.0, boots)
	InkArt.limb(canvas, base, knee, ankle, 12.0 * bulk, 9.0 * bulk, color)
	InkArt.limb(canvas, base, ankle + (knee - ankle) * 0.35, ankle, 10.0 * bulk, 9.5, boots)
	InkArt.limb(canvas, base, hip, knee, 15.0 * bulk, 12.0 * bulk, color)


static func _arm(
	canvas: InkBatch, base: Transform2D, look: FigureLook, shoulder: Vector2, angle: float, bend: float, color: Color,
	tint: Callable, weapon: StringName = &"", weapon_angle: float = 0.0
) -> Vector2:
	var elbow: Vector2 = shoulder + _down(angle) * UPPER_ARM
	var hand: Vector2 = elbow + _down(angle + bend) * FOREARM
	if weapon != &"":
		WeaponArt.draw(canvas, base * Transform2D(weapon_angle, hand), weapon)
	InkArt.limb(canvas, base, shoulder, elbow, 13.0 * look.bulk, 10.0 * look.bulk, color)
	InkArt.limb(canvas, base, elbow, hand, 10.5 * look.bulk, 7.5 * look.bulk, color)
	if look.tattoos:
		_tattoos(canvas, base * Transform2D((elbow - shoulder).angle(), shoulder), UPPER_ARM, 9.0 * look.bulk)
		_tattoos(canvas, base * Transform2D((hand - elbow).angle(), elbow), FOREARM - 9.0, 7.0 * look.bulk)
	canvas.draw_set_transform_matrix(base * Transform2D(0.0, hand))
	canvas.draw_circle(Vector2.ZERO, 9.5 * look.bulk + InkArt.OUTLINE, InkArt.INK)
	canvas.draw_circle(Vector2.ZERO, 9.5 * look.bulk, tint.call(look.skin))
	return hand


static func _tattoos(canvas: InkBatch, place: Transform2D, length: float, half: float) -> void:
	var key: int = hash(["tattoo", length, half])
	if not canvas.reuse(key, place):
		canvas.stamp(key, place, func() -> void: _tattoo_lines(canvas, length, half))


static func _tattoo_lines(canvas: InkBatch, length: float, half: float) -> void:
	var ink: Color = Color(0.1, 0.12, 0.2, 0.75)
	canvas.draw_line(Vector2(length * 0.28, -half), Vector2(length * 0.28, half), ink, 3.0)
	canvas.draw_line(Vector2(length * 0.4, -half), Vector2(length * 0.4, half), ink, 1.5)
	canvas.draw_polyline(PackedVector2Array([
		Vector2(length * 0.55, -half * 0.8), Vector2(length * 0.72, 0), Vector2(length * 0.55, half * 0.8),
	]), ink, 2.2)
	canvas.draw_line(Vector2(length * 0.72, 0), Vector2(length * 0.95, 0), ink, 2.2)


## Drawn with the hip at the origin and up toward -y.
static func _torso(canvas: InkBatch, place: Transform2D, look: FigureLook, tint: Callable) -> void:
	canvas.draw_set_transform_matrix(place)
	var b: float = look.bulk
	var color: Color = tint.call(look.top)
	var points: PackedVector2Array = [
		Vector2(-17 * b, 8), Vector2(-20 * b, -20), Vector2(-28 * b, -58), Vector2(-20 * b, -80), Vector2(8, -86),
		Vector2(24 * b, -76), Vector2(29 * b, -55), Vector2(20 * b, -18), Vector2(18 * b, 8),
	]
	if look.coat:
		points = PackedVector2Array([
			Vector2(-27 * b, 38), Vector2(-20 * b, -14), Vector2(-28 * b, -58), Vector2(-20 * b, -80), Vector2(8, -86),
			Vector2(24 * b, -76), Vector2(29 * b, -55), Vector2(21 * b, -14), Vector2(26 * b, 36),
		])
	InkArt.shape(canvas, points, color, 5.0)
	canvas.draw_colored_polygon(PackedVector2Array([
		points[0], points[1], points[2], points[3], Vector2(-7 * b, -78), Vector2(-12 * b, -50), Vector2(-6 * b, -18), Vector2(-5 * b, points[0].y),
	]), InkArt.shade(color))
	if look.vest:
		canvas.draw_line(Vector2(9 * b, -80), Vector2(8 * b, 6), InkArt.INK, 2.5)
		for y: float in [-50.0, -24.0]:
			InkArt.box(canvas, Rect2(12 * b, y, 13 * b, 17), color.lightened(0.12), 2.0)
			InkArt.box(canvas, Rect2(-10 * b, y, 15 * b, 17), color.lightened(0.05), 2.0)
		canvas.draw_line(Vector2(-19 * b, -72), Vector2(-15 * b, -50), look.accent.darkened(0.3), 5.0)
	elif look.suit:
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(2 * b, -82), Vector2(20 * b, -78), Vector2(11 * b, -34)]), Color(0.93, 0.92, 0.9).lerp(color, 0.1))
		canvas.draw_line(Vector2(11 * b, -76), Vector2(11 * b, -42), look.accent, 5.0)
		canvas.draw_polyline(PackedVector2Array([Vector2(1 * b, -82), Vector2(11 * b, -34), Vector2(21 * b, -78)]), InkArt.INK, 3.0)
		canvas.draw_line(Vector2(11 * b, -34), Vector2(10 * b, 6), InkArt.INK, 2.5)
	elif look.apron:
		InkArt.shape(canvas, PackedVector2Array([Vector2(-2 * b, -66), Vector2(23 * b, -66), Vector2(24 * b, 30), Vector2(-8 * b, 34)]), look.accent.lightened(0.25), 3.0)
		canvas.draw_line(Vector2(-2 * b, -66), Vector2(-12 * b, -80), InkArt.INK, 3.0)
	elif look.coat:
		canvas.draw_line(Vector2(7 * b, -82), Vector2(8 * b, 36), InkArt.INK, 2.5)
		for y: float in [-60.0, -34.0, -8.0]:
			canvas.draw_circle(Vector2(13 * b, y), 2.6, InkArt.INK)
	else:
		canvas.draw_line(Vector2(-14 * b, -46), Vector2(24 * b, -50), Color(look.accent, 0.9), 6.0)
	# Belt.
	canvas.draw_line(Vector2(-18 * b, 2), Vector2(18 * b, 2), InkArt.INK, 8.0)
	canvas.draw_rect(Rect2(5 * b, -1, 8, 6), Color(0.75, 0.68, 0.5))


## Draws a head of radius 1 around the origin in `place`, turned three quarters to the right.
static func draw_head(canvas: InkBatch, place: Transform2D, look: FigureLook, mood: StringName, flash: float = 0.0) -> void:
	var key: int = hash(["head", look.get_instance_id(), mood, flash])
	if not canvas.reuse(key, place):
		canvas.stamp(key, place, func() -> void: _head(canvas, look, mood, flash))


static func _head(canvas: InkBatch, look: FigureLook, mood: StringName, flash: float) -> void:
	var skin: Color = look.skin.lerp(Color.WHITE, flash)
	var hair: Color = look.hair_color.lerp(Color.WHITE, flash)
	var line: float = 0.09
	_back_hair(canvas, look, hair, line)
	# Ear.
	InkArt.shape(canvas, _oval(Vector2(-0.72, 0.1), Vector2(0.17, 0.26)), InkArt.shade(skin), line)
	InkArt.shape(canvas, _face(), skin, line * 1.3)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(-0.8, -0.2), Vector2(-0.35, -0.3), Vector2(-0.38, 0.35), Vector2(0.0, 0.85), Vector2(-0.12, 0.96), Vector2(-0.52, 0.72), Vector2(-0.76, 0.25),
	]), InkArt.shade(skin))
	if look.beard:
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(-0.72, 0.18), Vector2(-0.5, 0.28), Vector2(-0.18, 0.5), Vector2(0.12, 0.42), Vector2(0.4, 0.36), Vector2(0.68, 0.42),
			Vector2(0.74, 0.5), Vector2(0.6, 0.78), Vector2(0.3, 1.02), Vector2(-0.1, 1.02), Vector2(-0.5, 0.74),
		]), hair)
	if look.mask:
		InkArt.shape(canvas, PackedVector2Array([
			Vector2(-0.76, 0.12), Vector2(0.0, 0.18), Vector2(0.5, 0.08), Vector2(0.84, 0.16), Vector2(0.72, 0.62), Vector2(0.3, 1.04),
			Vector2(-0.12, 1.04), Vector2(-0.54, 0.74),
		]), look.top.darkened(0.45).lerp(Color.WHITE, flash), line)
	_features(canvas, look, skin, mood, line)
	_front_hair(canvas, look, hair, line)


static func _face() -> PackedVector2Array:
	return InkArt.smooth(PackedVector2Array([
		Vector2(-0.1, -1.0), Vector2(0.45, -0.9), Vector2(0.78, -0.5), Vector2(0.82, 0.05), Vector2(0.78, 0.4),
		Vector2(0.58, 0.82), Vector2(0.25, 1.04), Vector2(-0.12, 1.0), Vector2(-0.52, 0.72), Vector2(-0.78, 0.2), Vector2(-0.84, -0.3), Vector2(-0.62, -0.78),
	]))


static func _oval(centre: Vector2, radii: Vector2) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i: int in 14:
		points.append(centre + Vector2.from_angle(TAU * i / 14.0) * radii)
	return points


static func _features(canvas: InkBatch, look: FigureLook, skin: Color, mood: StringName, line: float) -> void:
	# Brow tilt (positive is angry), eye height, mouth curve (positive smiles), mouth opening.
	var face: Array = {
		&"neutral": [0.03, 0.13, 0.02, 0.0], &"determined": [0.1, 0.11, -0.03, 0.0], &"happy": [-0.05, 0.12, 0.13, 0.08],
		&"laughing": [-0.06, 0.0, 0.15, 0.17], &"tender": [-0.07, 0.07, 0.08, 0.0], &"worried": [-0.13, 0.17, -0.08, 0.05],
		&"sad": [-0.15, 0.09, -0.11, 0.0], &"angry": [0.2, 0.1, -0.1, 0.12], &"shocked": [-0.1, 0.21, -0.03, 0.18],
	}.get(mood, [0.03, 0.13, 0.0, 0.0])
	for eye: Vector2 in [Vector2(0.08, -0.08), Vector2(0.56, -0.08)]:
		var width: float = 0.17 if eye.x < 0.3 else 0.14
		if face[1] <= 0.0:
			canvas.draw_arc(eye + Vector2(0, 0.06), width, PI * 1.1, PI * 1.9, 8, InkArt.INK, line)
		else:
			canvas.draw_colored_polygon(_oval(eye, Vector2(width, face[1])), Color(0.97, 0.95, 0.9))
			canvas.draw_circle(eye + Vector2(0.04, 0.01), minf(face[1] * 0.85, 0.095), InkArt.INK)
			canvas.draw_line(eye + Vector2(-width, -face[1] * 0.6), eye + Vector2(width, -face[1] * 0.75), InkArt.INK, line * 0.9)
		var inner: float = 1.0 if eye.x < 0.3 else -1.0
		var brow: Vector2 = eye + Vector2(0, -0.27)
		var brow_color: Color = look.hair_color.darkened(0.3) if look.hair != FigureLook.Hair.BEANIE else InkArt.INK
		canvas.draw_line(brow + Vector2(-0.2, -face[0] * inner), brow + Vector2(0.2, face[0] * inner), brow_color, line * 1.7)
	if look.brow_scar:
		canvas.draw_line(Vector2(0.62, -0.52), Vector2(0.54, -0.2), skin.lightened(0.35), line * 0.8)
	if look.glasses:
		for x: float in [0.08, 0.56]:
			canvas.draw_arc(Vector2(x, -0.06), 0.22, 0.0, TAU, 14, InkArt.INK, line * 0.7)
	if look.mask:
		return
	canvas.draw_polyline(PackedVector2Array([Vector2(0.36, -0.02), Vector2(0.5, 0.24), Vector2(0.33, 0.29)]), InkArt.shade(skin).darkened(0.35), line)
	var mouth: Vector2 = Vector2(0.34, 0.56)
	if face[3] > 0.03:
		canvas.draw_colored_polygon(PackedVector2Array([
			mouth + Vector2(-0.24, -face[2]), mouth + Vector2(0, -face[2] * 0.3), mouth + Vector2(0.22, -face[2]),
			mouth + Vector2(0.14, face[3] + maxf(-face[2], 0.0)), mouth + Vector2(-0.14, face[3] + maxf(-face[2], 0.0)),
		]), Color(0.28, 0.07, 0.09))
		if face[2] > 0.0:
			canvas.draw_line(mouth + Vector2(-0.18, -face[2] * 0.5), mouth + Vector2(0.17, -face[2] * 0.5), Color(0.96, 0.94, 0.9), line)
	else:
		var lips: Color = InkArt.INK if not look.beard else skin.lightened(0.05)
		canvas.draw_polyline(PackedVector2Array([
			mouth + Vector2(-0.22, -face[2]), mouth + Vector2(0, face[2] * 0.4), mouth + Vector2(0.2, -face[2]),
		]), lips, line)


static func _back_hair(canvas: InkBatch, look: FigureLook, hair: Color, line: float) -> void:
	match look.hair:
		FigureLook.Hair.LOCS:
			# Tied back, with the ends falling behind the neck.
			for i: int in 5:
				var end: Vector2 = Vector2(-1.3 + i * 0.12, 0.35 + i * 0.17)
				canvas.draw_polyline(PackedVector2Array([Vector2(-0.6, -0.45), Vector2(-1.12 + i * 0.07, -0.25 + i * 0.08), end]), InkArt.INK, 0.36)
			for i: int in 5:
				var end: Vector2 = Vector2(-1.3 + i * 0.12, 0.35 + i * 0.17)
				canvas.draw_polyline(PackedVector2Array([Vector2(-0.6, -0.45), Vector2(-1.12 + i * 0.07, -0.25 + i * 0.08), end]), hair.lightened(0.06 if i % 2 == 0 else 0.14), 0.2)
		FigureLook.Hair.PUFFS:
			for at: Vector2 in [Vector2(-0.8, -0.72), Vector2(0.62, -0.92)]:
				canvas.draw_circle(at, 0.5, InkArt.INK)
				canvas.draw_circle(at, 0.42, hair)
				canvas.draw_circle(at + Vector2(0.1, -0.12), 0.16, hair.lightened(0.12))
		FigureLook.Hair.HOOD:
			InkArt.shape(canvas, InkArt.smooth(PackedVector2Array([
				Vector2(-0.2, -1.35), Vector2(0.6, -1.15), Vector2(0.95, -0.4), Vector2(0.7, 0.9), Vector2(-0.4, 1.25), Vector2(-1.15, 0.5), Vector2(-1.1, -0.6),
			])), look.top.darkened(0.15), line)


static func _front_hair(canvas: InkBatch, look: FigureLook, hair: Color, line: float) -> void:
	var cap: PackedVector2Array = [
		Vector2(-0.82, 0.08), Vector2(-0.92, -0.45), Vector2(-0.62, -0.92), Vector2(-0.05, -1.13), Vector2(0.5, -1.0), Vector2(0.82, -0.55),
		Vector2(0.55, -0.62), Vector2(0.1, -0.68), Vector2(-0.35, -0.55), Vector2(-0.58, -0.2),
	]
	match look.hair:
		FigureLook.Hair.LOCS:
			InkArt.shape(canvas, cap, hair, line)
			for i: int in 5:
				canvas.draw_polyline(PackedVector2Array([Vector2(0.62 - i * 0.26, -0.7), Vector2(0.2 - i * 0.22, -0.98), Vector2(-0.6, -0.5)]), hair.lightened(0.22), 0.05)
			canvas.draw_line(Vector2(-0.88, -0.62), Vector2(-0.66, -0.2), look.accent, 0.14)
		FigureLook.Hair.SHORT, FigureLook.Hair.PUFFS, FigureLook.Hair.SLICK:
			InkArt.shape(canvas, cap, hair, line)
			if look.hair == FigureLook.Hair.SLICK:
				canvas.draw_line(Vector2(0.5, -0.85), Vector2(-0.7, -0.6), hair.lightened(0.3), 0.06)
			elif look.hair == FigureLook.Hair.PUFFS:
				canvas.draw_line(Vector2(0.0, -1.1), Vector2(0.1, -0.7), hair.lightened(0.25), 0.05)
		FigureLook.Hair.BEANIE:
			InkArt.shape(canvas, PackedVector2Array([
				Vector2(-0.95, -0.3), Vector2(-0.9, -0.85), Vector2(-0.4, -1.28), Vector2(0.3, -1.24), Vector2(0.8, -0.8), Vector2(0.9, -0.42),
			]), hair, line)
			InkArt.shape(canvas, PackedVector2Array([Vector2(-1.0, -0.55), Vector2(0.92, -0.66), Vector2(0.93, -0.36), Vector2(-0.98, -0.22)]), hair.lightened(0.15), line)
		FigureLook.Hair.CAP:
			InkArt.shape(canvas, PackedVector2Array([
				Vector2(-0.95, -0.3), Vector2(-0.88, -0.85), Vector2(-0.3, -1.2), Vector2(0.4, -1.1), Vector2(0.82, -0.6), Vector2(0.84, -0.4),
			]), hair, line)
			InkArt.shape(canvas, PackedVector2Array([Vector2(0.2, -0.52), Vector2(0.85, -0.6), Vector2(1.35, -0.4), Vector2(1.3, -0.3), Vector2(0.3, -0.34)]), hair.darkened(0.25), line)
		FigureLook.Hair.HAT:
			InkArt.shape(canvas, PackedVector2Array([
				Vector2(-0.85, -0.6), Vector2(-0.72, -1.35), Vector2(-0.2, -1.5), Vector2(0.15, -1.38), Vector2(0.55, -1.46), Vector2(0.75, -0.7),
			]), hair, line)
			InkArt.shape(canvas, PackedVector2Array([Vector2(-1.35, -0.42), Vector2(-0.8, -0.72), Vector2(0.75, -0.82), Vector2(1.4, -0.58), Vector2(0.8, -0.5), Vector2(-0.7, -0.4)]), hair.darkened(0.15), line)
			canvas.draw_line(Vector2(-0.8, -0.8), Vector2(0.74, -0.9), look.accent, 0.13)
		FigureLook.Hair.HOOD:
			canvas.draw_arc(Vector2(-0.05, -0.1), 0.98, PI * 0.8, PI * 1.95, 18, look.top.darkened(0.05), 0.3)
			canvas.draw_arc(Vector2(-0.05, -0.1), 0.82, PI * 0.8, PI * 1.95, 18, InkArt.INK, 0.07)
		FigureLook.Hair.MOHAWK:
			InkArt.shape(canvas, PackedVector2Array([
				Vector2(0.62, -0.72), Vector2(0.72, -1.2), Vector2(0.4, -1.12), Vector2(0.22, -1.5), Vector2(-0.08, -1.2), Vector2(-0.38, -1.42),
				Vector2(-0.52, -1.0), Vector2(-0.9, -0.95), Vector2(-0.78, -0.5), Vector2(-0.3, -0.85), Vector2(0.2, -0.92),
			]), hair, line)

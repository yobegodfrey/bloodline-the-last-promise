class_name FigureArt
extends RefCounted
## Draws any character from a FigureLook and a Pose. The figure stands on (0, 0), faces right and is
## about 215 pixels tall at scale 1. The body is cut in hard planes: ink that is thicker on the dark side,
## one deep shadow and a thin edge of light. Heads are drawn by HeadArt.
##
## Nobody is simply mirrored. Poses are written for somebody who faces right, but everything is painted once for each
## direction: `faces_left` is set while a figure is drawn, and light, hands, badges, scars, patches, armour and what hangs
## from the belt ask for it. Light always comes from the same side of the street, and what is worn on the left stays there.

const HIP_HEIGHT: float = 104.0
const THIGH: float = 50.0
const SHIN: float = 50.0
const TORSO: float = 74.0
const UPPER_ARM: float = 38.0
const FOREARM: float = 36.0
const HEAD_RADIUS: float = 23.5
## The chest is turned toward the viewer, so the near shoulder sits further back than the far one.
const NEAR_SHOULDER: Vector2 = Vector2(-13, 4)
const FAR_SHOULDER: Vector2 = Vector2(14, 3)

## What a figure is made of. A blade can leave out some of it: see Dismemberment.
enum Part { HEAD = 1, BODY = 2, NEAR_ARM = 4, NEAR_HAND = 8, FAR_ARM = 16, FAR_HAND = 32, NEAR_THIGH = 64, NEAR_SHIN = 128, FAR_THIGH = 256, FAR_SHIN = 512 }

const WHOLE: int = 1023
## Of the shadow that falls away from the light, this much is left when he turns and shows the light his back.
const TURNED_SHADE: float = -0.38
const LEGS: int = Part.NEAR_THIGH | Part.NEAR_SHIN | Part.FAR_THIGH | Part.FAR_SHIN
const FLESH: Color = Color(0.72, 0.09, 0.1)
const FLESH_DARK: Color = Color(0.36, 0.02, 0.05)
const BONE: Color = Color(0.93, 0.88, 0.76)

## True while somebody who faces left is painted. Part of the key of every stored drawing.
static var faces_left: bool = false

## Outlines along a limb, from its joint at the origin toward +x. Negative y is the front.
const UPPER_ARM_SHAPE: Array[Vector2] = [
	Vector2(-10, -5), Vector2(-5, -14), Vector2(7, -17), Vector2(20, -14.5), Vector2(31, -10), Vector2(40, -8.5),
	Vector2(42, 6), Vector2(30, 8.5), Vector2(17, 13), Vector2(4, 14), Vector2(-7, 9),
]
const FOREARM_SHAPE: Array[Vector2] = [
	Vector2(-6, -6), Vector2(2, -11), Vector2(11, -13.5), Vector2(22, -10.5), Vector2(33, -7), Vector2(38, -6.5),
	Vector2(38, 6.5), Vector2(28, 8.5), Vector2(15, 12), Vector2(4, 10.5), Vector2(-5, 6),
]
const THIGH_SHAPE: Array[Vector2] = [
	Vector2(-9, -10), Vector2(2, -17.5), Vector2(18, -18.5), Vector2(36, -14.5), Vector2(49, -13), Vector2(57, -6),
	Vector2(55, 8), Vector2(43, 11), Vector2(25, 15.5), Vector2(8, 17), Vector2(-7, 12),
]
const SHIN_SHAPE: Array[Vector2] = [
	Vector2(-7, -7), Vector2(1, -12), Vector2(14, -10.5), Vector2(34, -9), Vector2(48, -8.5),
	Vector2(48, 9), Vector2(35, 11), Vector2(20, 15.5), Vector2(8, 14), Vector2(-5, 8),
]
const BOOT: Array[Vector2] = [
	Vector2(-10, -14), Vector2(9, -14), Vector2(12, -6), Vector2(25, -1), Vector2(29, 7), Vector2(28, 11), Vector2(-11, 11), Vector2(-13, 2),
]


## Draws the figure. `weapon` is an id from WeaponArt or empty, and `off_weapon` goes in the other hand. Hands close around
## whatever they hold, and the far hand shows its fingers when it is on the weapon. `detail` can name more:
##   action, is_loaded   see WeaponArt.draw()
##   held                something small in the far hand, such as a magazine
##   over                fingers of the far hand to draw in front of the weapon, when it does more than hold it
##   has_plate           armour on the chest
##   is_mirrored         the node that draws him is turned round, which cannot be seen from `base`
##   near, far           how empty hands are held: fist, open or splayed
##   stowed              weapons he carries on him, on the back, at the belt or on the thigh: see StowedArt
##   parts               which parts to draw, as a sum of Part. Where a neighbour is missing, the cut is drawn
static func draw(
	canvas: InkBatch, base: Transform2D, look: FigureLook, pose: PackedFloat32Array, weapon: StringName = &"",
	flash: float = 0.0, mood: StringName = &"determined", off_weapon: StringName = &"", off_angle: float = NAN, detail: Dictionary = {}
) -> void:
	# Hands look different from the left and from the right: see HandArt.
	var is_left: bool = (base.determinant() < 0.0) != bool(detail.get("is_mirrored", false))
	faces_left = is_left
	# Few steps of brightness, so stored parts can be reused.
	flash = snappedf(flash, 0.125)
	var parts: int = detail.get("parts", WHOLE)
	var stowed: Array = detail.get("stowed", [])
	base = base * Transform2D(pose[Pose.ROOT], Vector2(0.0, pose[Pose.ROOT_Y]))
	var hip: Vector2 = Vector2(0.0, -HIP_HEIGHT + pose[Pose.HIP_DROP])
	var up: Vector2 = Vector2.UP.rotated(pose[Pose.LEAN])
	var shoulder: Vector2 = hip + up * TORSO
	var far: Vector2 = shoulder + _get_shoulder(FAR_SHOULDER, look, pose)
	var near: Vector2 = shoulder + _get_shoulder(NEAR_SHOULDER, look, pose)
	var action: float = detail.get("action", 0.0)
	var grip: Dictionary = WeaponGrip.get_grip(weapon)
	var near_hand: Vector2 = near + _down(pose[Pose.ARM_F]) * UPPER_ARM + _down(pose[Pose.ARM_F] + pose[Pose.ELBOW_F]) * FOREARM
	var far_hand: Vector2 = far + _down(pose[Pose.ARM_B]) * UPPER_ARM + _down(pose[Pose.ARM_B] + pose[Pose.ELBOW_B]) * FOREARM
	var is_helping: bool = false
	if off_weapon == &"" and grip.has("support") and parts == WHOLE:
		is_helping = far_hand.distance_to(near_hand + WeaponGrip.get_support(weapon, action).rotated(pose[Pose.WEAPON])) < WeaponGrip.SLIP + 2.0
	var held: StringName = off_weapon
	var held_angle: float = pose[Pose.WEAPON] if is_nan(off_angle) else off_angle
	if held != &"" and parts & Part.FAR_HAND:
		if not is_left:
			HandArt.draw_hand(canvas, base, look, far_hand, _get_forearm(pose, true), true, flash)
		WeaponArt.draw(canvas, base * Transform2D(held_angle, far_hand), held)
	var small: StringName = detail.get("held", &"")
	var far_hold: StringName = WeaponGrip.get_grip(held).hold if held != &"" else detail.get("far", &"")
	if is_helping or small != &"":
		far_hold = &"palm"
	_arm(canvas, base, look, far, pose[Pose.ARM_B], pose[Pose.ELBOW_B], true, flash, far_hold if far_hold != &"" else _rest(far_hand, hip), held_angle, is_left, parts)
	# Cloth trails behind whichever leg is further back.
	var sway: float = clampf(minf(pose[Pose.LEG_B], pose[Pose.LEG_F]) * 0.75 - pose[Pose.LEAN] * 0.35, -1.3, 0.3)
	var has_body: bool = parts & Part.BODY
	if look.tails > 0.0 and has_body:
		_part(canvas, base * Transform2D(-sway, hip + Vector2(-5, 0)), look, &"tail", flash, func() -> void: _tail(canvas, look, flash))
	_leg(canvas, base, look, hip + Vector2(7, 0), pose[Pose.LEG_B], pose[Pose.KNEE_B], true, flash, parts)
	_leg(canvas, base, look, hip + Vector2(-6, 0), pose[Pose.LEG_F], pose[Pose.KNEE_F], false, flash, parts)
	if FigureLook.has_color(look.scarf) and has_body:
		_part(canvas, base * Transform2D(1.05 - sway * 0.6, shoulder + up * 8.0 + Vector2(-8, 0)), look, &"scarf", flash, func() -> void: _scarf_end(canvas, look, flash))
	var place: Transform2D = base * Transform2D(pose[Pose.LEAN], hip)
	if has_body:
		for id: StringName in stowed:
			StowedArt.draw(canvas, id, place, base * Transform2D((_down(pose[Pose.LEG_F])).angle(), hip + Vector2(-6, 0)), StowedArt.Layer.BEHIND if not StowedArt.is_front(id) else StowedArt.Layer.HIDDEN)
		if parts & LEGS == 0:
			_stump(canvas, place * Transform2D(PI * 0.5, Vector2(0, 7)), look, 17.0 * look.bulk)
		_part(canvas, place, look, &"torso", flash, func() -> void: TorsoArt.paint(canvas, Transform2D.IDENTITY, look, flash))
	elif parts & LEGS == LEGS:
		# What is left below the belt.
		_part(canvas, base * Transform2D(0.0, hip), look, &"pelvis", flash, func() -> void: _pelvis(canvas, look, flash))
		_stump(canvas, base * Transform2D(-PI * 0.5 - 0.22, hip + Vector2(0, -13)), look, 18.0 * look.bulk)
	for id: StringName in stowed:
		if StowedArt.is_front(id):
			StowedArt.draw(canvas, id, place, base * Transform2D((_down(pose[Pose.LEG_F])).angle(), hip + Vector2(-6, 0)), StowedArt.Layer.FRONT)
	if detail.get("has_plate", false):
		# Armour over the chest, behind whatever he holds in front of it.
		_part(canvas, place, look, &"plate", 0.0, func() -> void: _plate(canvas))
	if look.tails > 0.0 and has_body:
		_part(canvas, base * Transform2D(-pose[Pose.LEG_F] * 0.55, hip + Vector2(4, 2)), look, &"flap", flash, func() -> void: _flap(canvas, look, flash))
	var neck: Vector2 = shoulder + up * 6.0
	var face: Transform2D = _get_head(pose, look)
	var head: Vector2 = face.origin
	if has_body:
		_part(canvas, base * Transform2D((head - neck).angle(), neck), look, &"neck", flash, func() -> void: _neck(canvas, look, flash))
	if not parts & Part.HEAD:
		if has_body:
			_stump(canvas, base * Transform2D((head - neck).angle(), neck.lerp(head, 0.62)), look, 12.0 * look.bulk)
	elif not has_body:
		_stump(canvas, base * Transform2D((neck - head).angle(), head.lerp(neck, 0.72)), look, 12.0 * look.bulk)
	if parts & Part.HEAD:
		draw_head(canvas, base * face, look, mood, flash)
	if has_body and (look.collar or FigureLook.has_color(look.fur) or FigureLook.has_color(look.scarf)):
		_part(canvas, place, look, &"collar", flash, func() -> void: TorsoArt.paint_collar(canvas, look, flash))
	if small != &"" and parts & Part.FAR_HAND:
		# Held in front of the body, under the gun.
		WeaponArt.draw(canvas, base * Transform2D(pose[Pose.WEAPON], far_hand), small)
		HandArt.draw(canvas, base, look, far_hand, 0.0, &"upright", pose[Pose.WEAPON], true, is_left, flash)
	if grip.hold != &"" and parts & Part.NEAR_HAND:
		if not is_left:
			HandArt.draw_hand(canvas, base, look, near_hand, _get_forearm(pose, false), false, flash)
		WeaponArt.draw(canvas, base * Transform2D(pose[Pose.WEAPON], near_hand), weapon, action, detail.get("is_loaded", true))
	var near_hold: StringName = grip.hold if grip.hold != &"" else detail.get("near", _rest(near_hand, hip))
	_arm(canvas, base, look, near, pose[Pose.ARM_F], pose[Pose.ELBOW_F], false, flash, near_hold, pose[Pose.WEAPON], is_left, parts)
	if not parts & Part.FAR_HAND:
		pass
	elif detail.get("over", &"") != &"":
		HandArt.draw(canvas, base, look, far_hand, 0.0, detail.over, pose[Pose.WEAPON], true, is_left, flash)
	elif is_helping:
		HandArt.draw(canvas, base, look, far_hand, 0.0, grip.over, pose[Pose.WEAPON], true, is_left, flash)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	faces_left = false


## Where draw() puts the head: a head of radius 1 around the origin, turned, sized and moved into place. Anything that has
## to stay on the face goes through this.
static func get_head_place(pose: PackedFloat32Array, look: FigureLook) -> Transform2D:
	return Transform2D(pose[Pose.ROOT], Vector2(0.0, pose[Pose.ROOT_Y])) * _get_head(pose, look)


static func _get_head(pose: PackedFloat32Array, look: FigureLook) -> Transform2D:
	var up: Vector2 = Vector2.UP.rotated(pose[Pose.LEAN])
	var at: Vector2 = Vector2(0.0, -HIP_HEIGHT + pose[Pose.HIP_DROP]) + up * TORSO + up * 6.0 + up.rotated(pose[Pose.HEAD]) * 27.0 * lerpf(1.0, look.head_size, 0.6) + Vector2(5, 0)
	return Transform2D(pose[Pose.LEAN] * 0.4 + pose[Pose.HEAD], Vector2.ONE * HEAD_RADIUS * look.head_size, 0.0, at)


## The angle of a forearm on the screen.
static func _get_forearm(pose: PackedFloat32Array, is_far: bool) -> float:
	return PI * 0.5 - (pose[Pose.ARM_B] + pose[Pose.ELBOW_B] if is_far else pose[Pose.ARM_F] + pose[Pose.ELBOW_F])


## Where a joint is and which way the limb goes on from there, with the root of the pose applied. `joint` is neck, head,
## hip, shoulder, elbow, hand, thigh, knee or ankle; the last six belong to the near side unless `is_far`.
static func get_joint(pose: PackedFloat32Array, bulk: float, joint: StringName, is_far: bool = false) -> Transform2D:
	var hip: Vector2 = Vector2(0.0, -HIP_HEIGHT + pose[Pose.HIP_DROP])
	var up: Vector2 = Vector2.UP.rotated(pose[Pose.LEAN])
	var root: Transform2D = Transform2D(pose[Pose.ROOT], Vector2(0.0, pose[Pose.ROOT_Y]))
	var arm: float = pose[Pose.ARM_B if is_far else Pose.ARM_F]
	var elbow: float = pose[Pose.ELBOW_B if is_far else Pose.ELBOW_F]
	var leg: float = pose[Pose.LEG_B if is_far else Pose.LEG_F]
	var knee: float = pose[Pose.KNEE_B if is_far else Pose.KNEE_F]
	var at: Vector2 = hip
	var way: Vector2 = up
	match joint:
		&"neck":
			at = hip + up * (TORSO + 6.0)
			way = up.rotated(pose[Pose.HEAD])
		&"head":
			at = hip + up * (TORSO + 6.0) + up.rotated(pose[Pose.HEAD]) * 27.0 + Vector2(5, 0)
		&"shoulder", &"elbow", &"hand":
			var socket: Vector2 = FAR_SHOULDER if is_far else NEAR_SHOULDER
			at = hip + up * TORSO + Vector2(socket.x * bulk, socket.y).rotated(pose[Pose.LEAN])
			way = _down(arm)
			if joint != &"shoulder":
				at += way * UPPER_ARM
				way = _down(arm + elbow)
			if joint == &"hand":
				at += way * FOREARM
		&"thigh", &"knee", &"ankle":
			at = hip + Vector2(7 if is_far else -6, 0)
			way = _down(leg)
			if joint != &"thigh":
				at += way * THIGH
				way = _down(leg - knee)
			if joint == &"ankle":
				at += way * SHIN
	return root * Transform2D(way.angle(), at)


## Draws a head of radius 1 around the origin in `place`, turned three quarters to the right.
static func draw_head(canvas: InkBatch, place: Transform2D, look: FigureLook, mood: StringName, flash: float = 0.0) -> void:
	_part(canvas, place, look, mood, flash, func() -> void: HeadArt.paint(canvas, look, mood, flash))


## Where the front hand is, so effects can start there.
static func get_hand(pose: PackedFloat32Array, bulk: float = 1.0) -> Vector2:
	return get_near_shoulder(pose, bulk) + _down(pose[Pose.ARM_F]) * UPPER_ARM + _down(pose[Pose.ARM_F] + pose[Pose.ELBOW_F]) * FOREARM


static func get_near_shoulder(pose: PackedFloat32Array, bulk: float = 1.0) -> Vector2:
	return _get_neck(pose) + Vector2(NEAR_SHOULDER.x * bulk, NEAR_SHOULDER.y).rotated(pose[Pose.LEAN])


static func _get_neck(pose: PackedFloat32Array) -> Vector2:
	return Vector2(0.0, -HIP_HEIGHT + pose[Pose.HIP_DROP]) + Vector2.UP.rotated(pose[Pose.LEAN]) * TORSO


## Bends the far arm so that its hand lands on a point of the weapon. Returns how far it falls short.
static func support(pose: PackedFloat32Array, bulk: float, point: Vector2) -> float:
	return reach(pose, bulk, get_hand(pose, bulk) + point.rotated(pose[Pose.WEAPON]), true)


## Bends an arm so that its hand lands on `goal`. Returns how far it falls short.
static func reach(pose: PackedFloat32Array, bulk: float, goal: Vector2, is_far: bool = false) -> float:
	var from: Vector2 = _get_neck(pose) + Vector2(FAR_SHOULDER.x * bulk, FAR_SHOULDER.y).rotated(pose[Pose.LEAN]) if is_far else get_near_shoulder(pose, bulk)
	var way: Vector2 = goal - from
	var length: float = clampf(way.length(), 14.0, UPPER_ARM + FOREARM - 1.0)
	var turn: float = acos(clampf((UPPER_ARM * UPPER_ARM + length * length - FOREARM * FOREARM) / (2.0 * UPPER_ARM * length), -1.0, 1.0))
	var corner: float = acos(clampf((UPPER_ARM * UPPER_ARM + FOREARM * FOREARM - length * length) / (2.0 * UPPER_ARM * FOREARM), -1.0, 1.0))
	# The turn closest to the near arm, so that eased poses never swing the long way round.
	var beside: float = pose[Pose.ARM_F]
	var aim: float = beside + wrapf(atan2(way.x, way.y) - beside, -PI, PI)
	pose[Pose.ARM_B if is_far else Pose.ARM_F] = aim - turn
	pose[Pose.ELBOW_B if is_far else Pose.ELBOW_F] = PI - corner
	return absf(way.length() - length)


## An empty hand hangs open beside the leg and closes when it is raised.
static func _rest(hand: Vector2, hip: Vector2) -> StringName:
	return &"open" if hand.y > hip.y - 30.0 else &"fist"


## A cut-out plane: ink around it, a shadow on the side `dark` points to, and a thin light on the other side.
static func solid(canvas: InkBatch, points: PackedVector2Array, color: Color, dark: Vector2, ink: float = 3.2, light: float = 0.22) -> void:
	if faces_left:
		dark.x *= TURNED_SHADE
	if ink > 0.0:
		var line: PackedVector2Array = _grow(points, ink)
		canvas.draw_colored_polygon(Transform2D(0.0, dark.normalized() * ink * 0.42) * line, Color(InkArt.INK, color.a))
	canvas.draw_colored_polygon(points, color)
	if dark == Vector2.ZERO:
		return
	for shadow: PackedVector2Array in Geometry2D.intersect_polygons(points, Transform2D(0.0, dark) * points):
		_fill(canvas, shadow, deep(color))
	if light > 0.0:
		for edge: PackedVector2Array in Geometry2D.clip_polygons(points, Transform2D(0.0, dark.normalized() * maxf(ink, 0.03) * 0.8) * points):
			_fill(canvas, edge, color.lerp(Color(1.0, 0.93, 0.8), light))


## A short stroke of ink that starts thick and ends in a point.
static func stroke(canvas: InkBatch, from: Vector2, to: Vector2, width: float, color: Color = InkArt.INK) -> void:
	var side: Vector2 = (to - from).normalized().orthogonal() * width * 0.5
	canvas.draw_colored_polygon(PackedVector2Array([from + side, from - side, to]), color)


## Shadows lean toward violet, so dark clothes keep some colour.
static func deep(color: Color) -> Color:
	return Color(color.r * 0.5, color.g * 0.46, color.b * 0.62, color.a)


static func lit(color: Color, flash: float) -> Color:
	return color.lerp(Color.WHITE, flash)


static func scaled(shape: Array[Vector2], across: float, along: float = 1.0) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for point: Vector2 in shape:
		points.append(Vector2(point.x * along, point.y * across))
	return points


static func _grow(points: PackedVector2Array, amount: float) -> PackedVector2Array:
	# The engine's own offset works on whole units, so tiny shapes such as heads are enlarged first.
	var factor: float = 100.0 if amount < 1.0 else 1.0
	var grown: Array[PackedVector2Array] = Geometry2D.offset_polygon(Transform2D(0.0, Vector2.ONE * factor, 0.0, Vector2.ZERO) * points, amount * factor, Geometry2D.JOIN_MITER)
	return points if grown.is_empty() else Transform2D(0.0, Vector2.ONE / factor, 0.0, Vector2.ZERO) * grown[0]


static func _fill(canvas: InkBatch, points: PackedVector2Array, color: Color) -> void:
	if points.size() > 2 and not Geometry2D.triangulate_polygon(points).is_empty():
		canvas.draw_colored_polygon(points, color)


## Draws a part of a figure once and moves the stored copy afterwards.
static func _part(canvas: InkBatch, place: Transform2D, look: FigureLook, part: StringName, flash: float, painter: Callable) -> void:
	var key: int = hash([part, look.get_instance_id(), flash, faces_left])
	if not canvas.reuse(key, place):
		canvas.stamp(key, place, painter)


static func _get_shoulder(at: Vector2, look: FigureLook, pose: PackedFloat32Array) -> Vector2:
	return Vector2(at.x * look.bulk, at.y).rotated(pose[Pose.LEAN])


static func _down(angle: float) -> Vector2:
	return Vector2.DOWN.rotated(-angle)


## The face of a cut, looking along +x: torn flesh with the bone in the middle. Drawn in hard planes like everything else.
static func _stump(canvas: InkBatch, place: Transform2D, look: FigureLook, half: float) -> void:
	half = snappedf(half, 0.5)
	_part(canvas, place, look, StringName("stump_%s" % half), 0.0, func() -> void:
		var torn: PackedVector2Array = [Vector2(-7, -half), Vector2(2, -half * 0.96)]
		for i: int in 5:
			torn.append(Vector2(9.0 if i % 2 == 0 else 3.5, half * (-0.7 + i * 0.35)))
		torn.append_array([Vector2(2, half * 0.96), Vector2(-7, half)])
		canvas.draw_colored_polygon(_grow(torn, 3.2), InkArt.INK)
		canvas.draw_colored_polygon(torn, FLESH_DARK)
		canvas.draw_colored_polygon(_oval(Vector2(1.5, 0), Vector2(4.6, half * 0.78)), FLESH)
		canvas.draw_colored_polygon(_oval(Vector2(3.5, 0), Vector2(4.4, half * 0.36)), InkArt.INK)
		canvas.draw_colored_polygon(_oval(Vector2(4.0, 0), Vector2(3.2, half * 0.25)), BONE))


static func _pelvis(canvas: InkBatch, look: FigureLook, flash: float) -> void:
	var b: float = look.bulk
	solid(canvas, PackedVector2Array([Vector2(-18 * b, -7), Vector2(17 * b, -13), Vector2(20 * b, 8), Vector2(6 * b, 17), Vector2(-17 * b, 14)]), lit(look.trousers, flash), Vector2(-9 * b, 2))


static func _leg(
	canvas: InkBatch, base: Transform2D, look: FigureLook, hip: Vector2, angle: float, bend: float, is_far: bool, flash: float, parts: int = WHOLE
) -> void:
	var knee: Vector2 = hip + _down(angle) * THIGH
	var ankle: Vector2 = knee + _down(angle - bend) * SHIN
	var side: String = "far" if is_far else "near"
	var has_thigh: bool = parts & (Part.FAR_THIGH if is_far else Part.NEAR_THIGH)
	if parts & (Part.FAR_SHIN if is_far else Part.NEAR_SHIN):
		_part(canvas, base * Transform2D(-(angle - bend) * 0.4, ankle), look, StringName("boot_" + side), flash, func() -> void: _boot(canvas, look, is_far, flash))
		_part(canvas, base * Transform2D((ankle - knee).angle(), knee), look, StringName("shin_" + side), flash, func() -> void: _shin(canvas, look, is_far, flash))
		if not has_thigh:
			_stump(canvas, base * Transform2D((knee - ankle).angle(), knee), look, 12.0 * look.bulk)
	elif has_thigh:
		_stump(canvas, base * Transform2D((knee - hip).angle(), knee), look, 12.5 * look.bulk)
	if not has_thigh:
		if parts & Part.BODY and parts & LEGS:
			_stump(canvas, base * Transform2D((knee - hip).angle(), hip + (knee - hip) * 0.16), look, 15.0 * look.bulk)
		return
	if parts & LEGS != LEGS and not parts & Part.BODY:
		_stump(canvas, base * Transform2D((hip - knee).angle(), hip), look, 15.0 * look.bulk)
	_part(canvas, base * Transform2D((knee - hip).angle(), hip), look, StringName("thigh_" + side), flash, func() -> void: _thigh(canvas, look, is_far, flash))


static func _arm(
	canvas: InkBatch, base: Transform2D, look: FigureLook, shoulder: Vector2, angle: float, bend: float, is_far: bool, flash: float,
	hold: StringName, turn: float, is_left: bool, parts: int = WHOLE
) -> void:
	var elbow: Vector2 = shoulder + _down(angle) * UPPER_ARM
	var hand: Vector2 = elbow + _down(angle + bend) * FOREARM
	var side: String = "far" if is_far else "near"
	# The shadow stays underneath when an arm is raised.
	var upper: String = side + ("_up" if elbow.y < shoulder.y else "")
	var lower: String = side + ("_up" if hand.y < elbow.y else "")
	var has_upper: bool = parts & (Part.FAR_ARM if is_far else Part.NEAR_ARM)
	if not has_upper and parts & Part.BODY:
		_stump(canvas, base * Transform2D((elbow - shoulder).angle(), shoulder), look, 13.0 * look.bulk)
	elif has_upper and not parts & Part.BODY:
		_stump(canvas, base * Transform2D((shoulder - elbow).angle(), shoulder), look, 13.0 * look.bulk)
	if has_upper:
		_part(canvas, base * Transform2D((elbow - shoulder).angle(), shoulder), look, StringName("arm_" + upper), flash, func() -> void: _upper_arm(canvas, look, is_far, elbow.y < shoulder.y, flash))
	if not parts & (Part.FAR_HAND if is_far else Part.NEAR_HAND):
		if has_upper:
			_stump(canvas, base * Transform2D((elbow - shoulder).angle(), elbow), look, 10.0 * look.bulk)
		return
	if not has_upper:
		_stump(canvas, base * Transform2D((elbow - hand).angle(), elbow), look, 10.5 * look.bulk)
	# A hand behind the weapon leaves the grip free, so the sleeve or skin ends at the wrist.
	var is_behind: bool = not is_left and not hold in HandArt.EMPTY and hold != &"palm"
	_part(canvas, base * Transform2D((hand - elbow).angle(), elbow), look, StringName(("wrist_" if is_behind else "forearm_") + lower), flash, func() -> void: _forearm(canvas, look, is_far, hand.y < elbow.y, is_behind, flash))
	if not is_behind:
		HandArt.draw_hand(canvas, base, look, hand, (hand - elbow).angle(), is_far, flash)
	if hold != &"palm":
		HandArt.draw(canvas, base, look, hand, (hand - elbow).angle(), hold, turn, is_far, is_left, flash)


static func _tone(color: Color, is_far: bool, flash: float) -> Color:
	return lit(color.darkened(0.28) if is_far else color, flash)


static func _thigh(canvas: InkBatch, look: FigureLook, is_far: bool, flash: float) -> void:
	var color: Color = _tone(look.trousers, is_far, flash)
	solid(canvas, scaled(THIGH_SHAPE, look.bulk), color, Vector2(0, 13.0 * look.bulk))
	if FigureLook.has_color(look.stripe):
		canvas.draw_line(Vector2(0, -4 * look.bulk), Vector2(50, -3 * look.bulk), _tone(look.stripe, is_far, flash), 5.0)
	stroke(canvas, Vector2(2, -12 * look.bulk), Vector2(20, -2), 5.0)
	stroke(canvas, Vector2(50, 7 * look.bulk), Vector2(33, 1), 4.0)


static func _shin(canvas: InkBatch, look: FigureLook, is_far: bool, flash: float) -> void:
	var b: float = look.bulk
	var color: Color = _tone(look.trousers, is_far, flash)
	solid(canvas, scaled(SHIN_SHAPE, b), color, Vector2(0, 11.0 * b))
	stroke(canvas, Vector2(1, 9 * b), Vector2(18, 0), 4.5)
	# The boot's shaft, with trousers bunched above it.
	solid(canvas, PackedVector2Array([Vector2(22, -11 * b), Vector2(27, -11.5 * b), Vector2(50, -9), Vector2(50, 10), Vector2(28, 14 * b), Vector2(22, 14.5 * b)]), _tone(look.boots, is_far, flash), Vector2(0, 11))
	canvas.draw_line(Vector2(27, -11 * b), Vector2(28, 13 * b), InkArt.INK, 2.5)
	for i: int in 3:
		canvas.draw_line(Vector2(33 + i * 5, -10), Vector2(35 + i * 5, -2), InkArt.INK, 2.0)
	if look.knee_pads:
		solid(canvas, PackedVector2Array([Vector2(-10, -8 * b), Vector2(-3, -16 * b), Vector2(9, -15 * b), Vector2(13, -7 * b), Vector2(6, 1), Vector2(-7, 1)]), _tone(Color(0.24, 0.25, 0.28), is_far, flash), Vector2(0, 7), 2.6)


static func _boot(canvas: InkBatch, look: FigureLook, is_far: bool, flash: float) -> void:
	solid(canvas, scaled(BOOT, 1.0), _tone(look.boots, is_far, flash), Vector2(-3, 9))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(-11, 8), Vector2(29, 8), Vector2(28, 13), Vector2(-11, 13)]), InkArt.INK)


static func _upper_arm(canvas: InkBatch, look: FigureLook, is_far: bool, is_raised: bool, flash: float) -> void:
	var b: float = look.bulk
	var color: Color = _tone(look.skin if look.bare_arms else look.top, is_far, flash)
	solid(canvas, scaled(UPPER_ARM_SHAPE, b), color, Vector2(0, (-11.0 if is_raised else 11.0) * b))
	if look.bare_arms:
		# The edge between shoulder and biceps.
		stroke(canvas, Vector2(13, 4 * b), Vector2(17, -9 * b), 3.0)
		if look.tattoos:
			_tattoo(canvas, UPPER_ARM, 10.0 * b)
	else:
		stroke(canvas, Vector2(34, -8 * b), Vector2(24, 2), 4.0)
		stroke(canvas, Vector2(38, 5 * b), Vector2(26, 3), 3.5)
	if FigureLook.has_color(look.stripe):
		canvas.draw_line(Vector2(-6, -2), Vector2(39, -1), _tone(look.stripe, is_far, flash), 5.0)
	# One shoulder is armoured, the same one whichever way he looks.
	if FigureLook.has_color(look.pauldron) and is_far == faces_left:
		solid(canvas, PackedVector2Array([Vector2(-15, -4 * b), Vector2(-8, -20 * b), Vector2(9, -22 * b), Vector2(23, -13 * b), Vector2(24, 9 * b), Vector2(8, 18 * b), Vector2(-10, 13 * b)]), lit(look.pauldron, flash), Vector2(0, 13 * b))
		for at: Vector2 in [Vector2(12, -12), Vector2(17, 1), Vector2(10, 10)]:
			stroke(canvas, at * Vector2(1, b), at * Vector2(1, b) + Vector2(11, 0), 7.0, lit(Color(0.85, 0.86, 0.9), flash))


static func _forearm(canvas: InkBatch, look: FigureLook, is_far: bool, is_raised: bool, is_short: bool, flash: float) -> void:
	var b: float = look.bulk
	if is_short:
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.8, 1.0))
	var is_bare: bool = look.bare_arms or look.rolled
	var dark: Vector2 = Vector2(0, (-9.0 if is_raised else 9.0) * b)
	solid(canvas, scaled(FOREARM_SHAPE, b), _tone(look.skin if is_bare else look.top, is_far, flash), dark)
	if look.rolled and not look.bare_arms:
		solid(canvas, PackedVector2Array([Vector2(-8, -9 * b), Vector2(6, -14 * b), Vector2(9, -14 * b), Vector2(8, 13 * b), Vector2(-7, 9 * b)]), _tone(look.top, is_far, flash), dark)
	if FigureLook.has_color(look.wraps):
		var cloth: Color = _tone(look.wraps, is_far, flash)
		solid(canvas, PackedVector2Array([Vector2(8, -14 * b), Vector2(22, -11.5 * b), Vector2(38, -7.5 * b), Vector2(38, 7.5 * b), Vector2(15, 13 * b), Vector2(8, 12 * b)]), cloth, dark, 2.6)
		for i: int in 4:
			canvas.draw_line(Vector2(12 + i * 7, -11 * b), Vector2(8 + i * 8, 10 * b), InkArt.INK, 1.8)
	elif look.tattoos and is_bare:
		_tattoo(canvas, FOREARM - 7.0, 8.5 * b)
	elif not is_bare:
		canvas.draw_line(Vector2(31, -8 * b), Vector2(31, 8 * b), InkArt.INK, 2.5)
	if FigureLook.has_color(look.stripe) and not is_bare:
		canvas.draw_line(Vector2(-2, -1), Vector2(30, 0), _tone(look.stripe, is_far, flash), 5.0)
	if look.bracelet and is_far == false:
		canvas.draw_line(Vector2(FOREARM - 6, -9 * b), Vector2(FOREARM - 6, 9 * b), InkArt.INK, 8.0)
		canvas.draw_line(Vector2(FOREARM - 6, -8 * b), Vector2(FOREARM - 6, 8 * b), lit(look.accent, flash), 5.0)
	canvas.draw_set_transform(Vector2.ZERO)


static func _tattoo(canvas: InkBatch, length: float, half: float) -> void:
	var color: Color = Color(0.07, 0.08, 0.15, 0.82)
	if faces_left:
		# The outside of the arm: two bands and a thorn, where the inside has chevrons.
		for at: float in [0.26, 0.42]:
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(length * at, -half), Vector2(length * (at + 0.09), -half * 0.96), Vector2(length * (at + 0.07), half * 0.7), Vector2(length * (at - 0.02), half * 0.74)]), color)
		stroke(canvas, Vector2(length * 0.58, -half * 0.5), Vector2(length * 0.98, half * 0.25), 6.0, color)
		stroke(canvas, Vector2(length * 0.62, half * 0.45), Vector2(length * 0.86, -half * 0.1), 4.0, color)
		return
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(length * 0.2, -half), Vector2(length * 0.34, -half), Vector2(length * 0.48, 0), Vector2(length * 0.34, half * 0.7), Vector2(length * 0.2, half * 0.7), Vector2(length * 0.33, 0)]), color)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(length * 0.5, -half * 0.9), Vector2(length * 0.62, -half * 0.8), Vector2(length * 0.8, 0), Vector2(length * 0.62, half * 0.6), Vector2(length * 0.5, half * 0.6), Vector2(length * 0.65, 0)]), color)
	stroke(canvas, Vector2(length * 0.78, 0), Vector2(length, -half * 0.3), 4.0, color)


static func _neck(canvas: InkBatch, look: FigureLook, flash: float) -> void:
	var b: float = look.bulk * (0.8 if look.soft else 1.0)
	solid(canvas, PackedVector2Array([Vector2(-12, -14 * b), Vector2(24, -11 * b), Vector2(24, 11 * b), Vector2(-12, 17 * b)]), lit(look.skin.darkened(0.12), flash), Vector2(0, -11 * b), 3.0, 0.0)


## Torn cloth hanging behind the legs, from the waist at the origin down +y.
static func _tail(canvas: InkBatch, look: FigureLook, flash: float) -> void:
	var b: float = look.bulk
	var long: float = 96.0 * look.tails
	var inside: Color = look.lining if FigureLook.has_color(look.lining) else look.top.darkened(0.35)
	solid(canvas, PackedVector2Array([
		Vector2(-15 * b, -8), Vector2(17 * b, -8), Vector2(21 * b, long * 0.5), Vector2(16 * b, long * 0.86), Vector2(9 * b, long * 0.74), Vector2(3 * b, long * 0.98),
		Vector2(-6 * b, long * 0.82), Vector2(-15 * b, long * 1.04), Vector2(-21 * b, long * 0.84), Vector2(-28 * b, long * 0.92), Vector2(-25 * b, long * 0.4),
	]), lit(inside, flash), Vector2(-9 * b, 0))


static func _flap(canvas: InkBatch, look: FigureLook, flash: float) -> void:
	var b: float = look.bulk
	var long: float = 74.0 * look.tails
	solid(canvas, PackedVector2Array([
		Vector2(-19 * b, -8), Vector2(-3 * b, -8), Vector2(-4 * b, long * 0.5), Vector2(-9 * b, long * 0.94), Vector2(-14 * b, long * 0.8), Vector2(-21 * b, long), Vector2(-24 * b, long * 0.45),
	]), lit(look.top, flash), Vector2(-7 * b, 0))


static func _scarf_end(canvas: InkBatch, look: FigureLook, flash: float) -> void:
	solid(canvas, PackedVector2Array([
		Vector2(-6, -4), Vector2(6, -4), Vector2(9, 26), Vector2(3, 48), Vector2(7, 70), Vector2(-3, 62), Vector2(-9, 74), Vector2(-8, 46), Vector2(-3, 24),
	]), lit(look.scarf, flash), Vector2(-5, 0), 2.8)


static func _plate(canvas: InkBatch) -> void:
	InkArt.shape(canvas, PackedVector2Array([Vector2(-26, -70), Vector2(30, -72), Vector2(26, -20), Vector2(4, -6), Vector2(-20, -20)]), Color(0.72, 0.78, 0.88), 4.0)
	canvas.draw_line(Vector2(4, -70), Vector2(4, -10), InkArt.INK, 3.0)


static func _oval(centre: Vector2, radii: Vector2) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i: int in 14:
		points.append(centre + Vector2.from_angle(TAU * i / 14.0) * radii)
	return points

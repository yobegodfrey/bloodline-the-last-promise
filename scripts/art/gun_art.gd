class_name GunArt
extends RefCounted
## Draws every firearm. The gripping hand is at the origin and the barrel points along +x; see WeaponGrip for the exact points.
## `action` runs from 0 to 1 as the slide, bolt or pump goes back.

const BLUED: Color = Color(0.27, 0.31, 0.39)
const DARK: Color = Color(0.17, 0.18, 0.23)
const STEEL: Color = Color(0.62, 0.67, 0.75)
const NICKEL: Color = Color(0.78, 0.8, 0.83)
const GOLD: Color = Color(0.93, 0.7, 0.24)
const BRASS: Color = Color(0.9, 0.68, 0.28)
const WALNUT: Color = Color(0.56, 0.33, 0.18)
const BEECH: Color = Color(0.74, 0.42, 0.17)
const OLIVE: Color = Color(0.42, 0.5, 0.31)
const SAND: Color = Color(0.7, 0.6, 0.42)
const BONE: Color = Color(0.92, 0.87, 0.75)
const LINE: float = 2.5
const SHEEN: Color = Color(1.0, 0.97, 0.9)


static func paint(ink: InkBatch, id: StringName, action: float, is_loaded: bool) -> void:
	match id:
		&"pistol":
			_pistol(ink, action, is_loaded)
		&"revolver":
			_revolver(ink)
		&"hand_cannon":
			_hand_cannon(ink)
		&"smg":
			_smg(ink)
		&"rifle":
			_rifle(ink, action, is_loaded)
		&"battle_rifle":
			_battle_rifle(ink)
		&"shotgun":
			_shotgun(ink, action)
		&"machine_gun":
			_machine_gun(ink)
		&"mounted":
			_mounted(ink)
		&"mag_pistol":
			_shape(ink, [-2, -22, 9, -22, 5, 4, -6, 4], DARK)
			_shape(ink, [-9, 3, 6, 3, 5, 8, -10, 8], BLUED)
			ink.draw_line(Vector2(0, -24), Vector2(9, -24), BRASS, 4.0)
		&"mag_rifle":
			_rifle_magazine(ink, Vector2(-22, -16))
			ink.draw_line(Vector2(-8, -26), Vector2(4, -26), BRASS, 4.0)
		&"shell":
			_shape(ink, [-3, -13, 11, -13, 11, -5, -3, -5], Color(0.8, 0.22, 0.17), 2.0)
			_shape(ink, [-8, -13.5, -3, -13.5, -3, -4.5, -8, -4.5], BRASS, 2.0)


## Mabullet's own: a steel slide on a dark frame, walnut on the grip.
static func _pistol(ink: InkBatch, action: float, is_loaded: bool) -> void:
	if is_loaded:
		_shape(ink, [-15, 14, 1, 14, 0, 19, -17, 19], BLUED)
	_shape(ink, [-9, -11, 7, -11, 1, 16, -15, 16], DARK)
	_shape(ink, [-7, -4, 3, -4, -1, 13, -11, 13], WALNUT, 1.6)
	_guard(ink, Vector2(6, -9), 15.0)
	_shape(ink, [-10, -15, 44, -15, 44, -9, 24, -9, 21, -7, 7, -7, -8, -9], DARK)
	ink.draw_rect(Rect2(28, -12.5, 13, 2.2), BLUED.lightened(0.2))
	# The barrel shows when the slide goes back.
	_shape(ink, [20, -22, 51, -22, 51, -17, 20, -17], BLUED, 2.0)
	var back: Vector2 = Vector2(-11.0 * action, 0)
	_shape(ink, [-17, -27, 45, -27, 48, -24, 48, -15, -13, -15, -18, -20], STEEL, LINE, back, Vector2(0, 5))
	_ribs(ink, back + Vector2(-11, -25), 4, 3.4, 8.0)
	_ribs(ink, back + Vector2(34, -25), 3, 3.4, 7.0)
	ink.draw_rect(Rect2(back + Vector2(10, -26), Vector2(14, 6)), InkArt.INK)
	ink.draw_rect(Rect2(Vector2(11, -24.5), Vector2(11, 3)), BRASS.darkened(0.1))
	_sheen(ink, back + Vector2(-6, -24.6), back + Vector2(8, -24.6), 1.8)
	_sheen(ink, back + Vector2(26, -24.6), back + Vector2(43, -24.6), 1.8)
	_sight(ink, back + Vector2(41, -27), 4.0)
	_sight(ink, back + Vector2(-13, -27), 4.0)
	_shape(ink, [-21, -24, -16, -22, -14, -16, -18, -16], DARK, 1.8)


## Long nickel barrel, fluted cylinder, curved wooden grip.
static func _revolver(ink: InkBatch) -> void:
	_shape(ink, [-7, -13, 6, -11, 3, 1, -2, 12, -12, 19, -20, 17, -19, 8, -12, 0], WALNUT)
	ink.draw_circle(Vector2(-6, 6), 2.2, BRASS)
	_guard(ink, Vector2(6, -9), 15.0)
	_shape(ink, [-13, -20, -9, -26, 26, -26, 26, -10, 8, -8, -8, -11], NICKEL.darkened(0.1))
	_shape(ink, [24, -25, 66, -24, 66, -16, 24, -15], NICKEL, LINE, Vector2.ZERO, Vector2(0, 4))
	_shape(ink, [26, -15.5, 56, -15.5, 53, -11, 26, -11], NICKEL.darkened(0.25), 2.0)
	_shape(ink, [64, -25.5, 69, -25.5, 69, -14.5, 64, -14.5], NICKEL.darkened(0.2), 2.0)
	_shape(ink, [54, -24.5, 64, -31, 65, -24.5], DARK, 1.8)
	# The cylinder bulges on both sides of the frame.
	_shape(ink, [3, -28, 21, -28, 23, -25, 23, -10, 21, -7, 3, -7, 1, -10, 1, -25], NICKEL, LINE, Vector2.ZERO, Vector2(0, 6))
	for y: float in [-23.0, -17.5, -12.0]:
		ink.draw_line(Vector2(8, y), Vector2(21, y), InkArt.INK, 2.4)
	_sheen(ink, Vector2(5, -25.5), Vector2(19, -25.5), 1.8)
	_sheen(ink, Vector2(28, -22), Vector2(60, -21.4), 1.8)
	_shape(ink, [-20, -32, -14, -31, -8, -23, -12, -19], DARK, 2.0)


## Far too large and covered in gold, with holes cut in the end of the slide.
static func _hand_cannon(ink: InkBatch) -> void:
	_shape(ink, [-10, -11, 8, -11, 3, 18, -15, 18], GOLD.darkened(0.3))
	_shape(ink, [-8, -5, 5, -5, 1, 14, -12, 14], BONE, 1.8)
	_guard(ink, Vector2(7, -9), 16.0)
	_shape(ink, [-12, -16, 58, -16, 58, -8, 30, -8, 26, -6, 6, -6, -10, -9], GOLD.darkened(0.25))
	_shape(ink, [-19, -30, 50, -31, 66, -28, 66, -15, -15, -15, -20, -21], GOLD, LINE + 0.4, Vector2.ZERO, Vector2(0, 6))
	_shape(ink, [64, -27, 71, -26, 71, -18, 64, -17], DARK, 2.0)
	_ribs(ink, Vector2(-13, -28), 5, 3.2, 10.0)
	ink.draw_rect(Rect2(9, -29, 16, 6), InkArt.INK)
	for i: int in 3:
		ink.draw_rect(Rect2(46 + i * 6, -28, 3, 6), InkArt.INK)
	# Engraving.
	ink.draw_polyline(PackedVector2Array([Vector2(5, -19), Vector2(12, -21.5), Vector2(19, -18.5), Vector2(27, -21.5), Vector2(35, -18.5), Vector2(42, -20.5)]), GOLD.darkened(0.5), 1.5)
	_sheen(ink, Vector2(-10, -28), Vector2(6, -28.4), 2.2)
	_sheen(ink, Vector2(28, -28.6), Vector2(44, -28.8), 2.2)
	_sight(ink, Vector2(58, -29), 5.0)
	_sight(ink, Vector2(-15, -30), 5.0)
	_shape(ink, [-24, -28, -18, -26, -15, -17, -20, -17], GOLD.darkened(0.45), 1.8)


## Short and square, a long straight magazine in front, a pierced sleeve and a wire stock.
static func _smg(ink: InkBatch) -> void:
	ink.draw_polyline(PackedVector2Array([Vector2(-16, -21), Vector2(-46, -21), Vector2(-50, 2), Vector2(-43, 2), Vector2(-40, -13), Vector2(-16, -12)]), InkArt.INK, 6.5)
	ink.draw_polyline(PackedVector2Array([Vector2(-16, -21), Vector2(-46, -21), Vector2(-50, 2), Vector2(-43, 2), Vector2(-40, -13), Vector2(-16, -12)]), STEEL, 2.4)
	_grip(ink, DARK)
	_guard(ink, Vector2(6, -9), 13.0)
	_shape(ink, [27, -10, 39, -10, 39, 34, 27, 34], BLUED.lightened(0.08), LINE, Vector2.ZERO, Vector2(3, 0))
	for y: int in 3:
		ink.draw_line(Vector2(30, 14 + y * 6), Vector2(37, 14 + y * 6), InkArt.INK, 1.6)
	_shape(ink, [25, 33, 41, 33, 41, 38, 25, 38], DARK, 2.0)
	_shape(ink, [66, -19, 78, -19, 78, -13, 66, -13], DARK, 2.0)
	_shape(ink, [40, -24, 70, -24, 70, -8, 40, -8], BLUED, LINE, Vector2.ZERO, Vector2(0, 5))
	for i: int in 4:
		ink.draw_circle(Vector2(46 + i * 6.4, -19.5), 2.0, InkArt.INK)
		ink.draw_circle(Vector2(46 + i * 6.4, -12.5), 2.0, InkArt.INK)
	_shape(ink, [-19, -27, 42, -27, 42, -7, 6, -7, -14, -9, -19, -14], BLUED.lightened(0.1), LINE, Vector2.ZERO, Vector2(0, 7))
	ink.draw_rect(Rect2(0, -24, 17, 5), InkArt.INK)
	_shape(ink, [20, -32, 27, -32, 27, -26, 20, -26], STEEL, 2.0)
	_sheen(ink, Vector2(-14, -24.4), Vector2(-3, -24.4), 2.0)
	_sheen(ink, Vector2(22, -24.4), Vector2(38, -24.4), 2.0)
	ink.draw_line(Vector2(-13, -13), Vector2(8, -13), GOLD, 2.4)
	_sight(ink, Vector2(64, -24), 6.0)
	_sight(ink, Vector2(-15, -27), 4.0)


## Olive handguard, a glass sight on top, a ribbed magazine and an open stock.
static func _rifle(ink: InkBatch, action: float, is_loaded: bool) -> void:
	_shape(ink, [-32, -21, -12, -21, -12, -14, -32, -14], DARK)
	_shape(ink, [-55, -23, -30, -24, -26, -20, -27, -12, -37, -10, -49, 6, -56, 6], OLIVE, LINE, Vector2.ZERO, Vector2(-2, 6))
	_shape(ink, [-46, -13, -38, -13, -47, -2], InkArt.INK, 0.0)
	_shape(ink, [-59, -24, -54, -24, -54, 7, -59, 7], DARK, 2.0)
	if is_loaded:
		_rifle_magazine(ink, Vector2.ZERO)
	_grip(ink, DARK)
	_guard(ink, Vector2(5, -9), 11.0)
	_shape(ink, [68, -19, 94, -19, 94, -13, 68, -13], BLUED, 2.2)
	_shape(ink, [90, -21, 104, -21, 104, -11, 90, -11], DARK, 2.2)
	for i: int in 2:
		ink.draw_line(Vector2(95 + i * 4.5, -19), Vector2(95 + i * 4.5, -13), STEEL, 1.8)
	_shape(ink, [30, -25, 72, -24, 72, -8, 30, -7], OLIVE, LINE, Vector2.ZERO, Vector2(0, 6))
	for i: int in 4:
		_shape(ink, [36 + i * 9, -20, 41 + i * 9, -20, 40 + i * 9, -15.5, 35 + i * 9, -15.5], InkArt.INK, 0.0)
	_sheen(ink, Vector2(33, -22.6), Vector2(66, -21.8), 1.8)
	_shape(ink, [-16, -26, 32, -26, 32, -8, 8, -8, 4, -6, -9, -7, -16, -14], BLUED, LINE, Vector2.ZERO, Vector2(0, 7))
	ink.draw_rect(Rect2(9, -23, 15, 6), InkArt.INK)
	ink.draw_rect(Rect2(10.0 - 6.0 * action, -21.5, 10, 3), BRASS if action < 0.2 else STEEL)
	ink.draw_circle(Vector2(-4, -13), 2.0, STEEL)
	ink.draw_circle(Vector2(27, -12), 1.8, STEEL)
	_sheen(ink, Vector2(-12, -23.6), Vector2(5, -23.6), 1.8)
	# The handle he pulls to load.
	_shape(ink, [38, -29, 48, -29, 48, -24, 38, -24], STEEL, 1.8, Vector2(-11.0 * action, 0), Vector2.ZERO)
	_shape(ink, [2, -30, 20, -30, 20, -25, 2, -25], DARK, 1.8)
	_shape(ink, [-3, -41, 24, -41, 28, -38, 28, -30, -3, -30], DARK, LINE, Vector2.ZERO, Vector2(0, 4))
	_shape(ink, [25, -40, 30, -40, 30, -31, 25, -31], Color(0.35, 0.8, 0.85), 1.8)
	_sheen(ink, Vector2(1, -38.4), Vector2(18, -38.4), 1.8)
	_shape(ink, [64, -24, 67, -33, 70, -33, 72, -24], DARK, 1.8)


static func _rifle_magazine(ink: InkBatch, at: Vector2) -> void:
	_shape(ink, [12, -9, 27, -9, 29, 4, 34, 18, 21, 23, 14, 8], SAND, LINE, at, Vector2(4, 0))
	for i: int in 3:
		ink.draw_line(at + Vector2(16 + i * 1.4, 1 + i * 6), at + Vector2(27 + i * 1.8, -1 + i * 6), InkArt.INK, 1.6)


## Bright wood, a deep curved magazine, a gas tube over the barrel and a tall front sight.
static func _battle_rifle(ink: InkBatch) -> void:
	_shape(ink, [-58, -17, -20, -23, -12, -21, -12, -9, -24, -10, -56, 9], BEECH, LINE, Vector2.ZERO, Vector2(0, 8))
	_shape(ink, [-61, -18, -56, -18, -54, 9, -59, 10], DARK, 2.0)
	ink.draw_line(Vector2(-48, -10), Vector2(-26, -16), BEECH.darkened(0.35), 1.8)
	_shape(ink, [15, -8, 29, -8, 33, 8, 43, 23, 30, 31, 19, 14], DARK.lightened(0.12), LINE, Vector2.ZERO, Vector2(4, 0))
	for i: int in 3:
		ink.draw_line(Vector2(20 + i * 3.0, 4 + i * 7), Vector2(31 + i * 3.4, 0 + i * 7), STEEL.darkened(0.3), 1.8)
	_grip(ink, BEECH.darkened(0.12))
	_guard(ink, Vector2(5, -9), 11.0)
	_shape(ink, [58, -18, 96, -18, 96, -12, 58, -12], DARK, 2.2)
	_shape(ink, [94, -20, 103, -18, 103, -10, 97, -10, 94, -12], STEEL.darkened(0.2), 2.2)
	_shape(ink, [30, -28, 76, -27, 76, -21, 30, -21], BLUED, 2.2, Vector2.ZERO, Vector2(0, 3))
	_shape(ink, [29, -21, 62, -21, 65, -17, 62, -8, 29, -7], BEECH, LINE, Vector2.ZERO, Vector2(0, 6))
	ink.draw_line(Vector2(34, -15), Vector2(57, -16), BEECH.darkened(0.35), 1.8)
	_shape(ink, [76, -20, 79, -35, 84, -35, 87, -20], DARK, 2.0)
	_shape(ink, [-16, -24, -8, -28, 32, -28, 32, -7, 8, -7, -14, -9], BLUED.darkened(0.08), LINE, Vector2.ZERO, Vector2(0, 8))
	ink.draw_rect(Rect2(6, -24, 17, 5), InkArt.INK)
	_shape(ink, [16, -26, 25, -26, 25, -22, 16, -22], STEEL, 1.8)
	ink.draw_line(Vector2(-8, -14), Vector2(12, -12), STEEL.darkened(0.2), 2.2)
	_sheen(ink, Vector2(-6, -25.6), Vector2(4, -25.6), 1.8)
	_shape(ink, [22, -33, 32, -31, 32, -27, 22, -27], DARK, 1.8)


## Two steel tubes, walnut at both ends, and spare shells on the side.
static func _shotgun(ink: InkBatch, action: float) -> void:
	_shape(ink, [-60, -16, -24, -22, -8, -21, 4, -9, 2, 4, -6, 11, -13, 6, -16, -4, -30, -5, -57, 9], WALNUT, LINE, Vector2.ZERO, Vector2(0, 8))
	_shape(ink, [-64, -17, -58, -17, -55, 9, -61, 10], Color(0.3, 0.16, 0.13), 2.0)
	ink.draw_line(Vector2(-50, -9), Vector2(-28, -14), WALNUT.darkened(0.35), 1.8)
	ink.draw_line(Vector2(-44, -4), Vector2(-30, -8), WALNUT.darkened(0.35), 1.4)
	_guard(ink, Vector2(3, -8), 14.0)
	_shape(ink, [28, -15, 92, -15, 92, -8, 28, -8], STEEL.darkened(0.25), 2.2, Vector2.ZERO, Vector2(0, 3))
	_shape(ink, [90, -16, 97, -16, 97, -7, 90, -7], BRASS, 2.0)
	_shape(ink, [26, -24, 108, -24, 108, -15, 26, -15], BLUED, LINE, Vector2.ZERO, Vector2(0, 4))
	_sheen(ink, Vector2(32, -21.8), Vector2(102, -21.8), 1.8)
	ink.draw_circle(Vector2(103, -26.5), 3.2, InkArt.INK)
	ink.draw_circle(Vector2(103, -26.5), 1.8, BRASS)
	var back: Vector2 = Vector2(-WeaponGrip.PUMP * action, 0)
	_shape(ink, [38, -18, 68, -18, 71, -14, 70, -4, 38, -4, 36, -10], WALNUT.lightened(0.08), LINE, back, Vector2(0, 6))
	for i: int in 5:
		ink.draw_line(back + Vector2(42 + i * 5.6, -15), back + Vector2(42 + i * 5.6, -6), InkArt.INK, 1.7)
	_shape(ink, [-14, -25, 32, -25, 32, -7, 4, -7, -10, -12], STEEL, LINE, Vector2.ZERO, Vector2(0, 7))
	ink.draw_rect(Rect2(8, -22, 16, 5), InkArt.INK)
	if action < 0.5:
		ink.draw_rect(Rect2(9, -20.6, 13, 2.6), STEEL.darkened(0.3))
	else:
		ink.draw_rect(Rect2(9, -21.4, 10, 4), Color(0.8, 0.22, 0.17))
	for i: int in 4:
		_shape(ink, [-6 + i * 6, -15, -1.6 + i * 6, -15, -1.6 + i * 6, -6, -6 + i * 6, -6], Color(0.78, 0.25, 0.18), 1.5, Vector2.ZERO, Vector2.ZERO)
		ink.draw_rect(Rect2(-6 + i * 6, -8, 4.4, 2.4), BRASS)
	_sheen(ink, Vector2(-9, -22.6), Vector2(6, -22.6), 1.8)


## Heavy and square: a pierced jacket around the barrel, a drum of belt below, folded legs and a carrying handle.
static func _machine_gun(ink: InkBatch) -> void:
	_shape(ink, [-58, -24, -24, -27, -24, -9, -38, -7, -48, 6, -58, 7], DARK, LINE, Vector2.ZERO, Vector2(0, 8))
	_shape(ink, [-62, -25, -57, -25, -57, 8, -62, 8], OLIVE.darkened(0.3), 2.0)
	_grip(ink, DARK)
	_guard(ink, Vector2(5, -8), 10.0)
	_shape(ink, [10, 0, 44, 0, 46, 8, 44, 32, 10, 32, 8, 8], OLIVE, LINE + 0.4, Vector2.ZERO, Vector2(0, 10))
	ink.draw_line(Vector2(14, 14), Vector2(40, 14), OLIVE.darkened(0.45), 2.0)
	ink.draw_line(Vector2(14, 21), Vector2(40, 21), OLIVE.darkened(0.45), 2.0)
	_shape(ink, [96, -20, 112, -20, 112, -10, 96, -10], DARK, 2.2)
	_shape(ink, [108, -24, 119, -22, 119, -8, 108, -6], STEEL.darkened(0.3), 2.2)
	_shape(ink, [34, -28, 98, -27, 98, -5, 34, -4], BLUED, LINE + 0.3, Vector2.ZERO, Vector2(0, 8))
	for i: int in 6:
		ink.draw_circle(Vector2(44 + i * 9, -21), 2.7, InkArt.INK)
		ink.draw_circle(Vector2(48 + i * 9, -13), 2.7, InkArt.INK)
	ink.draw_line(Vector2(92, -3), Vector2(60, 2), InkArt.INK, 7.0)
	ink.draw_line(Vector2(92, -3), Vector2(60, 2), STEEL.darkened(0.15), 3.0)
	_shape(ink, [-28, -33, 38, -34, 38, -2, 8, -2, -20, -6, -28, -14], BLUED.darkened(0.15), LINE + 0.3, Vector2.ZERO, Vector2(0, 11))
	# The belt climbs out of its box.
	for i: int in 4:
		_shape(ink, [14 + i * 6, -11, 18 + i * 6, -11, 18 + i * 6, 2, 14 + i * 6, 2], BRASS, 1.4, Vector2.ZERO, Vector2.ZERO)
	ink.draw_line(Vector2(-22, -26), Vector2(30, -27), STEEL.darkened(0.25), 2.0)
	_sheen(ink, Vector2(-22, -31), Vector2(12, -31.6), 1.8)
	ink.draw_polyline(PackedVector2Array([Vector2(20, -34), Vector2(24, -46), Vector2(48, -46), Vector2(50, -28)]), InkArt.INK, 8.0)
	ink.draw_polyline(PackedVector2Array([Vector2(20, -34), Vector2(24, -46), Vector2(48, -46), Vector2(50, -28)]), DARK.lightened(0.15), 3.6)
	_sight(ink, Vector2(90, -27), 8.0)


## A heavy gun for a tripod. The pivot is 70 in front of the grip.
static func _mounted(ink: InkBatch) -> void:
	# Barrel, jacket with holes, and a muzzle like a trumpet.
	_shape(ink, [120, -23, 206, -21, 206, -13, 120, -11], STEEL.darkened(0.35), LINE + 0.3)
	_shape(ink, [112, -28, 172, -26, 172, -8, 112, -6], BLUED, LINE + 0.4, Vector2.ZERO, Vector2(0, 8))
	for i: int in 5:
		ink.draw_circle(Vector2(121 + i * 11, -17), 3.4, InkArt.INK)
	_shape(ink, [200, -24, 217, -28, 217, -6, 200, -10], DARK, LINE)
	# The housing, with the belt feeding in on this side.
	_shape(ink, [8, -36, 114, -34, 114, -2, 88, 2, 20, 2, 8, -4], OLIVE.darkened(0.12), LINE + 0.8, Vector2.ZERO, Vector2(0, 13))
	_shape(ink, [14, -44, 78, -43, 84, -34, 10, -35], OLIVE.lightened(0.08), LINE, Vector2.ZERO, Vector2(0, 4))
	ink.draw_line(Vector2(18, -22), Vector2(106, -21), OLIVE.darkened(0.5), 2.2)
	for x: float in [18.0, 104.0]:
		ink.draw_circle(Vector2(x, -28), 2.6, InkArt.INK)
	_sheen(ink, Vector2(22, -40), Vector2(66, -39.6), 2.0)
	_shape(ink, [58, -26, 92, -26, 92, -6, 58, -6], DARK, 2.2)
	for i: int in 5:
		_shape(ink, [61 + i * 6, -24, 65 + i * 6, -24, 65 + i * 6, -8, 61 + i * 6, -8], BRASS, 1.4, Vector2.ZERO, Vector2.ZERO)
	_sight(ink, Vector2(24, -44), 12.0)
	_sight(ink, Vector2(166, -27), 9.0)
	# Where the hands go: a slanted grip with its trigger, and a handle under the housing.
	_shape(ink, [-12, -24, 10, -30, 10, -6, -8, -8], DARK, LINE)
	_grip(ink, DARK.lightened(0.06))
	_guard(ink, Vector2(6, -8), 13.0)
	_shape(ink, [38, 0, 52, 0, 50, 26, 40, 26], DARK.lightened(0.06), LINE)
	_ribs(ink, Vector2(41, 8), 3, 3.6, 12.0)


static func _grip(ink: InkBatch, color: Color) -> void:
	_shape(ink, [-9, -9, 6, -9, 1, 15, -14, 15], color)


static func _guard(ink: InkBatch, at: Vector2, width: float) -> void:
	var line: PackedVector2Array = [at, at + Vector2(1.5, 8), at + Vector2(width - 4.0, 9.5), at + Vector2(width, 1)]
	ink.draw_polyline(line, InkArt.INK, 5.0)
	ink.draw_polyline(line, STEEL.darkened(0.2), 1.8)
	ink.draw_line(at + Vector2(width * 0.42, 0), at + Vector2(width * 0.36, 6), InkArt.INK, 2.6)


## Grooves for the fingers.
static func _ribs(ink: InkBatch, at: Vector2, count: int, gap: float, height: float) -> void:
	for i: int in count:
		ink.draw_line(at + Vector2(i * gap, 0), at + Vector2(i * gap - 1.2, height), InkArt.INK, 1.5)


static func _sight(ink: InkBatch, foot: Vector2, height: float) -> void:
	ink.draw_colored_polygon(PackedVector2Array([foot + Vector2(-3, 0), foot + Vector2(-1.5, -height), foot + Vector2(2, -height), foot + Vector2(3, 0)]), InkArt.INK)


## A streak of light on metal.
static func _sheen(ink: InkBatch, from: Vector2, to: Vector2, width: float) -> void:
	ink.draw_line(from, to, Color(SHEEN, 0.75), width)


## `at` moves the shape. Numbers are x and y in turn.
static func _shape(ink: InkBatch, numbers: Array, color: Color, line: float = LINE, at: Vector2 = Vector2.ZERO, dark: Vector2 = Vector2(0, 4)) -> void:
	var points: PackedVector2Array = []
	for i: int in range(0, numbers.size(), 2):
		points.append(at + Vector2(numbers[i], numbers[i + 1]))
	FigureArt.solid(ink, points, color, dark, line, 0.3)

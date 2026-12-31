class_name WarningArt
extends RefCounted
## Warnings drawn like the sound effects of a comic page. Two kinds with a language of their own:
##
##   red      cannot be parried. A torn blade of a panel with saw teeth and a spear head, filling up from his feet, and a
##            ragged star with two exclamation marks over his head
##   yellow   can be parried. A row of slanted tiles with arrows that light up one after another like a countdown, and a
##            shield over his head
##
## Both point the way the blow goes, and cover exactly the ground from AttackRegion.

const RED: Color = Color(0.96, 0.13, 0.1)
const RED_DARK: Color = Color(0.45, 0.02, 0.07)
const YELLOW: Color = Color(1.0, 0.83, 0.12)
const YELLOW_DARK: Color = Color(0.55, 0.32, 0.02)
const PAPER: Color = Color(1.0, 0.97, 0.88)
const TILE: float = 46.0
const TOOTH: float = 38.0
## Half the height of a panel on the ground.
const HALF: float = 17.0
const STAR_POINTS: int = 9

static var _star: PackedVector2Array = []
static var _crater: PackedVector2Array = []


## `ground` comes from AttackRegion.get_ground(), `progress` runs from 0 to 1, `clock` is any running time.
static func paint_ground(ink: InkBatch, foot: Vector2, facing: int, ground: Vector2, progress: float, is_red: bool, clock: float) -> void:
	var sides: Array = [[facing, ground.y]]
	if ground.x < 0.0:
		sides.append([-facing, -ground.x])
		_paint_ring(ink, foot, progress, is_red, clock)
	for side: Array in sides:
		# Leaning a little, like everything that lies on the street.
		var place: Transform2D = Transform2D(Vector2(side[0], 0.0), Vector2(-0.35 * side[0], 1.0), foot)
		if is_red:
			_paint_blade(ink, place, side[1], progress, clock)
		else:
			_paint_tiles(ink, place, side[1], progress, clock)


static func _paint_blade(ink: InkBatch, place: Transform2D, length: float, progress: float, clock: float) -> void:
	var calm: bool = SettingsManager.get_value(&"reduced_effects")
	var last: bool = progress > 0.78
	var beat: float = 0.0 if calm else sin(clock * (34.0 if last else 15.0))
	var body: float = maxf(length - TOOTH, 10.0)
	ink.draw_set_transform_matrix(place)
	# The ink first, then the paper it is torn from.
	var swell: float = 1.0 + 0.1 * beat
	for layer: Array in [[6.0, InkArt.INK, 0.92], [0.0, RED_DARK, 0.72]]:
		var grow: float = layer[0]
		var color: Color = Color(layer[1], layer[2])
		ink.draw_set_transform_matrix(place)
		ink.draw_rect(Rect2(0, -HALF - grow, body, (HALF + grow) * 2.0), color)
		ink.draw_colored_polygon(PackedVector2Array([Vector2(body, -HALF - 11.0 - grow * 1.6), Vector2(length + grow * 1.2, 0), Vector2(body, HALF + 11.0 + grow * 1.6)]), color)
		_teeth(ink, place, body, grow, swell, color)
	ink.draw_set_transform_matrix(place)
	var filled: float = body * progress
	ink.draw_rect(Rect2(0, -HALF + 3.0, filled, HALF * 2.0 - 6.0), Color(RED if not last or beat < 0.3 else Color(1.0, 0.75, 0.6), 0.95))
	if progress > 0.9:
		ink.draw_colored_polygon(PackedVector2Array([Vector2(body, -HALF - 6.0), Vector2(length - 8.0, 0), Vector2(body, HALF + 6.0)]), RED)
	# Screentone, and arrow heads that rush toward the end.
	var run: float = 0.0 if calm else fmod(clock * 190.0, 74.0)
	var at: float = run + 14.0
	while at < body - 16.0:
		ink.draw_set_transform_matrix(place * Transform2D(0.0, Vector2(at, 0.0)))
		ink.draw_colored_polygon(PackedVector2Array([Vector2(-9, -12), Vector2(15, 0), Vector2(-9, 12), Vector2(-1, 0)]), Color(PAPER if at < filled else RED, 0.92 if at < filled else 0.75))
		at += 74.0


static func _teeth(ink: InkBatch, place: Transform2D, body: float, grow: float, swell: float, color: Color) -> void:
	var count: int = maxi(int(body / 30.0), 1)
	var wide: float = body / count
	for i: int in count:
		for side: float in [-1.0, 1.0]:
			var high: float = (9.0 + 6.0 * absf(sin(i * 2.7 + side))) * swell + grow
			ink.draw_set_transform_matrix(place * Transform2D(0.0, Vector2(wide / 30.0, side * high / 10.0), 0.0, Vector2(i * wide, side * (HALF - 1.0 + grow * 0.6))))
			ink.draw_colored_polygon(PackedVector2Array([Vector2(1, 0), Vector2(21, 10), Vector2(29, 0)]), color)


static func _paint_tiles(ink: InkBatch, place: Transform2D, length: float, progress: float, clock: float) -> void:
	var calm: bool = SettingsManager.get_value(&"reduced_effects")
	var count: int = maxi(roundi(length / TILE), 1)
	var wide: float = length / count
	var lit: float = progress * count
	for i: int in count:
		var is_lit: bool = i < lit
		# The newest tile jumps.
		var hop: float = 0.0 if calm else maxf(1.0 - absf(lit - i - 0.5) * 1.6, 0.0)
		ink.draw_set_transform_matrix(place * Transform2D(0.0, Vector2(wide / TILE, 1.0 + hop * 0.22), 0.0, Vector2(i * wide, -hop * 4.0)))
		ink.draw_colored_polygon(PackedVector2Array([Vector2(-1, -15), Vector2(41, -15), Vector2(48, 15), Vector2(6, 15)]), Color(InkArt.INK, 0.94))
		ink.draw_colored_polygon(PackedVector2Array([Vector2(4, -10), Vector2(37, -10), Vector2(42, 10), Vector2(9, 10)]), Color(YELLOW if is_lit else YELLOW_DARK, 0.96 if is_lit else 0.62))
		ink.draw_colored_polygon(PackedVector2Array([Vector2(14, -7), Vector2(23, -7), Vector2(33, 0), Vector2(26, 7), Vector2(17, 7), Vector2(24, 0)]), Color(InkArt.INK if is_lit else YELLOW, 0.95 if is_lit else 0.7))
	if progress > 0.85 and fmod(clock, 0.12) < 0.06 and not calm:
		ink.draw_set_transform_matrix(place)
		ink.draw_rect(Rect2(0, -19, length, 4), PAPER)
		ink.draw_rect(Rect2(0, 15, length, 4), PAPER)


## Round his feet, for a blow that goes all round.
static func _paint_ring(ink: InkBatch, foot: Vector2, progress: float, is_red: bool, clock: float) -> void:
	var color: Color = RED if is_red else YELLOW
	for i: int in 3:
		var share: float = fmod(clock * 0.9 + i / 3.0, 1.0)
		ink.draw_set_transform_matrix(Transform2D(0.0, Vector2(1.0, 0.3) * lerpf(0.5, 2.3, share), 0.0, foot))
		ink.draw_arc(Vector2.ZERO, 64.0, 0.0, TAU, 30, Color(InkArt.INK, 0.7 * (1.0 - share)), 15.0)
		ink.draw_arc(Vector2.ZERO, 64.0, 0.0, TAU, 30, Color(color, (0.5 + 0.5 * progress) * (1.0 - share)), 8.0)


## The place where something comes down or goes off: a ragged crater of red paper as wide as the blast, that fills up.
static func paint_blast(ink: InkBatch, foot: Vector2, radius: float, progress: float, clock: float) -> void:
	if _crater.is_empty():
		for i: int in 44:
			var far: float = 1.0 if i % 2 == 0 else 0.86 + 0.05 * sin(i * 2.9)
			_crater.append(Vector2.from_angle(TAU * i / 44.0) * far * 100.0)
	var beat: float = 0.0 if SettingsManager.get_value(&"reduced_effects") else 0.03 * sin(clock * lerpf(10.0, 32.0, progress))
	var large: float = radius / 100.0
	for layer: Array in [[1.0 + beat, InkArt.INK, 0.85], [0.95 + beat, RED_DARK, 0.6], [0.95 * maxf(progress, 0.08), RED, 0.85]]:
		ink.draw_set_transform_matrix(Transform2D(0.0, Vector2(1.0, 0.17) * large * layer[0], 0.0, foot))
		ink.draw_colored_polygon(_crater, Color(layer[1], layer[2]))
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


## Over his head. `at` is the middle. An arrow on its edge points the way, or both ways, or up when it can be jumped.
static func paint_sign(ink: InkBatch, at: Vector2, facing: int, is_red: bool, is_round: bool, is_jumpable: bool, progress: float, clock: float, has_arrow: bool = true) -> void:
	var calm: bool = SettingsManager.get_value(&"reduced_effects")
	# It is slammed onto the page, and beats faster toward the end.
	var stamp: float = 1.0 + 0.9 * maxf(1.0 - progress * 9.0, 0.0)
	var beat: float = 0.0 if calm else 0.07 * sin(clock * lerpf(9.0, 30.0, progress))
	var size: float = stamp * (1.0 + beat)
	var ways: Array = [Vector2(facing, 0)]
	if is_round:
		ways.append(Vector2(-facing, 0))
	for way: Vector2 in ways if has_arrow else []:
		_arrow(ink, at, way.angle(), size, is_red)
	if is_jumpable:
		_arrow(ink, at, -PI * 0.5, size, is_red)
	if is_red:
		_paint_star(ink, at, size, clock, calm)
	else:
		_paint_shield(ink, at, size, progress)


static func _arrow(ink: InkBatch, at: Vector2, turn: float, size: float, is_red: bool) -> void:
	ink.draw_set_transform_matrix(Transform2D(turn, Vector2.ONE * size, 0.0, at))
	if is_red:
		ink.draw_colored_polygon(PackedVector2Array([Vector2(24, -21), Vector2(66, 0), Vector2(24, 21)]), InkArt.INK)
		ink.draw_colored_polygon(PackedVector2Array([Vector2(26, -13), Vector2(55, 0), Vector2(26, 13)]), RED)
	else:
		ink.draw_colored_polygon(PackedVector2Array([Vector2(24, -8), Vector2(36, -8), Vector2(36, -19), Vector2(58, 0), Vector2(36, 19), Vector2(36, 8), Vector2(24, 8)]), InkArt.INK)
		ink.draw_colored_polygon(PackedVector2Array([Vector2(26, -4), Vector2(40, -4), Vector2(40, -10), Vector2(51, 0), Vector2(40, 10), Vector2(40, 4), Vector2(26, 4)]), YELLOW)


static func _paint_star(ink: InkBatch, at: Vector2, size: float, clock: float, calm: bool) -> void:
	if _star.is_empty():
		for i: int in STAR_POINTS * 2:
			var far: float = (39.0 + 7.0 * sin(i * 5.1)) if i % 2 == 0 else 23.0
			_star.append(Vector2.from_angle(TAU * i / (STAR_POINTS * 2.0) - PI * 0.5) * Vector2(far * 1.08, far))
	var turn: float = 0.0 if calm else floorf(clock * 9.0) * 0.35
	for layer: Array in [[1.2, InkArt.INK], [1.0, RED], [0.62, RED_DARK]]:
		ink.draw_set_transform_matrix(Transform2D(turn, Vector2.ONE * size * layer[0], 0.0, at))
		ink.draw_colored_polygon(_star, layer[1])
	# Two marks, cut with a knife rather than written.
	for side: float in [-1.0, 1.0]:
		ink.draw_set_transform_matrix(Transform2D(side * 0.13, Vector2.ONE * size, 0.0, at + Vector2(side * 8.0, 0) * size))
		ink.draw_colored_polygon(PackedVector2Array([Vector2(-5.5, -21), Vector2(5.5, -21), Vector2(2.6, 6), Vector2(-2.6, 6)]), PAPER)
		ink.draw_colored_polygon(PackedVector2Array([Vector2(-3.6, 10), Vector2(3.6, 10), Vector2(3.0, 17), Vector2(-3.0, 17)]), PAPER)


static func _paint_shield(ink: InkBatch, at: Vector2, size: float, progress: float) -> void:
	var outline: PackedVector2Array = [Vector2(-25, -25), Vector2(0, -31), Vector2(25, -25), Vector2(23, 6), Vector2(0, 31), Vector2(-23, 6)]
	for layer: Array in [[1.2, InkArt.INK], [1.0, YELLOW]]:
		ink.draw_set_transform_matrix(Transform2D(-0.06, Vector2.ONE * size * layer[0], 0.0, at))
		ink.draw_colored_polygon(outline, layer[1])
	# Half of it is shaded, and the lower part drains away with the time that is left.
	ink.draw_colored_polygon(PackedVector2Array([Vector2(0, -31), Vector2(25, -25), Vector2(23, 6), Vector2(0, 31)]), Color(YELLOW_DARK, 0.35))
	ink.draw_colored_polygon(PackedVector2Array([Vector2(-5, -20), Vector2(5, -20), Vector2(3, 5), Vector2(-3, 5)]), InkArt.INK)
	ink.draw_circle(Vector2(0, 13), 4.6, InkArt.INK)
	if progress > 0.0:
		ink.draw_arc(Vector2.ZERO, 41.0, -PI * 0.5, -PI * 0.5 + TAU * snappedf(1.0 - progress, 0.05) + 0.01, 24, InkArt.INK, 9.0)
		ink.draw_arc(Vector2.ZERO, 41.0, -PI * 0.5, -PI * 0.5 + TAU * snappedf(1.0 - progress, 0.05) + 0.01, 24, YELLOW, 4.5)


## The sweep of the blow itself, in the frames in which it hits. It covers the same ground as the warning.
static func paint_sweep(ink: InkBatch, base: Transform2D, reach: float, high: float, share: float, is_red: bool, is_round: bool) -> void:
	var fade: float = 1.0 - share
	var color: Color = Color(1.0, 0.62, 0.5) if is_red else Color(1.0, 0.95, 0.7)
	for side: float in [1.0, -1.0] if is_round else [1.0]:
		# A crescent, written once and stretched to the reach of this blow.
		ink.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(side * reach / 100.0, high / 100.0), 0.0, Vector2.ZERO))
		ink.draw_colored_polygon(PackedVector2Array([Vector2(12, -96), Vector2(62, -90), Vector2(92, -66), Vector2(100, -36), Vector2(88, -10), Vector2(62, 0), Vector2(78, -26), Vector2(78, -52), Vector2(56, -78)]), Color(color, 0.62 * fade))
		ink.draw_colored_polygon(PackedVector2Array([Vector2(30, -92), Vector2(70, -82), Vector2(94, -56), Vector2(97, -32), Vector2(86, -58), Vector2(62, -80)]), Color(1, 1, 1, 0.75 * fade))

class_name InkLetters
extends RefCounted
## The lettering of the menus: heavy capitals cut from straight strokes, as on the cover of an action comic.
## Original shapes, drawn as one mesh with everything else. `size` is the height of a capital.

const WEIGHT: float = 0.215
const GAP: float = 0.085
const SPACE: float = 0.3
## Letters lean to the right.
const LEAN: float = 0.14
## Letter -> width, then its strokes. The corner (0, 0) is the top left, 1 is the base line.
const SHAPES: Dictionary = {
	"A": [0.5, [[0, 1], [0.15, 0], [0.35, 0], [0.5, 1]], [[0.1, 0.68], [0.4, 0.68]]],
	"B": [0.46, [[0.3, 0.48], [0.43, 0.36], [0.43, 0.13], [0.3, 0], [0, 0], [0, 1], [0.32, 1], [0.46, 0.87], [0.46, 0.61], [0.32, 0.48], [0.06, 0.48]]],
	"C": [0.45, [[0.45, 0.26], [0.45, 0.14], [0.31, 0], [0.14, 0], [0, 0.14], [0, 0.86], [0.14, 1], [0.31, 1], [0.45, 0.86], [0.45, 0.74]]],
	"D": [0.46, [[0, 0], [0.3, 0], [0.46, 0.16], [0.46, 0.84], [0.3, 1], [0, 1], [0, 0]]],
	"E": [0.38, [[0.38, 0], [0, 0], [0, 1], [0.38, 1]], [[0, 0.49], [0.29, 0.49]]],
	"F": [0.38, [[0.38, 0], [0, 0], [0, 1]], [[0, 0.5], [0.29, 0.5]]],
	"G": [0.46, [[0.45, 0.24], [0.45, 0.14], [0.31, 0], [0.14, 0], [0, 0.14], [0, 0.86], [0.14, 1], [0.46, 1], [0.46, 0.55], [0.29, 0.55]]],
	"H": [0.46, [[0, 0], [0, 1]], [[0.46, 0], [0.46, 1]], [[0, 0.5], [0.46, 0.5]]],
	"I": [0.0, [[0, 0], [0, 1]]],
	"J": [0.36, [[0.36, 0], [0.36, 0.86], [0.23, 1], [0.12, 1], [0, 0.88], [0, 0.76]]],
	"K": [0.46, [[0, 0], [0, 1]], [[0.45, 0], [0.09, 0.5], [0.46, 1]]],
	"L": [0.37, [[0, 0], [0, 1], [0.37, 1]]],
	"M": [0.64, [[0, 1], [0, 0], [0.08, 0], [0.29, 0.56], [0.35, 0.56], [0.56, 0], [0.64, 0], [0.64, 1]]],
	"N": [0.5, [[0, 1], [0, 0], [0.09, 0], [0.41, 1], [0.5, 1], [0.5, 0]]],
	"O": [0.46, [[0.14, 0], [0.32, 0], [0.46, 0.14], [0.46, 0.86], [0.32, 1], [0.14, 1], [0, 0.86], [0, 0.14], [0.14, 0]]],
	"P": [0.45, [[0, 1], [0, 0], [0.31, 0], [0.45, 0.14], [0.45, 0.43], [0.31, 0.57], [0, 0.57]]],
	"Q": [0.46, [[0.14, 0], [0.32, 0], [0.46, 0.14], [0.46, 0.86], [0.32, 1], [0.14, 1], [0, 0.86], [0, 0.14], [0.14, 0]], [[0.3, 0.76], [0.52, 1.08]]],
	"R": [0.46, [[0, 1], [0, 0], [0.31, 0], [0.45, 0.14], [0.45, 0.4], [0.31, 0.54], [0, 0.54]], [[0.24, 0.56], [0.46, 1]]],
	"S": [0.45, [[0.44, 0.22], [0.44, 0.13], [0.31, 0], [0.13, 0], [0, 0.13], [0, 0.34], [0.13, 0.46], [0.32, 0.53], [0.45, 0.65], [0.45, 0.87], [0.32, 1], [0.13, 1], [0, 0.87], [0, 0.78]]],
	"T": [0.48, [[0, 0], [0.48, 0]], [[0.24, 0], [0.24, 1]]],
	"U": [0.46, [[0, 0], [0, 0.86], [0.14, 1], [0.32, 1], [0.46, 0.86], [0.46, 0]]],
	"V": [0.5, [[0, 0], [0.18, 1], [0.32, 1], [0.5, 0]]],
	"W": [0.72, [[0, 0], [0.11, 1], [0.2, 1], [0.32, 0.42], [0.4, 0.42], [0.52, 1], [0.61, 1], [0.72, 0]]],
	"X": [0.48, [[0, 0], [0.48, 1]], [[0.48, 0], [0, 1]]],
	"Y": [0.5, [[0, 0], [0.25, 0.5], [0.5, 0]], [[0.25, 0.46], [0.25, 1]]],
	"Z": [0.45, [[0, 0], [0.45, 0], [0.45, 0.08], [0, 0.92], [0, 1], [0.45, 1]]],
	"0": [0.44, [[0.14, 0], [0.3, 0], [0.44, 0.14], [0.44, 0.86], [0.3, 1], [0.14, 1], [0, 0.86], [0, 0.14], [0.14, 0]]],
	"1": [0.17, [[0, 0.2], [0.17, 0], [0.17, 1]]],
	"2": [0.44, [[0, 0.2], [0, 0.13], [0.13, 0], [0.31, 0], [0.44, 0.13], [0.44, 0.36], [0, 0.92], [0, 1], [0.44, 1]]],
	"3": [0.44, [[0, 0], [0.44, 0], [0.44, 0.07], [0.2, 0.4], [0.2, 0.43], [0.31, 0.43], [0.44, 0.56], [0.44, 0.87], [0.31, 1], [0.12, 1], [0, 0.88]]],
	"4": [0.46, [[0.36, 1], [0.3, 0], [0, 0.6], [0, 0.68], [0.46, 0.68]]],
	"5": [0.44, [[0.42, 0], [0.03, 0], [0.01, 0.44], [0.31, 0.42], [0.44, 0.55], [0.44, 0.87], [0.31, 1], [0.12, 1], [0, 0.89]]],
	"6": [0.44, [[0.42, 0.13], [0.3, 0], [0.14, 0], [0, 0.14], [0, 0.86], [0.14, 1], [0.3, 1], [0.44, 0.86], [0.44, 0.6], [0.3, 0.46], [0.02, 0.46]]],
	"7": [0.44, [[0, 0], [0.44, 0], [0.44, 0.08], [0.14, 1]]],
	"8": [0.44, [[0.12, 0.48], [0.02, 0.38], [0.02, 0.12], [0.14, 0], [0.3, 0], [0.42, 0.12], [0.42, 0.38], [0.32, 0.48], [0.12, 0.48], [0, 0.6], [0, 0.87], [0.13, 1], [0.31, 1], [0.44, 0.87], [0.44, 0.6], [0.32, 0.48]]],
	"9": [0.44, [[0.02, 0.87], [0.14, 1], [0.3, 1], [0.44, 0.86], [0.44, 0.14], [0.3, 0], [0.14, 0], [0, 0.14], [0, 0.4], [0.14, 0.54], [0.42, 0.54]]],
	".": [0.0, [[0, 0.99], [0, 1.01]]],
	",": [0.02, [[0.02, 0.98], [-0.03, 1.12]]],
	":": [0.0, [[0, 0.32], [0, 0.34]], [[0, 0.88], [0, 0.9]]],
	"!": [0.0, [[0, 0], [0, 0.58]], [[0, 0.99], [0, 1.01]]],
	"?": [0.42, [[0, 0.2], [0, 0.13], [0.13, 0], [0.29, 0], [0.42, 0.13], [0.42, 0.34], [0.21, 0.5], [0.21, 0.6]], [[0.21, 0.99], [0.21, 1.01]]],
	"'": [0.0, [[0, 0], [0, 0.16]]],
	"-": [0.24, [[0.04, 0.52], [0.2, 0.52]]],
	"+": [0.44, [[0.04, 0.52], [0.4, 0.52]], [[0.22, 0.32], [0.22, 0.72]]],
	"/": [0.34, [[0.34, 0], [0, 1]]],
	"%": [0.5, [[0.44, 0], [0.06, 1]], [[0.02, 0.1], [0.02, 0.14]], [[0.48, 0.86], [0.48, 0.9]]],
	"<": [0.34, [[0.32, 0.14], [0.04, 0.5], [0.32, 0.86]]],
	">": [0.34, [[0.02, 0.14], [0.3, 0.5], [0.02, 0.86]]],
	"(": [0.16, [[0.16, -0.04], [0, 0.2], [0, 0.8], [0.16, 1.04]]],
	")": [0.16, [[0, -0.04], [0.16, 0.2], [0.16, 0.8], [0, 1.04]]],
}

## Letter -> strokes with square ends, ready to draw.
static var _strokes: Dictionary = {}


static func has_letter(letter: String) -> bool:
	return letter == " " or SHAPES.has(letter)


static func get_width(text: String, size: float) -> float:
	var width: float = 0.0
	for letter: String in text.to_upper():
		width += _get_advance(letter)
	return maxf(width - GAP, 0.0) * size


## The size at which the text fits, but never more than `size`.
static func fit(text: String, size: float, room: float) -> float:
	return minf(size, size * room / maxf(get_width(text, size), 1.0))


## `at` is the top left corner. `outline` is the width of the ink around each letter, `drop` how far the hard shadow falls.
static func draw(
	ink: InkBatch, text: String, at: Vector2, size: float, color: Color, outline: float = 0.0, drop: Vector2 = Vector2.ZERO, drop_color: Color = InkArt.INK,
	base: Transform2D = Transform2D.IDENTITY
) -> void:
	text = text.to_upper()
	for layer: int in 3:
		if (layer == 0 and drop == Vector2.ZERO) or (layer == 1 and outline <= 0.0):
			continue
		var x: float = 0.0
		for letter: String in text:
			if letter != " ":
				var place: Transform2D = base * _place(at + Vector2(x, 0) + (drop if layer == 0 else Vector2.ZERO), size)
				draw_letter(ink, letter, place, [drop_color, Color(InkArt.INK, color.a), color][layer], outline / size if layer < 2 else 0.0)
			x += _get_advance(letter) * size
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


static func draw_centred(
	ink: InkBatch, text: String, centre: Vector2, size: float, color: Color, outline: float = 0.0, drop: Vector2 = Vector2.ZERO, drop_color: Color = InkArt.INK,
	base: Transform2D = Transform2D.IDENTITY
) -> void:
	draw(ink, text, centre - Vector2(get_width(text, size), size) * 0.5, size, color, outline, drop, drop_color, base)


## One letter in a space of its own, one unit high. `grow` widens every stroke on both sides.
static func draw_letter(ink: InkBatch, letter: String, place: Transform2D, color: Color, grow: float = 0.0) -> void:
	ink.draw_set_transform_matrix(place)
	for stroke: PackedVector2Array in _get_strokes(letter, grow):
		ink.draw_polyline(stroke, color, WEIGHT + grow * 2.0)


static func _place(at: Vector2, size: float) -> Transform2D:
	# The strokes stand half their weight outside their line.
	var half: float = WEIGHT * 0.5
	var scale: float = size / (1.0 + WEIGHT)
	return Transform2D(Vector2(scale, 0), Vector2(-LEAN * scale, scale), at + Vector2(half + LEAN * 0.5, half) * scale)


static func _get_advance(letter: String) -> float:
	if letter == " ":
		return SPACE
	return ((SHAPES[letter][0] if SHAPES.has(letter) else 0.3) + WEIGHT + GAP) / (1.0 + WEIGHT)


static func _get_strokes(letter: String, grow: float) -> Array:
	var key: String = "%s%d" % [letter, roundi(grow * 1000.0)]
	if _strokes.has(key):
		return _strokes[key]
	var result: Array = []
	for i: int in range(1, SHAPES[letter].size() if SHAPES.has(letter) else 1):
		var points: PackedVector2Array = []
		for pair: Array in SHAPES[letter][i]:
			points.append(Vector2(pair[0], pair[1]))
		if not points[0].is_equal_approx(points[-1]):
			var reach: float = WEIGHT * 0.5 + grow
			points[0] += (points[0] - points[1]).normalized() * reach
			points[-1] += (points[-1] - points[-2]).normalized() * reach
		result.append(points)
	_strokes[key] = result
	return result

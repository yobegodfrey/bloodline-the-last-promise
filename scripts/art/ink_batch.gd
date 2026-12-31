class_name InkBatch
extends RefCounted
## Collects many shapes and hands them to the graphics card as one mesh. It offers the same calls as a
## CanvasItem. Drawing shape by shape made the game run at 7 frames per second on Android, because
## every polygon needs its own buffer each time it is redrawn.
##
## Use it as: ink.begin(self), ink.draw_...(), ink.flush().

## Shapes are kept as triangles and reused, since most look the same in every frame.
const MOST_SHAPES: int = 6000
## Longest corner of a thick line, compared with its width.
const MITER_LIMIT: float = 2.0
const MOST_STAMPS: int = 3000

static var _shapes: Dictionary = {}
static var _indices: PackedInt32Array = []
static var _fills: Dictionary = {}
## Whole drawings such as a head: key -> [points, colours], in their own space.
static var _stamps: Dictionary = {}

## Set where no shape ever covers text. All shapes then go out as one mesh, with the text after them.
var keeps_text_on_top: bool = false

var _canvas: CanvasItem
var _place: Transform2D = Transform2D.IDENTITY
var _points: PackedVector2Array = []
var _colors: PackedColorArray = []
var _texts: Array[Callable] = []


func begin(canvas: CanvasItem) -> void:
	_canvas = canvas
	_place = Transform2D.IDENTITY
	_points.clear()
	_colors.clear()
	_texts.clear()


## False for things far outside the view, which need no redrawing.
static func is_near_view(node: Node2D, half_width: float = 300.0) -> bool:
	var camera: Camera2D = node.get_viewport().get_camera_2d()
	if camera == null:
		return true
	var half_view: float = node.get_viewport_rect().size.x * 0.5
	return absf(node.global_position.x - camera.global_position.x) < half_view + half_width


## Remembers how much has been collected, for clip_since().
func get_mark() -> int:
	return _points.size()


## Makes everything collected after `mark` more transparent.
func fade_since(mark: int, alpha: float) -> void:
	for i: int in range(mark, _colors.size()):
		_colors[i].a *= alpha


## Pulls everything collected after `mark` toward one colour, and makes it transparent. For ghosts and echoes.
func tint_since(mark: int, color: Color, share: float, alpha: float) -> void:
	for i: int in range(mark, _colors.size()):
		var tinted: Color = _colors[i].lerp(color, share)
		tinted.a = _colors[i].a * alpha
		_colors[i] = tinted


## Cuts everything collected after `mark` to a box in the space of `place`. Only for pictures inside a frame.
func clip_since(mark: int, place: Transform2D, box: Rect2) -> void:
	var back: Transform2D = place.affine_inverse()
	var points: PackedVector2Array = _points.slice(0, mark)
	var colors: PackedColorArray = _colors.slice(0, mark)
	for i: int in range(mark, _points.size(), 3):
		var corners: PackedVector2Array = [back * _points[i], back * _points[i + 1], back * _points[i + 2]]
		var color: Color = _colors[i]
		if not (box.has_point(corners[0]) and box.has_point(corners[1]) and box.has_point(corners[2])):
			corners = _cut(corners, box)
		for k: int in range(2, corners.size()):
			for corner: Vector2 in [corners[0], corners[k - 1], corners[k]]:
				points.append(place * corner)
				colors.append(color)
	_points = points
	_colors = colors


static func _cut(shape: PackedVector2Array, box: Rect2) -> PackedVector2Array:
	for side: int in 4:
		var result: PackedVector2Array = []
		for i: int in shape.size():
			var from: Vector2 = shape[i]
			var to: Vector2 = shape[(i + 1) % shape.size()]
			var a: float = _get_inside(from, box, side)
			var b: float = _get_inside(to, box, side)
			if a >= 0.0:
				result.append(from)
			if a * b < 0.0:
				result.append(from.lerp(to, a / (a - b)))
		shape = result
		if shape.size() < 3:
			return PackedVector2Array()
	return shape


## Distance from one side of the box, positive inside.
static func _get_inside(point: Vector2, box: Rect2, side: int) -> float:
	match side:
		0:
			return point.x - box.position.x
		1:
			return box.end.x - point.x
		2:
			return point.y - box.position.y
	return box.end.y - point.y


## The box around everything drawn since begin().
func get_bounds() -> Rect2:
	if _points.is_empty():
		return Rect2()
	var box: Rect2 = Rect2(_points[0], Vector2.ZERO)
	for point: Vector2 in _points:
		box = box.expand(point)
	return box


## Sends everything collected so far. Text needs this too, so that it lands on top of earlier shapes.
func flush() -> void:
	_send_shapes()
	for text: Callable in _texts:
		text.call()
	if not _texts.is_empty():
		_texts.clear()
		_canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


func _send_shapes() -> void:
	if _points.is_empty():
		return
	while _indices.size() < _points.size():
		_grow_indices()
	RenderingServer.canvas_item_add_triangle_array(
		_canvas.get_canvas_item(), _indices.slice(0, _points.size()), _points, _colors
	)
	# The mesh is already in place, so its own transform must not apply again.
	_points = PackedVector2Array()
	_colors = PackedColorArray()


## Draws something that looks the same every time by moving a stored copy into place. `painter` draws it
## around the origin the first time. The key must name everything the look depends on. Text cannot be stored.
func stamp(key: int, place: Transform2D, painter: Callable) -> void:
	if not _stamps.has(key):
		var points: PackedVector2Array = _points
		var colors: PackedColorArray = _colors
		var before: Transform2D = _place
		_points = PackedVector2Array()
		_colors = PackedColorArray()
		_place = Transform2D.IDENTITY
		painter.call()
		if _stamps.size() > MOST_STAMPS:
			_stamps.clear()
		_stamps[key] = [_points, _colors]
		_points = points
		_colors = colors
		_place = before
	reuse(key, place)


## Places a stored drawing. Returns false if there is none yet. Asking first saves creating a painter every frame.
func reuse(key: int, place: Transform2D) -> bool:
	var stored: Array = _stamps.get(key, [])
	if stored.is_empty():
		return false
	_points.append_array(place * (stored[0] as PackedVector2Array))
	_colors.append_array(stored[1])
	return true


func draw_set_transform_matrix(place: Transform2D) -> void:
	_place = place


func draw_set_transform(at: Vector2, rotation: float = 0.0, scale: Vector2 = Vector2.ONE) -> void:
	_place = Transform2D(rotation, scale, 0.0, at)


func draw_colored_polygon(points: PackedVector2Array, color: Color) -> void:
	var key: int = hash(points)
	if not _shapes.has(key):
		_remember(key, _triangulate(points))
	_add(_shapes[key], _place, color)


## Only for four corners with a colour each, as in skies.
func draw_polygon(points: PackedVector2Array, colors: PackedColorArray) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		_points.append(_place * points[i])
		_colors.append(colors[i])


func draw_circle(at: Vector2, radius: float, color: Color) -> void:
	var sides: int = 12 if radius < 9.0 else (24 if radius < 60.0 else 48)
	# Heads are drawn in units of their own radius and enlarged afterwards.
	if radius < 1.0:
		sides = 24
	var key: int = -sides
	if not _shapes.has(key):
		var points: PackedVector2Array = []
		for i: int in sides:
			points.append(Vector2.from_angle(TAU * i / sides))
		_remember(key, _triangulate(points))
	_add(_shapes[key], _place * Transform2D(0.0, Vector2(radius, radius), 0.0, at), color)


func draw_rect(rect: Rect2, color: Color, filled: bool = true, width: float = 1.0) -> void:
	rect = rect.abs()
	if filled:
		_add_box(rect.position, rect.end, color)
		return
	var half: float = width * 0.5
	var from: Vector2 = rect.position
	var to: Vector2 = rect.end
	_add_box(from - Vector2(half, half), Vector2(to.x + half, from.y + half), color)
	_add_box(Vector2(from.x - half, to.y - half), to + Vector2(half, half), color)
	_add_box(Vector2(from.x - half, from.y + half), Vector2(from.x + half, to.y - half), color)
	_add_box(Vector2(to.x - half, from.y + half), Vector2(to.x + half, to.y - half), color)


func draw_line(from: Vector2, to: Vector2, color: Color, width: float = 1.0, _antialiased: bool = false) -> void:
	var side: Vector2 = (to - from).orthogonal().normalized() * width * 0.5
	_add(PackedVector2Array([from + side, to + side, to - side, from + side, to - side, from - side]), _place, color)


func draw_polyline(points: PackedVector2Array, color: Color, width: float = 1.0, _antialiased: bool = false) -> void:
	var key: int = hash([points, width])
	if not _shapes.has(key):
		_remember(key, _stroke(points, width))
	_add(_shapes[key], _place, color)


func draw_arc(
	at: Vector2, radius: float, from: float, to: float, count: int, color: Color, width: float = 1.0, _antialiased: bool = false
) -> void:
	var key: int = hash([radius, from, to, count, width])
	if not _shapes.has(key):
		var points: PackedVector2Array = []
		for i: int in count:
			points.append(Vector2.from_angle(lerpf(from, to, i / float(count - 1))) * radius)
		_remember(key, _stroke(points, width))
	_add(_shapes[key], _place * Transform2D(0.0, at), color)


func draw_string(
	font: Font, at: Vector2, text: String, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0,
	size: int = 16, color: Color = Color.WHITE
) -> void:
	var place: Transform2D = _get_text_place(at, width)
	_write(func() -> void:
		_canvas.draw_set_transform_matrix(place)
		_canvas.draw_string(font, at, text, alignment, width, size, color))


func draw_string_outline(
	font: Font, at: Vector2, text: String, alignment: HorizontalAlignment, width: float, size: int, outline: int, color: Color
) -> void:
	var place: Transform2D = _get_text_place(at, width)
	_write(func() -> void:
		_canvas.draw_set_transform_matrix(place)
		_canvas.draw_string_outline(font, at, text, alignment, width, size, outline, color))


## Things may be turned round, but writing on them must still be readable.
func _get_text_place(at: Vector2, width: float) -> Transform2D:
	if _place.determinant() >= 0.0 or width <= 0.0:
		return _place
	return _place * Transform2D(0.0, Vector2(-1, 1), 0.0, Vector2(at.x * 2.0 + width, 0.0))


func _write(text: Callable) -> void:
	if keeps_text_on_top:
		_texts.append(text)
		return
	_send_shapes()
	text.call()
	_canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


func _add_box(from: Vector2, to: Vector2, color: Color) -> void:
	_add(PackedVector2Array([from, Vector2(to.x, from.y), to, from, to, Vector2(from.x, to.y)]), _place, color)


func _add(triangles: PackedVector2Array, place: Transform2D, color: Color) -> void:
	_points.append_array(place * triangles)
	var count: int = triangles.size()
	var fill: PackedColorArray = _fills.get(count, PackedColorArray())
	if fill.is_empty():
		fill.resize(count)
		_fills[count] = fill
	fill.fill(color)
	_colors.append_array(fill)


static func _remember(key: int, triangles: PackedVector2Array) -> void:
	# Flames change shape all the time; the limit keeps the store small.
	if _shapes.size() > MOST_SHAPES:
		_shapes.clear()
	_shapes[key] = triangles


static func _triangulate(points: PackedVector2Array) -> PackedVector2Array:
	var result: PackedVector2Array = []
	for index: int in Geometry2D.triangulate_polygon(points):
		result.append(points[index])
	return result


## A thick line with pointed corners. A line that ends where it starts is closed without a gap.
static func _stroke(points: PackedVector2Array, width: float) -> PackedVector2Array:
	var line: PackedVector2Array = []
	for point: Vector2 in points:
		if line.is_empty() or not line[-1].is_equal_approx(point):
			line.append(point)
	var count: int = line.size()
	var result: PackedVector2Array = []
	if count < 2:
		return result
	var closed: bool = count > 2 and line[0].is_equal_approx(line[-1])
	var sides: PackedVector2Array = []
	for i: int in count:
		var before: Vector2 = line[i - 1] if i > 0 else (line[count - 2] if closed else line[0])
		var after: Vector2 = line[i + 1] if i < count - 1 else (line[1] if closed else line[i])
		var into: Vector2 = (line[i] - before).normalized()
		var out: Vector2 = (after - line[i]).normalized()
		if into.is_zero_approx():
			into = out
		elif out.is_zero_approx():
			out = into
		var normal: Vector2 = (into + out).orthogonal().normalized()
		if normal.is_zero_approx():
			normal = into.orthogonal()
		var stretch: float = minf(1.0 / maxf(absf(normal.dot(into.orthogonal())), 0.01), MITER_LIMIT)
		sides.append(normal * stretch * width * 0.5)
	for i: int in count - 1:
		var a: Vector2 = line[i] + sides[i]
		var b: Vector2 = line[i + 1] + sides[i + 1]
		var c: Vector2 = line[i + 1] - sides[i + 1]
		var d: Vector2 = line[i] - sides[i]
		result.append_array([a, b, c, a, c, d])
	return result


static func _grow_indices() -> void:
	var from: int = _indices.size()
	_indices.resize(from + 6000)
	for i: int in range(from, from + 6000):
		_indices[i] = i

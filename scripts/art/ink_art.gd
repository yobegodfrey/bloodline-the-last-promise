class_name InkArt
extends RefCounted
## Drawing helpers for the comic look: ink outlines, flat colour and one hard shadow.

const INK: Color = Color(0.05, 0.04, 0.075)
const OUTLINE: float = 3.5

## Limb shapes are reused, because building them every frame would be slow on phones.
static var _capsules: Dictionary = {}
static var _title_font: FontVariation


## A tapered limb from `a` to `b` with an outline and a shaded back edge. `base` maps it to the canvas.
static func limb(
	canvas: InkBatch, base: Transform2D, a: Vector2, b: Vector2, from_radius: float, to_radius: float, color: Color
) -> void:
	var length: float = roundf(a.distance_to(b))
	var back: float = 0.42 if b.y >= a.y else -0.42
	var key: int = hash([length, from_radius, to_radius, color, back])
	var place: Transform2D = base * Transform2D((b - a).angle(), a)
	if canvas.reuse(key, place):
		return
	canvas.stamp(key, place, func() -> void:
		canvas.draw_colored_polygon(_capsule(length, from_radius + OUTLINE, to_radius + OUTLINE), Color(INK, color.a))
		canvas.draw_colored_polygon(_capsule(length, from_radius, to_radius), color)
		canvas.draw_set_transform_matrix(Transform2D(0.0, Vector2(0.0, back * from_radius)))
		canvas.draw_colored_polygon(_capsule(length, from_radius * 0.52, to_radius * 0.5), shade(color)))


static func shade(color: Color) -> Color:
	return Color(color.r * 0.62, color.g * 0.58, color.b * 0.72, color.a)


## A filled shape with an ink line around it, in the current transform.
static func shape(canvas: InkBatch, points: PackedVector2Array, color: Color, width: float = OUTLINE) -> void:
	canvas.draw_colored_polygon(points, color)
	if width > 0.0:
		var closed: PackedVector2Array = points.duplicate()
		closed.append(points[0])
		canvas.draw_polyline(closed, Color(INK, color.a), width, true)


static func box(canvas: InkBatch, rect: Rect2, color: Color, width: float = OUTLINE) -> void:
	canvas.draw_rect(rect, color)
	if width > 0.0:
		canvas.draw_rect(rect, INK, false, width)


## Rounds a coarse outline into a smooth one.
static func smooth(points: PackedVector2Array) -> PackedVector2Array:
	var result: PackedVector2Array = []
	var count: int = points.size()
	for i: int in count:
		for step: int in 4:
			result.append(points[i].cubic_interpolate(
				points[(i + 1) % count], points[(i - 1 + count) % count], points[(i + 2) % count], step / 4.0
			))
	return result


## Soft light made of a few see-through rings.
static func glow(canvas: InkBatch, at: Vector2, radius: float, color: Color) -> void:
	if SettingsManager.get_value(&"performance_mode"):
		canvas.draw_circle(at, radius * 0.6, Color(color, color.a * 0.3))
		return
	for i: int in 5:
		canvas.draw_circle(at, radius * (1.0 - i * 0.18), Color(color, color.a * 0.22))


## The lettering of titles and comic words: heavy and slanted.
static func get_title_font() -> Font:
	if _title_font == null:
		_title_font = FontVariation.new()
		_title_font.base_font = ThemeDB.fallback_font
		_title_font.variation_embolden = 1.1
		_title_font.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(0.2, 1.0), Vector2.ZERO)
	return _title_font


## A slanted panel with an ink edge and a hard shadow.
static func panel(canvas: InkBatch, rect: Rect2, color: Color, slant: float = 14.0, line: float = 5.0) -> void:
	var points: PackedVector2Array = [
		rect.position + Vector2(slant, 0), Vector2(rect.end.x + slant, rect.position.y), rect.end - Vector2(slant, 0), Vector2(rect.position.x - slant, rect.end.y),
	]
	canvas.draw_colored_polygon(Transform2D(0.0, Vector2(7, 8)) * points, Color(INK, color.a * 0.8))
	shape(canvas, points, color, line)


static func text(canvas: InkBatch, at: Vector2, words: String, size: int, color: Color, outline: int = 8, width: float = 1200.0) -> void:
	var from: Vector2 = at - Vector2(width * 0.5, 0.0)
	var font: Font = get_title_font() if size >= 40 else ThemeDB.fallback_font
	if outline > 0:
		canvas.draw_string_outline(font, from, words, HORIZONTAL_ALIGNMENT_CENTER, width, size, outline, Color(INK, color.a))
	canvas.draw_string(font, from, words, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)


static func _capsule(length: float, from_radius: float, to_radius: float) -> PackedVector2Array:
	var key: Vector3i = Vector3i(roundi(length), roundi(from_radius * 4.0), roundi(to_radius * 4.0))
	if not _capsules.has(key):
		# Moving figures change limb lengths a little; the limit keeps the store small.
		if _capsules.size() > 2000:
			_capsules.clear()
		var points: PackedVector2Array = []
		for i: int in 7:
			points.append(Vector2.from_angle(PI * 0.5 + PI * i / 6.0) * key.y / 4.0)
		for i: int in 7:
			points.append(Vector2(maxi(key.x, 1), 0.0) + Vector2.from_angle(-PI * 0.5 + PI * i / 6.0) * key.z / 4.0)
		_capsules[key] = points
	return _capsules[key]

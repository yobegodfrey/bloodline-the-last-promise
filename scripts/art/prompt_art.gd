class_name PromptArt
extends RefCounted
## Draws a line of text in which every [Button] becomes a picture of that key or button.

const PAD_COLORS: Dictionary = {
	"A": Color(0.35, 0.75, 0.35), "B": Color(0.85, 0.3, 0.28), "X": Color(0.3, 0.5, 0.9), "Y": Color(0.92, 0.72, 0.2),
}
const GAP: float = 6.0

static var _pattern: RegEx = RegEx.create_from_string("\\[([^\\]]+)\\]|[^\\[]+")


static func get_width(text: String, size: int) -> float:
	var width: float = 0.0
	for part: RegExMatch in _pattern.search_all(text):
		width += _get_part_width(part, size)
	return width


## `at` is the left end of the baseline.
static func draw(ink: InkBatch, at: Vector2, text: String, size: int, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	for part: RegExMatch in _pattern.search_all(text):
		var width: float = _get_part_width(part, size)
		var key: String = part.get_string(1)
		if key.is_empty():
			ink.draw_string(font, at, part.get_string(), HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
		else:
			_draw_key(ink, Rect2(at.x + GAP, at.y - size * 1.02, width - GAP * 2.0, size * 1.34), key, size, color.a)
		at.x += width


static func _get_part_width(part: RegExMatch, size: int) -> float:
	var font: Font = ThemeDB.fallback_font
	var key: String = part.get_string(1)
	if key.is_empty():
		return font.get_string_size(part.get_string(), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return maxf(font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * 0.8)).x + size * 0.7, size * 1.34) + GAP * 2.0


static func _draw_key(ink: InkBatch, box: Rect2, key: String, size: int, alpha: float) -> void:
	var is_pad: bool = InputManager.device_kind == InputManager.DeviceKind.GAMEPAD
	var fill: Color = Color(0.2, 0.2, 0.27, alpha)
	if is_pad and InputManager.pad_family == InputManager.PadFamily.XBOX:
		fill = Color(PAD_COLORS.get(key, fill), alpha)
	if InputManager.device_kind == InputManager.DeviceKind.KEYBOARD:
		ink.draw_rect(Rect2(box.position + Vector2(0, 4), box.size), Color(InkArt.INK, alpha))
		ink.draw_rect(box, Color(fill, alpha))
		ink.draw_rect(box, Color(InkArt.INK, alpha), false, 3.0)
	else:
		var radius: float = box.size.y * 0.5
		var left: Vector2 = Vector2(box.position.x + radius, box.get_center().y)
		var right: Vector2 = Vector2(box.end.x - radius, left.y)
		for step: Array in [[radius, Color(InkArt.INK, alpha)], [radius - 3.0, fill]]:
			ink.draw_circle(left, step[0], step[1])
			ink.draw_circle(right, step[0], step[1])
			if right.x > left.x + 1.0:
				ink.draw_rect(Rect2(left.x, left.y - step[0], right.x - left.x, step[0] * 2.0), step[1])
	ink.draw_string(ThemeDB.fallback_font, Vector2(box.position.x, box.get_center().y + size * 0.29), key, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, int(size * 0.8), Color(1, 1, 1, alpha))

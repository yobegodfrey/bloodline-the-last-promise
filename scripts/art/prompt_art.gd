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
	if key in InputPrompts.MOUSE.values():
		return size * 1.3 + GAP * 2.0
	return maxf(font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * 0.8)).x + size * 0.7, size * 1.34) + GAP * 2.0


static func _draw_key(ink: InkBatch, box: Rect2, key: String, size: int, alpha: float) -> void:
	if key in InputPrompts.MOUSE.values():
		_draw_mouse(ink, box, InputPrompts.MOUSE.find_key(key), alpha)
		return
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


## A small mouse with the button in red. Buttons at the side carry their number.
static func _draw_mouse(ink: InkBatch, box: Rect2, button: MouseButton, alpha: float) -> void:
	var line: Color = Color(InkArt.INK, alpha)
	var paper: Color = Color(0.96, 0.94, 0.88, alpha)
	var red: Color = Color(0.88, 0.2, 0.18, alpha)
	var half: Vector2 = Vector2(box.size.y * 0.36, box.size.y * 0.52)
	var at: Vector2 = box.get_center()
	var is_side: bool = button in [MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]
	var shell: PackedVector2Array = []
	for i: int in 16:
		var way: Vector2 = Vector2.from_angle(TAU * i / 16.0)
		shell.append(at + Vector2(signf(way.x) * pow(absf(way.x), 0.7) * half.x, signf(way.y) * pow(absf(way.y), 0.7) * half.y))
	if is_side:
		ink.draw_rect(Rect2(at.x - half.x - 7.0, at.y - half.y * 0.35, 12.0, half.y * 0.8), line)
		ink.draw_rect(Rect2(at.x - half.x - 4.0, at.y - half.y * 0.25, 8.0, half.y * 0.6), red)
	ink.draw_colored_polygon(shell, paper)
	var split: float = at.y - half.y * 0.12
	if button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var side: float = -1.0 if button == MOUSE_BUTTON_LEFT else 1.0
		ink.draw_colored_polygon(PackedVector2Array([Vector2(at.x, at.y - half.y), Vector2(at.x + side * half.x * 0.66, at.y - half.y * 0.86), Vector2(at.x + side * half.x * 0.98, at.y - half.y * 0.35), Vector2(at.x + side * half.x, split), Vector2(at.x, split)]), red)
	shell.append(shell[0])
	ink.draw_polyline(shell, line, 3.5)
	ink.draw_line(Vector2(at.x - half.x, split), Vector2(at.x + half.x, split), line, 2.5)
	ink.draw_line(Vector2(at.x, at.y - half.y), Vector2(at.x, split), line, 2.5)
	if button in [MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		ink.draw_line(Vector2(at.x, at.y - half.y * 0.8), Vector2(at.x, split - half.y * 0.12), line, half.x * 0.62)
		ink.draw_line(Vector2(at.x, at.y - half.y * 0.72), Vector2(at.x, split - half.y * 0.2), red, half.x * 0.36)
	if button in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var down: float = 1.0 if button == MOUSE_BUTTON_WHEEL_DOWN else -1.0
		var tip: Vector2 = Vector2(at.x, at.y + half.y * (0.42 + 0.26 * down))
		ink.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(half.x * 0.5, -half.y * 0.4 * down), tip + Vector2(-half.x * 0.5, -half.y * 0.4 * down)]), red)
	if is_side:
		var words: String = "3" if button == MOUSE_BUTTON_XBUTTON1 else "4"
		ink.draw_string(ThemeDB.fallback_font, Vector2(at.x - half.x, at.y + half.y * 0.66), words, HORIZONTAL_ALIGNMENT_CENTER, half.x * 2.0, int(half.y * 0.9), line)

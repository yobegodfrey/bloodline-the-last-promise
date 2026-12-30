class_name ComicSlider
extends HSlider
## A slider drawn as a slanted ink bar with a star that is pulled along it.

const THICK: float = 15.0

static var _blank: ImageTexture

var ink: InkBatch = InkBatch.new()

var _time: float = 0.0


func _init() -> void:
	if _blank == null:
		# Room for a thumb, but nothing to see.
		_blank = ImageTexture.create_from_image(Image.create_empty(44, 44, false, Image.FORMAT_RGBA8))
	for part: StringName in [&"grabber", &"grabber_highlight", &"grabber_disabled"]:
		add_theme_icon_override(part, _blank)
	for part: StringName in [&"slider", &"grabber_area", &"grabber_area_highlight"]:
		add_theme_stylebox_override(part, StyleBoxEmpty.new())
	for wake: Signal in [focus_entered, focus_exited, mouse_entered, mouse_exited]:
		wake.connect(queue_redraw)


func _draw() -> void:
	ink.begin(self)
	var y: float = size.y * 0.5
	var share: float = (value - min_value) / maxf(max_value - min_value, 0.001)
	var from: float = 22.0
	var to: float = size.x - 22.0
	var x: float = lerpf(from, to, share)
	_bar(from - 8.0, to + 8.0, y, THICK + 5.0, InkArt.INK)
	_bar(from, to, y, THICK, Color(0.34, 0.32, 0.42))
	_bar(from, x, y, THICK, ComicButton.GOLD if has_focus() else ComicButton.RED)
	for i: int in range(1, 10):
		var at: float = lerpf(from, to, i / 10.0)
		ink.draw_line(Vector2(at + 5, y - THICK), Vector2(at - 5, y + THICK), Color(InkArt.INK, 0.35), 3.0)
	var large: float = 31.0 if has_focus() or is_hovered_or_held() else 26.0
	for layer: Array in [[large + 7.0, InkArt.INK], [large, ComicButton.PAPER]]:
		var points: PackedVector2Array = []
		for i: int in 16:
			points.append(Vector2(x, y) + Vector2.from_angle(TAU * i / 16.0 + 0.2) * layer[0] * (1.0 if i % 2 == 0 else 0.74))
		ink.draw_colored_polygon(points, layer[1])
	ink.draw_circle(Vector2(x, y), 8.0, ComicButton.RED)
	ink.flush()


func is_hovered_or_held() -> bool:
	return Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position()) and InputManager.device_kind != InputManager.DeviceKind.TOUCH


func _bar(from: float, to: float, y: float, thick: float, color: Color) -> void:
	if to - from < 1.0:
		return
	ink.draw_colored_polygon(PackedVector2Array([Vector2(from + 5, y - thick), Vector2(to + 5, y - thick), Vector2(to - 5, y + thick), Vector2(from - 5, y + thick)]), color)

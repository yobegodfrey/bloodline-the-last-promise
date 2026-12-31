class_name MouseArt
extends DeviceArt
## A mouse with two thumb buttons, as large as the space allows. Drawn around the origin, about 300 units wide.

const LEFT: Array = [["mouse1", Vector2(-70, -170)], ["mouse9", Vector2(-138, -52)], ["mouse8", Vector2(-146, 22)]]
const RIGHT: Array = [["mouse2", Vector2(70, -170)], ["mouse4", Vector2(6, -182)], ["mouse3", Vector2(8, -145)], ["mouse5", Vector2(6, -108)]]
const NAMES: Dictionary = {"mouse1": "Left", "mouse2": "Right", "mouse3": "Middle", "mouse4": "Wheel up", "mouse5": "Wheel down", "mouse8": "Side 3", "mouse9": "Side 4"}
const SHELL: Array[Vector2] = [
	Vector2(0, -232), Vector2(74, -222), Vector2(122, -166), Vector2(136, -60), Vector2(140, 60), Vector2(124, 168), Vector2(68, 230), Vector2(0, 244),
	Vector2(-68, 230), Vector2(-124, 168), Vector2(-140, 60), Vector2(-136, -60), Vector2(-122, -166), Vector2(-74, -222),
]
const BODY: Color = Color(0.24, 0.25, 0.32)


func _get_held() -> Array[String]:
	var held: Array[String] = []
	for button: int in [1, 2, 3, 8, 9]:
		if InputManager.device_kind == InputManager.DeviceKind.KEYBOARD and Input.is_mouse_button_pressed(button):
			held.append("mouse%d" % button)
	return held


func _paint() -> void:
	var tag: float = clampf(size.x * 0.29, 190.0, 290.0)
	var large: float = minf((size.x - tag * 2.0 - 30.0) / 300.0, size.y / 760.0)
	var middle: Vector2 = size * Vector2(0.5, 0.48)
	var place: Transform2D = Transform2D(0.0, Vector2(large, large), 0.0, middle)
	_paint_mouse(place)
	for side: int in 2:
		var column: Array = [LEFT, RIGHT][side]
		var y: float = middle.y - 250.0 * large
		for entry: Array in column:
			var words: Array[String] = _get_words(entry[0])
			var box: Rect2 = Rect2(0.0 if side == 0 else size.x - tag, y, tag, _get_tag_height(words))
			var from: Vector2 = Vector2(box.end.x if side == 0 else box.position.x, y + 26.0)
			_paint_leader(PackedVector2Array([from, Vector2(from.x + (16.0 if side == 0 else -16.0), from.y), place * (entry[1] as Vector2)]), is_lit(entry[0]))
			_paint_tag(box, NAMES[entry[0]], words, PadArt.DARK, is_lit(entry[0]))
			y += box.size.y + (56.0 if side == 0 else 34.0)
	var foot: Array[String] = ["Aims the gun", "while %s is held" % InputPrompts.for_event(_get_aim_event())]
	var wide: float = tag * 1.35
	_paint_tag(Rect2(size.x * 0.5 - wide * 0.5, minf(middle.y + 270.0 * large, size.y - 90.0), wide, _get_tag_height(foot)), "Moving", foot, PadArt.DARK, false)


## The mouse button for aiming, or else the key on the other hand's side.
func _get_aim_event() -> InputEvent:
	var buttons: Array[InputEvent] = InputRemapper.get_events(&"aim", InputRemapper.Device.MOUSE)
	if buttons.is_empty():
		buttons = InputRemapper.get_events(&"aim", InputRemapper.Device.KEYBOARD)
	return null if buttons.is_empty() else buttons[-1]


func _paint_mouse(place: Transform2D) -> void:
	var shell: PackedVector2Array = InkArt.smooth(SHELL)
	ink.draw_set_transform_matrix(place)
	# The cable.
	ink.draw_polyline(PackedVector2Array([Vector2(0, -225), Vector2(6, -270), Vector2(-14, -310), Vector2(4, -352)]), InkArt.INK, 17.0)
	ink.draw_polyline(PackedVector2Array([Vector2(0, -225), Vector2(6, -270), Vector2(-14, -310), Vector2(4, -352)]), BODY.lightened(0.25), 8.0)
	# The thumb buttons stick out on the left.
	for entry: Array in [["mouse9", -86.0], ["mouse8", -10.0]]:
		var push: float = 6.0 if entry[0] in _held else 0.0
		var button: PackedVector2Array = [Vector2(-128, entry[1]), Vector2(-158 + push, entry[1] + 6), Vector2(-162 + push, entry[1] + 58), Vector2(-128, entry[1] + 66)]
		if is_lit(entry[0]):
			ink.draw_polyline(button, GOLD, 26.0)
		InkArt.shape(ink, button, GOLD if is_lit(entry[0]) else Color(0.62, 0.64, 0.72), 8.0)
	ink.draw_set_transform_matrix(place * Transform2D(0.0, Vector2(12, 16)))
	ink.draw_colored_polygon(shell, Color(InkArt.INK, 0.55))
	ink.draw_set_transform_matrix(place)
	ink.draw_colored_polygon(shell, BODY.darkened(0.25))
	ink.draw_set_transform_matrix(place * Transform2D(0.0, Vector2(0.95, 0.965), 0.0, Vector2(-4, -4)))
	ink.draw_colored_polygon(shell, BODY.lightened(0.06))
	ink.draw_set_transform_matrix(place)
	for side: float in [-1.0, 1.0]:
		var id: String = "mouse1" if side < 0.0 else "mouse2"
		var half: PackedVector2Array = [Vector2(20 * side, -214), Vector2(70 * side, -206), Vector2(110 * side, -156), Vector2(121 * side, -62), Vector2(20 * side, -46)]
		InkArt.shape(ink, half, GOLD if is_lit(id) else BODY.lightened(0.18), 6.0)
		ink.draw_line(Vector2(44 * side, -190), Vector2(78 * side, -176), Color(1, 1, 1, 0.3), 7.0)
	_paint_dots(place, Vector2(26, 70), 8, 13, Color(0.05, 0.05, 0.1, 0.4))
	ink.draw_set_transform_matrix(place)
	var closed: PackedVector2Array = shell.duplicate()
	closed.append(shell[0])
	ink.draw_polyline(closed, InkArt.INK, 11.0)
	InkArt.box(ink, Rect2(-20, -196, 40, 102), InkArt.INK, 0.0)
	var is_turned: bool = is_lit("mouse3") or is_lit("mouse4") or is_lit("mouse5")
	ink.draw_rect(Rect2(-13, -188, 26, 86), GOLD if is_turned else ComicButton.RED)
	for i: int in 6:
		ink.draw_line(Vector2(-13, -180 + i * 15), Vector2(13, -180 + i * 15), InkArt.INK, 4.0)
	# Mabullet's own: a burst on the back.
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)
	for layer: Array in [[52.0, InkArt.INK], [43.0, ComicButton.RED]]:
		MenuIcons.draw(ink, place * Transform2D(0.1, Vector2.ONE * layer[0], 0.0, Vector2(0, 112)), &"burst", layer[1])
	InkLetters.draw_centred(ink, "M", Vector2(0, 112), 36.0, ComicButton.PAPER, 4.0, Vector2.ZERO, InkArt.INK, place)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)

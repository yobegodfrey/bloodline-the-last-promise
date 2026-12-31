class_name KeyboardArt
extends DeviceArt
## The keys of a keyboard in their usual places. Those in use have a colour for what they are for, and the chosen one says what it
## does. The places are fixed; the letters are those of the player's own layout.

## Rows from top to bottom: [key, width]. 0 leaves a gap.
const ROWS: Array = [
	[[KEY_ESCAPE, 1.0], [KEY_1, 1.0], [KEY_2, 1.0], [KEY_3, 1.0], [KEY_4, 1.0], [KEY_5, 1.0], [KEY_6, 1.0], [KEY_7, 1.0], [KEY_8, 1.0], [KEY_9, 1.0], [KEY_0, 1.0], [KEY_MINUS, 1.0], [KEY_EQUAL, 1.0], [KEY_BACKSPACE, 2.0]],
	[[KEY_TAB, 1.5], [KEY_Q, 1.0], [KEY_W, 1.0], [KEY_E, 1.0], [KEY_R, 1.0], [KEY_T, 1.0], [KEY_Y, 1.0], [KEY_U, 1.0], [KEY_I, 1.0], [KEY_O, 1.0], [KEY_P, 1.0], [KEY_BRACKETLEFT, 1.0], [KEY_BRACKETRIGHT, 1.0], [KEY_BACKSLASH, 1.5]],
	[[KEY_CAPSLOCK, 1.75], [KEY_A, 1.0], [KEY_S, 1.0], [KEY_D, 1.0], [KEY_F, 1.0], [KEY_G, 1.0], [KEY_H, 1.0], [KEY_J, 1.0], [KEY_K, 1.0], [KEY_L, 1.0], [KEY_SEMICOLON, 1.0], [KEY_APOSTROPHE, 1.0], [KEY_ENTER, 2.25]],
	[[KEY_SHIFT, 2.25], [KEY_Z, 1.0], [KEY_X, 1.0], [KEY_C, 1.0], [KEY_V, 1.0], [KEY_B, 1.0], [KEY_N, 1.0], [KEY_M, 1.0], [KEY_COMMA, 1.0], [KEY_PERIOD, 1.0], [KEY_SLASH, 1.0], [0, 1.0], [KEY_UP, 1.0], [0, 0.75]],
	[[KEY_CTRL, 1.5], [KEY_META, 1.25], [KEY_ALT, 1.25], [KEY_SPACE, 6.0], [0, 1.25], [KEY_LEFT, 1.0], [KEY_DOWN, 1.0], [KEY_RIGHT, 1.0], [0, 0.75]],
]
const UNITS: float = 15.0
## What a key is for: colour, word, actions.
const GROUPS: Array = [
	[Color(0.2, 0.62, 0.58), "Moving", [&"move_left", &"move_right", &"move_up", &"move_down", &"jump", &"dodge"]],
	[Color(0.84, 0.24, 0.2), "Blows", [&"attack_light", &"attack_heavy", &"parry", &"ghost_fury"]],
	[Color(0.26, 0.46, 0.84), "Guns", [&"shoot", &"aim", &"reload", &"switch_ranged", &"lock_on"]],
	[Color(0.95, 0.62, 0.16), "Primary weapons", [&"blade_1", &"blade_2", &"blade_3", &"blade_4", &"switch_melee", &"switch_melee_back"]],
	[Color(0.6, 0.36, 0.74), "Other", [&"interact", &"pause", &"objectives"]],
]
const SHORT: Dictionary = {KEY_ESCAPE: "Esc", KEY_BACKSPACE: "Back", KEY_CAPSLOCK: "Caps", KEY_META: "", KEY_LEFT: "<", KEY_RIGHT: ">", KEY_UP: "^", KEY_DOWN: "v",
	KEY_MINUS: "-", KEY_EQUAL: "=", KEY_BRACKETLEFT: "[", KEY_BRACKETRIGHT: "]", KEY_BACKSLASH: "\\", KEY_SEMICOLON: ";", KEY_APOSTROPHE: "'", KEY_COMMA: ",", KEY_PERIOD: ".", KEY_SLASH: "/",
}


func _get_held() -> Array[String]:
	var held: Array[String] = []
	for row: Array in ROWS:
		for key: Array in row:
			if key[0] != 0 and Input.is_physical_key_pressed(key[0]):
				held.append("key%d" % key[0])
	return held


func _get_color(id: String) -> Color:
	for group: Array in GROUPS:
		for action: StringName in group[2]:
			if InputRemapper.get_events(action, InputRemapper.Device.KEYBOARD).any(func(event: InputEvent) -> bool: return get_id(event) == id):
				return group[0]
	return Color.TRANSPARENT


func _paint() -> void:
	var unit: float = minf((size.x - 44.0) / UNITS, 84.0)
	var wide: float = unit * UNITS
	var from: Vector2 = Vector2((size.x - wide) * 0.5, size.y * 0.5 - unit * 2.2)
	var frame: Rect2 = Rect2(from, Vector2(wide, unit * 5.0)).grow(18.0)
	ink.draw_rect(Rect2(frame.position + Vector2(12, 16), frame.size), Color(InkArt.INK, 0.55))
	InkArt.box(ink, frame, Color(0.3, 0.29, 0.38), 9.0)
	for i: int in 22:
		ink.draw_circle(Vector2(frame.end.x - 12.0 - i * 13.0, frame.end.y - 10.0), maxf(5.0 - i * 0.2, 0.8), Color(InkArt.INK, 0.4))
	var lit: String = ""
	for r: int in ROWS.size():
		var x: float = from.x
		for key: Array in ROWS[r]:
			var room: float = key[1] * unit
			if key[0] != 0:
				var id: String = "key%d" % key[0]
				_paint_key(Rect2(x, from.y + r * unit, room, unit).grow(-3.0), key[0], id)
				if is_lit(id) and (lit.is_empty() or id in chosen):
					lit = id
			x += room
	_paint_banner(frame, lit)
	_paint_legend(frame)


func _paint_key(box: Rect2, key: Key, id: String) -> void:
	var color: Color = _get_color(id)
	var fill: Color = Color(0.46, 0.45, 0.54) if color.a <= 0.0 else color
	var word: Color = Color(1, 1, 1, 0.55) if color.a <= 0.0 else Color.WHITE
	if is_lit(id):
		ink.draw_rect(box.grow(6.0), GOLD)
		fill = GOLD
		word = InkArt.INK
	var push: float = 4.0 if id in _held else 0.0
	ink.draw_rect(box, InkArt.INK)
	var top: Rect2 = Rect2(box.position + Vector2(3, 3 + push), box.size - Vector2(6, 11))
	ink.draw_rect(top, fill)
	ink.draw_rect(Rect2(top.position, Vector2(top.size.x, 5)), Color(1, 1, 1, 0.25))
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = key
	var words: String = SHORT.get(key, InputPrompts.for_event(event))
	_write(words, top.grow(-3.0), int(box.size.y * (0.42 if words.length() < 2 else 0.3)), word, true)


## What the chosen key does, above the keyboard.
func _paint_banner(frame: Rect2, id: String) -> void:
	if id.is_empty():
		return
	var words: Array[String] = _get_words(id)
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = int(id.trim_prefix("key")) as Key
	var wide: float = minf(frame.size.x, 480.0)
	_paint_tag(Rect2(frame.get_center().x - wide * 0.5, frame.position.y - 92.0, wide, _get_tag_height(words)), InputPrompts.for_event(event), words, PadArt.DARK, true)


func _paint_legend(frame: Rect2) -> void:
	var font: Font = ComicButton.get_bold()
	var x: float = frame.position.x + 6.0
	var y: float = frame.end.y + 44.0
	for group: Array in GROUPS:
		var wide: float = font.get_string_size(group[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 62.0
		if x + wide > frame.end.x + 20.0:
			x = frame.position.x + 6.0
			y += 44.0
		InkArt.box(ink, Rect2(x, y - 14.0, 28, 28), group[0], 5.0)
		ink.draw_string_outline(font, Vector2(x + 38.0, y + 9.0), group[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 8, InkArt.INK)
		ink.draw_string(font, Vector2(x + 38.0, y + 9.0), group[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, ComicButton.PAPER)
		x += wide

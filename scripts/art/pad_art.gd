class_name PadArt
extends DeviceArt
## A controller with the shape of an Xbox Series X|S pad. Other makers' pads are shown with their own letters on the same shape,
## since the game goes by the place of a button. Drawn around the origin, about 640 units wide.

## Right half of the shell from the top middle down. The left half is its mirror image.
const SHELL: Array[Vector2] = [
	Vector2(0, -146), Vector2(72, -150), Vector2(150, -166), Vector2(214, -158), Vector2(262, -112), Vector2(292, -20), Vector2(318, 88), Vector2(322, 176), Vector2(292, 224), Vector2(246, 212),
	Vector2(196, 142), Vector2(140, 96), Vector2(64, 86),
]
const FACE: Dictionary = {JOY_BUTTON_A: Vector2(165, -34), JOY_BUTTON_B: Vector2(208, -76), JOY_BUTTON_X: Vector2(122, -76), JOY_BUTTON_Y: Vector2(165, -118)}
const COLORS: Dictionary = {
	JOY_BUTTON_A: Color(0.36, 0.72, 0.28), JOY_BUTTON_B: Color(0.87, 0.22, 0.2), JOY_BUTTON_X: Color(0.18, 0.46, 0.88), JOY_BUTTON_Y: Color(0.98, 0.72, 0.12),
}
## Signs instead of letters: circle, cross, square, triangle.
const SIGN_COLORS: Dictionary = {JOY_BUTTON_A: Color(0.45, 0.62, 0.95), JOY_BUTTON_B: Color(0.92, 0.4, 0.42), JOY_BUTTON_X: Color(0.88, 0.52, 0.78), JOY_BUTTON_Y: Color(0.35, 0.78, 0.66)}
const LEFT_STICK: Vector2 = Vector2(-165, -76)
const RIGHT_STICK: Vector2 = Vector2(84, 24)
const CROSS: Vector2 = Vector2(-84, 24)
const VIEW: Vector2 = Vector2(-40, -78)
const MENU: Vector2 = Vector2(40, -78)
const BODY: Color = Color(0.93, 0.92, 0.9)
const DARK: Color = Color(0.17, 0.17, 0.22)
## Ids of parts that cannot be changed.
const STICK_L: String = "stick_left"
const STICK_R: String = "stick_right"
const ARROWS: String = "arrows"
const TRIGGER_L: String = "axis4"
const TRIGGER_R: String = "axis5"
## Tags down the left side and down the right, then those along the top: id, the point they lead to, and corners on the way.
const LEFT: Array = [[TRIGGER_L, Vector2(-196, -206)], ["button9", Vector2(-218, -158)], [STICK_L, Vector2(-200, -76)], [ARROWS, Vector2(-110, 24)]]
const RIGHT: Array = [[TRIGGER_R, Vector2(196, -206)], ["button10", Vector2(218, -158)], ["button3", Vector2(178, -118)], ["button1", Vector2(222, -76)], ["button0", Vector2(179, -34)], [STICK_R, Vector2(118, 24)]]
const TOP: Array = [["button4", VIEW, Vector2(-62, -172)], ["button6", MENU, Vector2(40, -180)], ["button2", Vector2(116, -88), Vector2(80, -178)]]


static var _shell: PackedVector2Array


static func _get_shell() -> PackedVector2Array:
	if _shell.is_empty():
		var coarse: PackedVector2Array = SHELL.duplicate()
		for i: int in range(SHELL.size() - 1, 0, -1):
			coarse.append(Vector2(-SHELL[i].x, SHELL[i].y))
		_shell = InkArt.smooth(coarse)
	return _shell


func _get_held() -> Array[String]:
	var held: Array[String] = []
	var pad: int = InputManager.active_pad
	if pad == InputManager.NO_PAD:
		return held
	for button: int in JOY_BUTTON_DPAD_UP:
		if Input.is_joy_button_pressed(pad, button):
			held.append("button%d" % button)
	for button: int in range(JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT + 1):
		if Input.is_joy_button_pressed(pad, button):
			held.append(ARROWS)
	for axis: int in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		if Input.get_joy_axis(pad, axis) > 0.4:
			held.append("axis%d" % axis)
	for stick: Array in [[STICK_L, JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y], [STICK_R, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]]:
		if Vector2(Input.get_joy_axis(pad, stick[1]), Input.get_joy_axis(pad, stick[2])).length() > 0.4:
			held.append(stick[0])
	return held


## The words of a part: its own actions, then what it does together with the aim button and in menus.
func _get_words(id: String) -> Array[String]:
	var words: Array[String] = super(id)
	for base: StringName in InputPrompts.CHORDS:
		var other: StringName = InputPrompts.CHORDS[base]
		if get_id(InputRemapper.get_event(base, true)) == id and InputRemapper.get_event(other, true) == null:
			words.append("%s + this: %s" % [InputPrompts.for_pad(&"aim"), InputRemapper.NAMES[other]])
	if get_id(InputRemapper.get_event(&"attack_light", true)) == id:
		words.append("Near things: Interact")
	match id:
		"button0":
			words.append("Menus: Confirm")
		"button1":
			words.append("Menus: Back")
		STICK_L:
			words = ["Move, menus"]
			_add_press(words, "button7")
		STICK_R:
			words = ["Aim direction"]
			_add_press(words, "button8")
		ARROWS:
			words = ["Move, menus"]
	return words


func _add_press(words: Array[String], id: String) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = int(id.trim_prefix("button")) as JoyButton
	for action: String in super._get_words(id):
		words.append("%s: %s" % [InputPrompts.for_event(event), action])


func _is_hot(id: String) -> bool:
	return is_lit(id) or id == STICK_L and is_lit("button7") or id == STICK_R and is_lit("button8")


func _get_name(id: String) -> String:
	var family: InputManager.PadFamily = InputPrompts.get_family()
	var is_unknown: bool = family == InputManager.PadFamily.GENERIC
	match id:
		STICK_L:
			return "LS"
		STICK_R:
			return "RS"
		ARROWS:
			return "D-pad"
		TRIGGER_L:
			return "LT" if is_unknown else InputPrompts.TRIGGERS[family][0]
		TRIGGER_R:
			return "RT" if is_unknown else InputPrompts.TRIGGERS[family][1]
	if is_unknown:
		# The words for places are too long for a small tag.
		return {"button0": "Down", "button1": "Right", "button2": "Left", "button3": "Up", "button4": "Select", "button6": "Start", "button9": "LB", "button10": "RB"}.get(id, "?")
	return InputPrompts.BUTTONS[family].get(int(id.trim_prefix("button")), "?")


func _get_tint(id: String) -> Color:
	if id.begins_with("button") and int(id.trim_prefix("button")) in COLORS:
		var button: int = int(id.trim_prefix("button"))
		match InputPrompts.get_family():
			InputManager.PadFamily.XBOX:
				return COLORS[button].darkened(0.18)
			InputManager.PadFamily.PLAYSTATION:
				return SIGN_COLORS[button].darkened(0.3)
	return DARK


func _paint() -> void:
	var tag: float = clampf(size.x * 0.235, 168.0, 250.0)
	var large: float = minf((size.x - tag * 2.0 - 24.0) / 640.0, size.y / 1000.0)
	var top_row: float = 0.0
	for entry: Array in TOP:
		top_row = maxf(top_row, _get_tag_height(_get_words(entry[0])))
	var middle: Vector2 = Vector2(size.x * 0.5, top_row + 120.0 + 300.0 * large)
	middle.y = maxf(middle.y, size.y * 0.5)
	var place: Transform2D = Transform2D(0.0, Vector2(large, large), 0.0, middle)
	_paint_pad(place)
	for side: int in 2:
		var column: Array = [LEFT, RIGHT][side]
		var tall: float = 0.0
		for entry: Array in column:
			tall += _get_tag_height(_get_words(entry[0]))
		# Spread over the height that is left below the row on top.
		var room: float = size.y - top_row - 60.0
		var gap: float = clampf((room - tall) / column.size(), TAG_GAP, 46.0)
		var y: float = top_row + 40.0 + maxf((room - tall - gap * (column.size() - 1)) * 0.35, 0.0)
		for entry: Array in column:
			var words: Array[String] = _get_words(entry[0])
			var box: Rect2 = Rect2(0.0 if side == 0 else size.x - tag, y, tag, _get_tag_height(words))
			var from: Vector2 = Vector2(box.end.x if side == 0 else box.position.x, y + 26.0)
			var to: Vector2 = place * (entry[1] as Vector2)
			_paint_leader(PackedVector2Array([from, Vector2(from.x + (18.0 if side == 0 else -18.0), from.y), to]), _is_hot(entry[0]))
			_paint_tag(box, _get_name(entry[0]), words, _get_tint(entry[0]), _is_hot(entry[0]))
			y += box.size.y + gap
	for i: int in TOP.size():
		var words: Array[String] = _get_words(TOP[i][0])
		var wide: float = minf(tag * 1.06, size.x / 3.0 - 16.0)
		var box: Rect2 = Rect2(size.x * 0.5 + (i - 1) * (wide + 16.0) - wide * 0.5, 0.0, wide, _get_tag_height(words))
		_paint_leader(PackedVector2Array([Vector2(box.get_center().x, box.end.y), place * (TOP[i][2] as Vector2), place * (TOP[i][1] as Vector2)]), _is_hot(TOP[i][0]))
		_paint_tag(box, _get_name(TOP[i][0]), words, _get_tint(TOP[i][0]), _is_hot(TOP[i][0]))


func _paint_pad(place: Transform2D) -> void:
	var shell: PackedVector2Array = _get_shell()
	ink.draw_set_transform_matrix(place)
	# Triggers and bumpers stand behind the shell.
	for side: float in [-1.0, 1.0]:
		var trigger: String = TRIGGER_L if side < 0.0 else TRIGGER_R
		var bumper: String = "button9" if side < 0.0 else "button10"
		var pull: float = 10.0 if trigger in _held else 0.0
		var shape: PackedVector2Array = InkArt.smooth(PackedVector2Array([Vector2(132, -160), Vector2(146, -222 + pull), Vector2(188, -240 + pull), Vector2(226, -214 + pull), Vector2(240, -150)]))
		var ledge: PackedVector2Array = PackedVector2Array([Vector2(92, -168), Vector2(150, -188), Vector2(218, -180), Vector2(262, -138), Vector2(250, -104), Vector2(96, -130)])
		for part: Array in [[shape, trigger, DARK.lightened(0.12)], [ledge, bumper, DARK]]:
			var points: PackedVector2Array = part[0]
			for k: int in points.size():
				points[k].x *= side
			if is_lit(part[1]):
				ink.draw_polyline(points, GOLD, 24.0)
			InkArt.shape(ink, points, GOLD if is_lit(part[1]) else part[2], 8.0)
		ink.draw_line(Vector2(160 * side, -218 + pull), Vector2(200 * side, -222 + pull), Color(1, 1, 1, 0.3), 6.0)
		ink.draw_line(Vector2(120 * side, -162), Vector2(205 * side, -166), Color(1, 1, 1, 0.22), 5.0)
	ink.draw_set_transform_matrix(place * Transform2D(0.0, Vector2(12, 16)))
	ink.draw_colored_polygon(shell, Color(InkArt.INK, 0.55))
	ink.draw_set_transform_matrix(place)
	ink.draw_colored_polygon(shell, BODY.darkened(0.2))
	# The light comes from the upper left.
	ink.draw_set_transform_matrix(place * Transform2D(0.0, Vector2(0.965, 0.955), 0.0, Vector2(-5, -5)))
	ink.draw_colored_polygon(shell, BODY)
	for side: float in [-1.0, 1.0]:
		_paint_dots(place, Vector2(268.0 * side - 34.0, 92), 6, 12, Color(0.45, 0.45, 0.55, 0.45))
	ink.draw_set_transform_matrix(place)
	var closed: PackedVector2Array = shell.duplicate()
	closed.append(shell[0])
	ink.draw_polyline(closed, InkArt.INK, 11.0)
	ink.draw_arc(Vector2(0, -290), 170.0, 1.02, PI - 1.02, 18, Color(InkArt.INK, 0.3), 4.0)
	_paint_middle()
	_paint_cross()
	_paint_stick(LEFT_STICK, STICK_L, "button7", JOY_AXIS_LEFT_X)
	_paint_stick(RIGHT_STICK, STICK_R, "button8", JOY_AXIS_RIGHT_X)
	for button: int in FACE:
		_paint_face(place, button)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_middle() -> void:
	# A plain lamp: the maker's sign is not ours to print.
	ink.draw_circle(Vector2(0, -116), 27.0, InkArt.INK)
	ink.draw_circle(Vector2(0, -116), 21.0, Color(0.98, 0.98, 1.0))
	ink.draw_circle(Vector2(0, -116), 13.0, Color(0.72, 0.9, 0.74))
	for entry: Array in [[VIEW, "button4"], [MENU, "button6"]]:
		_paint_light(entry[0], 16.0, entry[1])
		ink.draw_circle(entry[0], 17.0, InkArt.INK)
		ink.draw_circle(entry[0], 12.5, GOLD if is_lit(entry[1]) else Color(0.8, 0.8, 0.82))
	ink.draw_rect(Rect2(VIEW + Vector2(-7, -6), Vector2(9, 8)), InkArt.INK, false, 2.5)
	ink.draw_rect(Rect2(VIEW + Vector2(-2, -2), Vector2(9, 8)), InkArt.INK, false, 2.5)
	for i: int in 3:
		ink.draw_line(MENU + Vector2(-7, -5 + i * 5), MENU + Vector2(7, -5 + i * 5), InkArt.INK, 2.6)
	InkArt.box(ink, Rect2(-13, -52, 26, 12), Color(0.8, 0.8, 0.82), 4.0)


func _paint_cross() -> void:
	_paint_light(CROSS, 44.0, ARROWS)
	ink.draw_circle(CROSS, 47.0, InkArt.INK)
	ink.draw_circle(CROSS, 41.0, Color(0.72, 0.72, 0.76))
	ink.draw_circle(CROSS + Vector2(2, 3), 35.0, Color(0.6, 0.6, 0.66))
	for grow: float in [4.0, 0.0]:
		var color: Color = InkArt.INK if grow > 0.0 else (GOLD if is_lit(ARROWS) else DARK.lightened(0.08))
		ink.draw_rect(Rect2(CROSS - Vector2(11, 34) - Vector2(grow, grow), Vector2(22, 68) + Vector2(grow, grow) * 2.0), color)
		ink.draw_rect(Rect2(CROSS - Vector2(34, 11) - Vector2(grow, grow), Vector2(68, 22) + Vector2(grow, grow) * 2.0), color)


func _paint_stick(at: Vector2, id: String, press: String, axis: JoyAxis) -> void:
	_paint_light(at, 48.0, id if is_lit(id) else press)
	ink.draw_circle(at, 52.0, InkArt.INK)
	ink.draw_circle(at, 45.0, Color(0.5, 0.5, 0.57))
	var tilt: Vector2 = Vector2.ZERO
	if InputManager.active_pad != InputManager.NO_PAD:
		tilt = Vector2(Input.get_joy_axis(InputManager.active_pad, axis), Input.get_joy_axis(InputManager.active_pad, axis + 1)).limit_length(1.0) * 11.0
	at += tilt
	ink.draw_circle(at, 38.0, InkArt.INK)
	ink.draw_circle(at, 33.0, GOLD if is_lit(press) else DARK.lightened(0.14))
	for i: int in 18:
		var way: Vector2 = Vector2.from_angle(TAU * i / 18.0)
		ink.draw_line(at + way * 27.0, at + way * 32.0, InkArt.INK, 3.0)
	ink.draw_circle(at, 22.0, DARK)
	ink.draw_arc(at, 16.0, PI, PI * 1.6, 10, Color(1, 1, 1, 0.35), 4.0)


func _paint_face(place: Transform2D, button: int) -> void:
	var at: Vector2 = FACE[button]
	var id: String = "button%d" % button
	var family: InputManager.PadFamily = InputPrompts.get_family()
	ink.draw_set_transform_matrix(place)
	_paint_light(at, 24.0, id)
	var press: Vector2 = Vector2(3, 4) if id in _held else Vector2.ZERO
	ink.draw_circle(at + Vector2(3, 5), 25.0, Color(InkArt.INK, 0.8))
	ink.draw_circle(at + press, 25.0, InkArt.INK)
	var fill: Color = COLORS[button] if family == InputManager.PadFamily.XBOX else DARK.lightened(0.1)
	ink.draw_circle(at + press, 20.0, fill)
	ink.draw_arc(at + press, 15.0, PI * 1.05, PI * 1.6, 8, Color(1, 1, 1, 0.55), 3.5)
	match family:
		InputManager.PadFamily.PLAYSTATION:
			_paint_sign(at + press, button)
		InputManager.PadFamily.XBOX, InputManager.PadFamily.NINTENDO:
			InkLetters.draw_centred(ink, InputPrompts.BUTTONS[family][button], at + press + Vector2(0, 1), 23.0, Color.WHITE, 3.0, Vector2.ZERO, InkArt.INK, place)


func _paint_sign(at: Vector2, button: int) -> void:
	var color: Color = SIGN_COLORS[button]
	match button:
		JOY_BUTTON_A:
			for way: Vector2 in [Vector2(8, 8), Vector2(8, -8)]:
				ink.draw_line(at - way, at + way, color, 4.0)
		JOY_BUTTON_B:
			ink.draw_arc(at, 9.0, 0.0, TAU, 20, color, 4.0)
		JOY_BUTTON_X:
			ink.draw_rect(Rect2(at - Vector2(8, 8), Vector2(16, 16)), color, false, 4.0)
		JOY_BUTTON_Y:
			ink.draw_polyline(PackedVector2Array([at + Vector2(0, -10), at + Vector2(10, 7), at + Vector2(-10, 7), at + Vector2(0, -10)]), color, 4.0)

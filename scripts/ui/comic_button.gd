class_name ComicButton
extends Button
## A button cut from paper, with ink around it and a hard shadow. The text is set as usual and lettered here: what follows
## "   |   " or ":  " becomes a tag on the right. A card also has a picture above its caption.

const PAPER: Color = Color(0.965, 0.925, 0.82)
const GOLD: Color = Color(1.0, 0.76, 0.22)
const RED: Color = Color(0.84, 0.17, 0.17)
const DIM: Color = Color(0.43, 0.41, 0.5)
const SPLIT: String = "   |   "
const VALUE: String = ":  "
const HOT_TIME: float = 0.11
const PUSH_TIME: float = 0.07
const POP_TIME: float = 0.24
const CAPTION: float = 84.0

static var _bold: FontVariation

## Picture beside the text. Found from the text if left empty.
var symbol: StringName = &""
## Cards only: called with (ink, place, box, heat, time). The box is around the origin.
var art: Callable
## Cannot be used yet. It can still be focused, and says why when pressed.
var is_closed: bool = false
## Largest height of the letters, compared with the button.
var letter_share: float = 0.36
## Colour of the paper it is cut from.
var paper: Color = PAPER
var ink: InkBatch = InkBatch.new()

var _heat: float = 0.0
var _push: float = 0.0
var _flash: float = 0.0
var _age: float = 9.0
var _time: float = 0.0
var _tick: int = 0


func _init(words: String = "") -> void:
	text = words
	clip_text = true
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus", &"hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	# The words are drawn here, as letters of ink.
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_disabled_color", &"font_hover_pressed_color"]:
		add_theme_color_override(state, Color(0, 0, 0, 0))
	for wake: Signal in [focus_entered, focus_exited, mouse_entered, mouse_exited, button_down, button_up]:
		wake.connect(set_process.bind(true))
	pressed.connect(func() -> void:
		_flash = 1.0
		set_process(true))
	set_process(false)


## For one of several answers: the one that counts has a tick and a colour of its own.
func set_chosen(on: bool) -> void:
	symbol = &"check" if on else &"ring"
	paper = Color(0.55, 0.86, 0.76) if on else PAPER
	queue_redraw()


static func get_bold() -> Font:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = ThemeDB.fallback_font
		_bold.variation_embolden = 0.85
	return _bold


## Is not drawn until appear() is called, so that a full page is not drawn all in one frame.
func hold() -> void:
	_age = -99.0
	set_process(false)
	queue_redraw()


## Pops into place after a moment.
func appear(delay: float) -> void:
	_age = -delay
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_age += delta
	var is_hot: bool = has_focus() or (is_hovered() and InputManager.device_kind != InputManager.DeviceKind.TOUCH)
	var is_down: bool = get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
	var before: Array = [_heat, _push, _flash]
	_heat = move_toward(_heat, 1.0 if is_hot else 0.0, delta / HOT_TIME)
	_push = move_toward(_push, 1.0 if is_down else 0.0, delta / PUSH_TIME)
	_flash = move_toward(_flash, 0.0, delta / 0.22)
	_tick += 1
	if before != [_heat, _push, _flash] or _age < POP_TIME + 0.05:
		queue_redraw()
	elif is_hot:
		# The chosen one stays alive, at a third of the frame rate.
		if _tick % 3 == 0 and not SettingsManager.get_value(&"reduced_effects"):
			queue_redraw()
	else:
		set_process(false)


func _draw() -> void:
	if _age < 0.0 or size.x < 70.0 or size.y < 40.0:
		return
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var t: float = clampf(_age / POP_TIME, 0.0, 1.0) - 1.0
	var pop: float = 1.0 + 2.4 * t * t * t + 1.4 * t * t
	if pop < 0.05:
		return
	var tilt: float = (-0.012 if art.is_valid() else -0.008) * _heat
	var grow: float = pop * (1.0 + (0.035 if art.is_valid() else 0.018) * _heat - 0.03 * _push)
	var middle: Vector2 = size * 0.5
	var sink: Vector2 = Vector2(6, 7) * _push
	var place: Transform2D = Transform2D(tilt, Vector2(grow, grow), 0.0, middle + sink + Vector2(5.0 * _heat, 0) * float(not art.is_valid()))
	var half: Vector2 = middle - Vector2(12, 9)
	var fill: Color = paper.lerp(PAPER if paper == GOLD else GOLD, _heat)
	var word: Color = InkArt.INK
	if is_closed or disabled:
		fill = DIM.lerp(Color(0.58, 0.55, 0.66), _heat)
	if _push > 0.5 or _flash > 0.6:
		fill = RED
		word = PAPER
	ink.draw_set_transform_matrix(place * Transform2D(0.0, Vector2(9, 10) - sink * 1.2))
	ink.draw_colored_polygon(_get_shape(half, 5.0), Color(InkArt.INK, 0.8))
	ink.draw_set_transform_matrix(place)
	if _heat > 0.0:
		ink.draw_colored_polygon(_get_shape(half, 5.0 + 7.0 * _heat), RED)
	ink.draw_colored_polygon(_get_shape(half, 5.0), InkArt.INK)
	ink.draw_colored_polygon(_get_shape(half, 0.0), fill)
	if art.is_valid():
		_paint_card(place, half, fill, word)
	else:
		_paint_plate(place, half, fill, word)
	if _flash > 0.0:
		ink.draw_set_transform_matrix(place)
		for i: int in 12:
			var way: Vector2 = Vector2.from_angle(TAU * i / 12.0 + 0.2)
			var edge: Vector2 = Vector2(way.x * (half.x + 8.0), way.y * (half.y + 8.0))
			ink.draw_line(edge + way * 16.0 * (1.0 - _flash), edge + way * (16.0 + 30.0 * (1.0 - _flash)), Color(GOLD, _flash), 6.0)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


## Hand-cut: no two buttons have quite the same corners.
func _get_shape(half: Vector2, grow: float) -> PackedVector2Array:
	var odd: int = hash(get_index() * 7 + int(size.x)) % 5
	var a: float = 7.0 + odd
	var b: float = 3.0 - odd * 1.2
	half += Vector2(grow, grow)
	return PackedVector2Array([
		Vector2(-half.x + a, -half.y + b * 0.6), Vector2(half.x * 0.3, -half.y - 1.5), Vector2(half.x + a * 0.4, -half.y - b * 0.4), Vector2(half.x - a, half.y - b * 0.5), Vector2(-half.x * 0.4, half.y + 1.5), Vector2(-half.x - a * 0.4, half.y),
	])


func _paint_plate(place: Transform2D, half: Vector2, fill: Color, word: Color) -> void:
	_paint_dots(half, fill)
	var parts: PackedStringArray = [text]
	if SPLIT in text:
		parts = text.split(SPLIT)
	elif VALUE in text:
		parts = text.split(VALUE, true, 1)
	var id: StringName = &"lock" if is_closed else (symbol if symbol != &"" else MenuIcons.find(parts[0]))
	var left: float = -half.x + 24.0
	if id != &"" and size.x > 260.0:
		var badge: float = half.y * 0.98
		ink.draw_set_transform_matrix(place)
		ink.draw_colored_polygon(PackedVector2Array([Vector2(-half.x + 7, -half.y), Vector2(-half.x + badge * 2.0 + 12, -half.y), Vector2(-half.x + badge * 2.0 - 4, half.y + 2), Vector2(-half.x - 5, half.y + 2)]), RED.lerp(InkArt.INK, 0.0 if _heat > 0.5 else 1.0) if not is_closed else Color(0.22, 0.2, 0.28))
		var nod: float = sin(_time * 5.0) * 0.08 * _heat
		MenuIcons.draw(ink, place * Transform2D(nod, Vector2.ONE * half.y * (0.52 + 0.07 * _heat), 0.0, Vector2(-half.x + badge + 3.0, 0)), id, PAPER)
		left += badge * 2.0
	var letters: float = minf(size.y * letter_share, 46.0)
	var room: float = half.x - 16.0 - left
	var right: float = half.x - 20.0
	for i: int in range(parts.size() - 1, 0, -1):
		var used: float = _paint_tag(place, parts[i], right, minf(letters * 0.98, 32.0), room * 0.62)
		right -= used + 12.0
		room -= used + 12.0
	if not _can_letter(parts[0]):
		ink.draw_set_transform_matrix(place)
		ink.draw_string(get_bold(), Vector2(left, 11), parts[0], HORIZONTAL_ALIGNMENT_LEFT, room, 30, word)
		return
	letters = InkLetters.fit(parts[0], letters, room)
	if id == &"" and parts.size() == 1:
		InkLetters.draw_centred(ink, parts[0], Vector2.ZERO, letters, word, 0.0, Vector2.ZERO, word, place)
	else:
		InkLetters.draw(ink, parts[0], Vector2(left, -letters * 0.5), letters, word, 0.0, Vector2.ZERO, word, place)


## A small dark label. Returns its width.
func _paint_tag(place: Transform2D, words: String, right: float, letters: float, most: float) -> float:
	var font_size: int = int(letters * 1.02)
	var width: float = get_bold().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if width > most:
		font_size = int(font_size * most / width)
		width = most
	var box: Rect2 = Rect2(right - width - 26.0, -letters * 0.86, width + 26.0, letters * 1.72)
	ink.draw_set_transform_matrix(place)
	var tint: Color = Color(0.14, 0.12, 0.2)
	if words in ["On", "Carried", "Fitted", "Performance"]:
		tint = Color(0.13, 0.42, 0.4)
	ink.draw_colored_polygon(PackedVector2Array([box.position + Vector2(8, 0), Vector2(box.end.x + 6, box.position.y), box.end - Vector2(4, 0), Vector2(box.position.x - 6, box.end.y)]), tint)
	ink.draw_string(get_bold(), Vector2(box.position.x, font_size * 0.36), words, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, font_size, PAPER)
	return box.size.x


func _paint_card(place: Transform2D, half: Vector2, fill: Color, word: Color) -> void:
	var foot: float = CAPTION if SPLIT in text else CAPTION * 0.68
	var box: Rect2 = Rect2(-half + Vector2(9, 9), Vector2(half.x * 2.0 - 18, half.y * 2.0 - foot - 14))
	ink.draw_rect(box.grow(5.0), InkArt.INK)
	if _heat > 0.0:
		art.call(ink, place, box, _heat, _time)
	else:
		# Drawn once and then only moved, since all cards of a page pop up together.
		ink.stamp(hash([get_instance_id(), text, is_closed, box]), place, art.bind(ink, Transform2D.IDENTITY, box, 0.0, 0.0))
	ink.draw_set_transform_matrix(place)
	ink.draw_rect(box, InkArt.INK, false, 5.0)
	ink.draw_colored_polygon(PackedVector2Array([Vector2(-half.x + 1, half.y - foot + 1), Vector2(half.x - 1, half.y - foot - 9), Vector2(half.x - 6, half.y - 2), Vector2(-half.x - 1, half.y - 2)]), fill)
	ink.draw_line(Vector2(-half.x, half.y - foot + 1), Vector2(half.x, half.y - foot - 9), InkArt.INK, 5.0)
	var parts: PackedStringArray = text.split(SPLIT)
	var room: float = half.x * 2.0 - 40.0
	var letters: float = InkLetters.fit(parts[0], 27.0, room)
	var y: float = half.y - foot + 15.0
	InkLetters.draw(ink, parts[0], Vector2(-half.x + 18.0, y), letters, word, 0.0, Vector2.ZERO, word, place)
	if parts.size() > 1:
		ink.draw_set_transform_matrix(place)
		ink.draw_string(get_bold(), Vector2(-half.x + 18.0, half.y - 13.0), "   ".join(parts.slice(1)), HORIZONTAL_ALIGNMENT_LEFT, room, 21, Color(word, 0.85))
	if is_closed:
		ink.draw_set_transform_matrix(place)
		ink.draw_rect(box, Color(0.08, 0.07, 0.13, 0.62))
		MenuIcons.draw(ink, place * Transform2D(0.0, Vector2(34, 34), 0.0, box.get_center()), &"lock", PAPER)


## The printer's dots, larger toward the lower right corner. They drift while the button is chosen.
func _paint_dots(half: Vector2, fill: Color) -> void:
	var shade: Color = Color(fill.darkened(0.3), 0.5)
	var step: float = 13.0
	var drift: float = fmod(_time * 9.0, step) * _heat
	for i: int in 24:
		var column: int = i % 8
		var row: int = int(i / 8.0)
		var x: float = half.x - 17.0 - column * step - (row % 2) * step * 0.5 + drift
		if x < half.x - 12.0:
			ink.draw_circle(Vector2(x, half.y - 8.0 - row * step * 0.9), 5.2 - column * 0.55 - row * 0.5, shade)


static func _can_letter(words: String) -> bool:
	for letter: String in words.to_upper():
		if not InkLetters.has_letter(letter):
			return false
	return true

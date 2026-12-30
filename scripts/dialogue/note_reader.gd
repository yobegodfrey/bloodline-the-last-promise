class_name NoteReader
extends Control
## Shows a found note as a page from a comic: a picture in one panel and the words in captions that arrive one by one.
## The first press shows everything, the next one closes the page. It pauses the game unless something else already did.

signal finished

const OPEN_TIME: float = 0.32
const CLOSE_TIME: float = 0.2
const PANEL_PAUSE: float = 0.85
const PANEL_TIME: float = 0.24
const PAPER: Color = Color(0.93, 0.89, 0.79)
const WIDEST: float = 1500.0
const TALLEST: float = 830.0
const LINE: float = 1.34

var ink: InkBatch = InkBatch.new()

var _id: String = ""
var _title: String = ""
var _place: String = ""
var _panels: PackedStringArray = []
var _shown: int = 0
var _age: float = 0.0
var _panel_age: float = 0.0
var _closing: float = -1.0
var _was_paused: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 20
	hide()


## Opens the page and returns when it is closed: await reader.read(note, "Level 1", 2)
func read(note: Dictionary, level_title: String, number: int, total: int = 3) -> void:
	_id = note.id
	_title = note.title
	_place = "%s   %d / %d" % [level_title, number, total]
	_panels = split(note.text)
	_shown = 0
	_age = 0.0
	_panel_age = 0.0
	_closing = -1.0
	_was_paused = get_tree().paused
	get_tree().paused = true
	AudioManager.duck(true)
	AudioManager.play(&"note_open")
	show()
	queue_redraw()
	await finished


func is_playing() -> bool:
	return visible


func is_complete() -> bool:
	return _shown >= _panels.size()


## The words, cut into at most three captions between sentences. Nothing is left out or changed.
static func split(text: String) -> PackedStringArray:
	var sentences: PackedStringArray = []
	var current: String = ""
	for i: int in text.length():
		current += text[i]
		var ends: bool = text[i] in ".?!" and (i + 1 >= text.length() or text[i + 1] == " ")
		# Initials and list numbers are not the end of a sentence.
		var last_word: String = current.strip_edges().get_slice(" ", current.strip_edges().get_slice_count(" ") - 1)
		if ends and (last_word.length() > 2 and not last_word.trim_suffix(".").contains(".") or i + 1 >= text.length()):
			sentences.append(current.strip_edges())
			current = ""
	if not current.strip_edges().is_empty():
		sentences.append(current.strip_edges())
	while sentences.size() > 3:
		# The two shortest neighbours share a caption.
		var best: int = 0
		for i: int in sentences.size() - 1:
			if sentences[i].length() + sentences[i + 1].length() < sentences[best].length() + sentences[best + 1].length():
				best = i
		sentences[best] = sentences[best] + " " + sentences[best + 1]
		sentences.remove_at(best + 1)
	return sentences


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	_panel_age += delta
	if _closing >= 0.0:
		_closing += delta
		if _closing >= CLOSE_TIME:
			_end()
			return
	elif not is_complete() and _age > OPEN_TIME and _panel_age > (PANEL_PAUSE if _shown > 0 else 0.1):
		_reveal()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"attack_light") or event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		_press()
	elif event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		_close()


func _input(event: InputEvent) -> void:
	if visible and event is InputEventScreenTouch and event.pressed:
		get_viewport().set_input_as_handled()
		_press()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_press()


func _press() -> void:
	if _age < OPEN_TIME * 0.6 or _closing >= 0.0:
		return
	if is_complete():
		_close()
		return
	_shown = _panels.size()
	_panel_age = 0.0
	AudioManager.play(&"page", -6.0)


func _reveal() -> void:
	_shown += 1
	_panel_age = 0.0
	AudioManager.play(&"page", -8.0, 0.12)


func _close() -> void:
	if _closing < 0.0:
		_closing = 0.0
		AudioManager.play(&"page", -4.0)


func _end() -> void:
	hide()
	get_tree().paused = _was_paused
	AudioManager.duck(false)
	finished.emit()


## The page on the screen, whatever its shape. Narrow screens get a smaller picture.
func get_page() -> Rect2:
	var safe: Rect2 = SafeArea.get_rect(get_viewport())
	var wanted: Vector2 = Vector2(minf(safe.size.x - 100.0, WIDEST), minf(safe.size.y - 90.0, TALLEST))
	return Rect2(safe.get_center() - wanted * 0.5, wanted)


func _draw() -> void:
	ink.keeps_text_on_top = true
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var view: Vector2 = get_viewport_rect().size
	var open: float = clampf(_age / OPEN_TIME, 0.0, 1.0)
	if _closing >= 0.0:
		open = 1.0 - clampf(_closing / CLOSE_TIME, 0.0, 1.0)
	var calm: bool = SettingsManager.get_value(&"reduced_effects")
	ink.draw_rect(Rect2(Vector2.ZERO, view), Color(InkArt.INK, 0.74 * open))
	if not calm:
		# Rays behind the page, as on a splash panel.
		for i: int in 10:
			var way: float = TAU * i / 10.0 + _age * 0.03
			ink.draw_colored_polygon(PackedVector2Array([view * 0.5, view * 0.5 + Vector2.from_angle(way) * view.x, view * 0.5 + Vector2.from_angle(way + 0.2) * view.x]), Color(1.0, 0.72, 0.2, 0.05 * open))
	var page: Rect2 = get_page()
	var swing: float = 0.0 if calm else (1.0 - ease(open, 0.3)) * -0.16
	var size_now: float = lerpf(0.72, 1.0, ease(open, 0.25)) * (1.0 + (0.0 if calm else 0.03 * sin(open * PI)))
	var centre: Vector2 = page.get_center() + Vector2(0, (1.0 - ease(open, 0.3)) * view.y * 0.5)
	var place: Transform2D = Transform2D(swing, Vector2.ONE * size_now, 0.0, centre) * Transform2D(0.0, -page.size * 0.5)
	_paint_page(place, page.size)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_page(place: Transform2D, room: Vector2) -> void:
	var margin: float = 30.0
	var header: float = 92.0
	var footer: float = 62.0
	var picture: float = minf(room.y - header - footer - margin, room.x * 0.46)
	var frame: Rect2 = Rect2(margin, header, picture, picture)
	ink.draw_set_transform_matrix(place)
	ink.draw_rect(Rect2(Vector2(14, 16), room), Color(InkArt.INK, 0.8))
	ink.draw_rect(Rect2(Vector2.ZERO, room), PAPER)
	var ratio: float = picture / NoteArt.PAGE
	var zoom: float = 1.0 + (0.0 if SettingsManager.get_value(&"reduced_effects") else minf(_age * 0.008, 0.05))
	var mark: int = ink.get_mark()
	NoteArt.draw(ink, place * Transform2D(0.0, Vector2.ONE * ratio * zoom, 0.0, frame.get_center() - Vector2.ONE * picture * zoom * 0.5), _id, _age)
	ink.clip_since(mark, place, frame)
	ink.draw_set_transform_matrix(place)
	for i: int in 26:
		ink.draw_circle(Vector2(room.x - 16 - (i % 13) * 22, room.y - 16 - int(i / 13.0) * 22), 6.0 - (i % 13) * 0.4, Color(InkArt.INK, 0.12))
	ink.draw_rect(frame, InkArt.INK, false, 11.0)
	ink.draw_rect(Rect2(Vector2.ZERO, room), InkArt.INK, false, 9.0)
	_paint_header(room)
	_paint_captions(Rect2(frame.end.x + 34, header, room.x - frame.end.x - 34 - margin, picture))
	_paint_footer(room, footer)


func _paint_header(room: Vector2) -> void:
	var font: Font = InkArt.get_title_font()
	var font_size: int = 50
	var width: float = font.get_string_size(_title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if width > room.x * 0.62:
		font_size = int(font_size * room.x * 0.62 / width)
		width = room.x * 0.62
	InkArt.panel(ink, Rect2(24, -18, width + 66, 80), Color(0.74, 0.14, 0.14), 16.0, 7.0)
	ink.draw_string_outline(font, Vector2(54, 40), _title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 12, InkArt.INK)
	ink.draw_string(font, Vector2(54, 40), _title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1.0, 0.94, 0.8))
	var label: float = ThemeDB.fallback_font.get_string_size(_place, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	ink.draw_string(ThemeDB.fallback_font, Vector2(room.x - label - 34, 52), _place, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(InkArt.INK, 0.75))


## Captions step down the page, each a little further to one side than the last.
func _paint_captions(area: Rect2) -> void:
	var font_size: int = _fit_text(area)
	var y: float = area.position.y + 4.0
	var spare: float = area.size.y
	for text: String in _panels:
		spare -= _get_height(text, area.size.x - 100.0, font_size)
	var gap: float = clampf(spare / (_panels.size() + 1.0), 12.0, 58.0)
	y += maxf((spare - gap * (_panels.size() - 1)) * 0.5, 0.0)
	for i: int in _panels.size():
		var height: float = _get_height(_panels[i], area.size.x - 100.0, font_size)
		if i < _shown:
			var slide: float = 1.0
			if i == _shown - 1:
				slide = ease(clampf(_panel_age / PANEL_TIME, 0.0, 1.0), 0.3)
			var box: Rect2 = Rect2(area.position.x + (22.0 if i % 2 == 1 else 0.0) + (1.0 - slide) * 90.0, y, area.size.x - 30.0, height)
			InkArt.panel(ink, box, Color(DialoguePlayer.CAPTION if i % 2 == 0 else DialoguePlayer.BALLOON, slide), 8.0, 6.0)
			var line_y: float = box.position.y + 26.0 + font_size * 0.86
			for line: String in wrap_text(_panels[i], area.size.x - 100.0, font_size):
				ink.draw_string(ThemeDB.fallback_font, Vector2(box.position.x + 34.0, line_y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(InkArt.INK, slide))
				line_y += font_size * LINE
		y += height + gap


func _paint_footer(room: Vector2, footer: float) -> void:
	if not is_complete() and _age < OPEN_TIME + 0.3:
		return
	var verb: String = "Close" if is_complete() else "Show all"
	var button: String = InputPrompts.for_action(&"interact")
	var text: String = "Tap: %s" % verb.to_lower() if button.is_empty() else "[%s] %s" % [button, verb]
	var font_size: int = 30
	PromptArt.draw(ink, Vector2(room.x - PromptArt.get_width(text, font_size) - 40.0, room.y - footer * 0.36), text, font_size, InkArt.INK)


## The largest lettering that fits, within the player's own text size.
func _fit_text(area: Rect2) -> int:
	var font_size: int = int(42 * SettingsManager.get_value(&"subtitle_scale"))
	while font_size > 20:
		var needed: float = 12.0 * (_panels.size() - 1)
		for text: String in _panels:
			needed += _get_height(text, area.size.x - 100.0, font_size)
		if needed <= area.size.y:
			break
		font_size -= 2
	return font_size


func _get_height(text: String, width: float, font_size: int) -> float:
	return wrap_text(text, width, font_size).size() * font_size * LINE + 44.0


static func wrap_text(text: String, width: float, font_size: int) -> PackedStringArray:
	var lines: PackedStringArray = []
	var current: String = ""
	for word: String in text.split(" "):
		var longer: String = word if current.is_empty() else current + " " + word
		if not current.is_empty() and ThemeDB.fallback_font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
			lines.append(current)
			current = word
		else:
			current = longer
	lines.append(current)
	return lines

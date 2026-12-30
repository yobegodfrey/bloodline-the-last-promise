class_name DialoguePlayer
extends Control
## Plays a story scene as comic panels: a picture, a portrait and a balloon with typed text.
## It pauses the game. A scene that was seen before can be skipped.

signal finished

const CHARACTERS_PER_SECOND: float = 42.0
const FONT_SIZE: int = 36
const BALLOON: Color = Color(0.97, 0.95, 0.88)
const CAPTION: Color = Color(1.0, 0.86, 0.45)
const PORTRAIT_WIDTH: float = 250.0
## A panel stays at least this long, so one press cannot rush through two.
const SHORTEST_PANEL: float = 0.15

## All scenes of the level: id -> Array of lines.
var scenes: Dictionary = {}
## Keeps scenes with the same name in different levels apart in the list of seen scenes.
var seen_prefix: String = ""

var ink: InkBatch = InkBatch.new()

var _lines: Array = []
var _index: int = -1
var _shown: float = 0.0
var _age: float = 0.0
var _time: float = 0.0
var _blip: float = 0.0
var _can_skip: bool = false
var _blinker: Blinker = Blinker.new()
var _text: Label = Label.new()
var _skip: Button = Button.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.add_theme_color_override(&"font_color", InkArt.INK)
	add_child(_text)
	_skip.text = "Skip  >>"
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.add_theme_font_size_override(&"font_size", 30)
	_skip.custom_minimum_size = Vector2(190, 76)
	_skip.pressed.connect(skip)
	add_child(_skip)
	hide()


func load_scenes(path: String) -> void:
	var file: JSON = load(path) as JSON
	scenes = file.data if file != null and file.data is Dictionary else {}


## Shows a scene and returns when it ends: await dialogue.play("opening")
func play(id: String) -> void:
	if not scenes.has(id):
		push_error("No story scene called %s" % id)
		return
	_lines = scenes[id]
	_index = -1
	_can_skip = SaveManager.has_seen(seen_prefix + id)
	SaveManager.mark_seen(seen_prefix + id)
	get_tree().paused = true
	AudioManager.duck(true)
	show()
	_advance()
	await finished


func is_playing() -> bool:
	return visible


func skip() -> void:
	if visible and _can_skip:
		_end()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_age += delta
	_blinker.update(delta)
	if not _is_complete():
		_shown += delta * CHARACTERS_PER_SECOND * SettingsManager.get_value(&"dialogue_speed")
		_text.visible_characters = int(_shown)
		_blip -= delta
		if _blip <= 0.0 and _line().has("speaker"):
			_blip = 0.07
			AudioManager.play(&"blip", -10.0, 0.18)
	_layout()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		skip()
	elif event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"attack_light"):
		get_viewport().set_input_as_handled()
		_press()


## Any finger turns the page. Godot makes clicks of the first finger only, so taps would be lost while a thumb still
## rests on the stick.
func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventScreenTouch or not event.pressed:
		return
	get_viewport().set_input_as_handled()
	if _skip.visible and _skip.get_global_rect().grow(12.0).has_point(event.position):
		skip()
	else:
		_press()


## Clicks anywhere do the same. Clicks made from touches were handled above.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_press()


## The first press completes the text, the next one turns the page.
func _press() -> void:
	if _age < SHORTEST_PANEL:
		return
	if not _is_complete():
		_shown = _text.text.length()
		_text.visible_characters = -1
	else:
		_advance()


func _advance() -> void:
	_index += 1
	if _index >= _lines.size():
		_end()
		return
	var line: Dictionary = _line()
	_text.text = line.text
	_text.visible_characters = 0
	_shown = 0.0
	_age = 0.0
	AudioManager.play(StringName(line.get("sound", "page")), -4.0)
	_layout()
	queue_redraw()


func _end() -> void:
	hide()
	get_tree().paused = false
	AudioManager.duck(false)
	finished.emit()


func _line() -> Dictionary:
	return _lines[_index]


func _is_complete() -> bool:
	return _shown >= _text.text.length()


func _get_balloon() -> Rect2:
	var safe: Rect2 = SafeArea.get_rect(get_viewport())
	var width: float = minf(safe.size.x - 120.0, 1500.0)
	var height: float = maxf(200.0, _text.get_line_count() * _text.get_line_height() + 90.0)
	return Rect2(safe.get_center().x - width * 0.5, safe.end.y - height - 36.0, width, height)


func _layout() -> void:
	_text.add_theme_font_size_override(&"font_size", int(FONT_SIZE * SettingsManager.get_value(&"subtitle_scale")))
	var box: Rect2 = _get_balloon()
	var indent: float = PORTRAIT_WIDTH if _line().has("speaker") else 40.0
	_text.position = box.position + Vector2(indent + 30.0, 28.0)
	_text.size = Vector2(box.size.x - indent - 90.0, box.size.y - 50.0)
	var safe: Rect2 = SafeArea.get_rect(get_viewport())
	_skip.visible = _can_skip
	_skip.position = Vector2(safe.end.x - _skip.size.x - 40.0, safe.position.y + 30.0)


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	if _index < 0 or _index >= _lines.size():
		return
	var line: Dictionary = _line()
	var view: Vector2 = get_viewport_rect().size
	var picture: StringName = StringName(line.get("picture", ""))
	ink.draw_rect(Rect2(Vector2.ZERO, view), Color(InkArt.INK, 1.0 if picture != &"" else 0.45))
	var box: Rect2 = _get_balloon()
	if picture != &"":
		_draw_picture(picture, view, box)
	if line.has("speaker"):
		_draw_balloon(box, line)
	else:
		InkArt.box(ink, Rect2(box.position + Vector2(10, 10), box.size), InkArt.INK, 0.0)
		InkArt.box(ink, box, CAPTION, 6.0)
	if _is_complete() and fmod(_time, 0.9) < 0.6:
		var at: Vector2 = box.end - Vector2(48, 40)
		InkArt.shape(ink, PackedVector2Array([at, at + Vector2(26, 0), at + Vector2(13, 18)]), Color(0.85, 0.2, 0.2), 3.0)


func _draw_picture(picture: StringName, view: Vector2, box: Rect2) -> void:
	var room: Rect2 = Rect2(40, 34, view.x - 80, maxf(box.position.y - 64.0, 200.0))
	var ratio: float = minf(room.size.x / ComicArt.PAGE.x, room.size.y / ComicArt.PAGE.y)
	# A slow push in keeps a still panel alive.
	var zoom: float = 1.0 + (0.0 if SettingsManager.get_value(&"reduced_effects") else minf(_age * 0.006, 0.05))
	var size: Vector2 = ComicArt.PAGE * ratio
	var frame: Rect2 = Rect2(room.get_center() - size * 0.5, size)
	var inner: Vector2 = size * zoom
	ComicArt.draw(ink, Transform2D(0.0, Vector2.ONE * ratio * zoom, 0.0, frame.get_center() - inner * 0.5), picture, _time)
	# Cover whatever spills over the edge, then draw the frame.
	for edge: Rect2 in [
		Rect2(0, 0, view.x, frame.position.y), Rect2(0, frame.end.y, view.x, view.y - frame.end.y),
		Rect2(0, 0, frame.position.x, view.y), Rect2(frame.end.x, 0, view.x - frame.end.x, view.y),
	]:
		ink.draw_rect(edge, InkArt.INK)
	ink.draw_rect(frame, BALLOON, false, 9.0)


func _draw_balloon(box: Rect2, line: Dictionary) -> void:
	ink.draw_rect(Rect2(box.position + Vector2(10, 10), box.size), InkArt.INK)
	InkArt.box(ink, box, BALLOON, 6.0)
	var id: StringName = StringName(line.speaker)
	var look: FigureLook = Cast.get_look(id)
	var portrait: Rect2 = Rect2(box.position + Vector2(14, 14), Vector2(PORTRAIT_WIDTH - 10, box.size.y - 28))
	ink.draw_rect(portrait, look.top.lerp(Color(0.95, 0.85, 0.6), 0.45))
	var radius: float = minf(portrait.size.y * 0.33, 78.0)
	var centre: Vector2 = Vector2(portrait.get_center().x - 4.0, portrait.end.y - radius * 1.12)
	FigureArt.draw_head(ink, Transform2D(0.0, Vector2(radius, radius), 0.0, centre), look, _blinker.apply(StringName(line.get("mood", "neutral"))))
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)
	ink.draw_rect(portrait, InkArt.INK, false, 6.0)
	var speaker: String = Cast.NAMES.get(id, String(id).capitalize())
	var name_size: Vector2 = ThemeDB.fallback_font.get_string_size(speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, 30)
	var plate: Rect2 = Rect2(box.position + Vector2(PORTRAIT_WIDTH + 20, -26), Vector2(name_size.x + 44, 50))
	InkArt.box(ink, plate, look.accent if id != &"nia" else look.top, 5.0)
	InkArt.text(ink, Vector2(plate.get_center().x, plate.position.y + 36), speaker, 30, Color.WHITE, 8, 600.0)

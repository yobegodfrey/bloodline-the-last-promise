class_name DeviceArt
extends Control
## The picture of an input device on its settings page: every button with a tag that says what it does. The button of the row
## that is chosen lights up, and so does every button that is held at the moment, so a player can try them all.
##
## Parts are called by the text of InputRemapper.to_data, see get_id().

const GOLD: Color = ComicButton.GOLD
const TAG_LINE: float = 25.0
const TAG_GAP: float = 12.0
## The light around a chosen button beats this often in a second.
const BEAT: float = 1.6

var ink: InkBatch = InkBatch.new()
## Lit up because the row for it is chosen.
var chosen: Array[String] = []

var _held: Array[String] = []
var _time: float = 0.0
var _tick: int = 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func get_id(event: InputEvent) -> String:
	if event == null:
		return ""
	var data: Dictionary = InputRemapper.to_data(event)
	return "%s%d" % [data.type, data.code]


func choose(events: Array[InputEvent]) -> void:
	chosen.assign(events.map(get_id))
	queue_redraw()


func is_lit(id: String) -> bool:
	return id in chosen or id in _held


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	var held: Array[String] = _get_held()
	_tick += 1
	if held != _held or not chosen.is_empty() and _tick % 3 == 0 and not SettingsManager.get_value(&"reduced_effects"):
		_held = held
		queue_redraw()


func _draw() -> void:
	ink.keeps_text_on_top = true
	ink.begin(self)
	_paint()
	ink.flush()


## Override: ids of everything that is held down now.
func _get_held() -> Array[String]:
	return []


## Override to draw the device and its tags.
func _paint() -> void:
	pass


## What an input does, as the lines of its tag.
func _get_words(id: String) -> Array[String]:
	var words: Array[String] = []
	for action: StringName in InputRemapper.KEYBOARD_ACTIONS:
		if InputMap.action_get_events(action).any(func(event: InputEvent) -> bool: return get_id(event) == id):
			words.append(InputRemapper.NAMES[action])
	return words


## Light around something that is chosen or held.
func _paint_light(at: Vector2, radius: float, id: String) -> void:
	if not is_lit(id):
		return
	var beat: float = 0.5 + 0.5 * sin(_time * TAU * BEAT)
	for i: int in 12:
		var way: Vector2 = Vector2.from_angle(TAU * i / 12.0 + _time * 0.4)
		ink.draw_line(at + way * (radius + 9.0), at + way * (radius + 17.0 + 7.0 * beat), GOLD, 5.0)
	ink.draw_circle(at, radius + 7.0, GOLD)


func _get_tag_height(lines: Array[String]) -> float:
	return 52.0 + maxi(lines.size() - 1, 0) * TAG_LINE


## A paper label. `box` is the whole of it, `button` the name on the dark corner, the first line is the largest.
func _paint_tag(box: Rect2, button: String, lines: Array[String], tint: Color, is_hot: bool) -> void:
	var paper: Color = GOLD if is_hot else ComicButton.PAPER
	if lines.is_empty():
		paper = Color(0.62, 0.6, 0.66)
	InkArt.panel(ink, box, paper, 5.0, 5.0)
	var font: Font = ComicButton.get_bold()
	var corner: float = clampf(font.get_string_size(button, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 22.0, 44.0, box.size.x * 0.42)
	ink.draw_colored_polygon(PackedVector2Array([box.position + Vector2(5, 3), box.position + Vector2(corner + 4, 3), Vector2(box.position.x + corner - 5, box.end.y - 3), Vector2(box.position.x - 2, box.end.y - 3)]), tint)
	_write(button, Rect2(box.position.x, box.position.y, corner, minf(box.size.y, 52.0)), 21, Color.WHITE, true)
	var x: float = box.position.x + corner + 9.0
	var room: float = box.end.x - x - 5.0
	_write(lines[0] if not lines.is_empty() else InputPrompts.NOTHING, Rect2(x, box.position.y, room, 52.0), 23, InkArt.INK, false)
	for i: int in range(1, lines.size()):
		_write(lines[i], Rect2(x, box.position.y + 24.0 + i * TAG_LINE - 6.0, room, TAG_LINE), 18, Color(0.32, 0.16, 0.24), false)


## Text in the middle of a box, made smaller until it fits.
func _write(words: String, box: Rect2, font_size: int, color: Color, is_centred: bool) -> void:
	var font: Font = ComicButton.get_bold()
	var wide: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if wide > box.size.x:
		font_size = maxi(int(font_size * box.size.x / wide), 9)
	ink.draw_string(font, Vector2(box.position.x, box.get_center().y + font_size * 0.36), words, HORIZONTAL_ALIGNMENT_CENTER if is_centred else HORIZONTAL_ALIGNMENT_LEFT, box.size.x, font_size, color)


## From a tag to the button it speaks of.
func _paint_leader(points: PackedVector2Array, is_hot: bool) -> void:
	ink.draw_polyline(points, InkArt.INK, 9.0)
	ink.draw_polyline(points, GOLD if is_hot else ComicButton.PAPER, 4.0)
	ink.draw_circle(points[-1], 8.0, InkArt.INK)
	ink.draw_circle(points[-1], 5.0, GOLD if is_hot else ComicButton.PAPER)


## The printer's dots, on the shaded side of a shape.
func _paint_dots(place: Transform2D, from: Vector2, columns: int, rows: int, color: Color) -> void:
	ink.draw_set_transform_matrix(place)
	for row: int in rows:
		for column: int in columns:
			ink.draw_circle(from + Vector2(column * 11.0 + (row % 2) * 5.5, row * 9.5), maxf(4.4 - row * 0.12 - absf(column - columns * 0.5) * 0.26, 0.9), color)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)

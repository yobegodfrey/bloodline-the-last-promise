class_name ComicTitle
extends Control
## A heading whose letters are slammed onto the page one after another, over a torn strip of colour.

const LETTER_TIME: float = 0.15
const BETWEEN: float = 0.022

var words: String = ""
var letters: float = 74.0
var strip: Color = ComicButton.RED
var is_centred: bool = false
var ink: InkBatch = InkBatch.new()

var _age: float = 9.0


func _init() -> void:
	custom_minimum_size.y = 122.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func slam() -> void:
	_age = 0.0
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age > words.length() * BETWEEN + LETTER_TIME * 2.0:
		set_process(false)


func _draw() -> void:
	ink.begin(self)
	paint(ink, words, size, letters, _age, strip, is_centred)
	ink.flush()


static func paint(ink: InkBatch, text: String, room: Vector2, tall: float, age: float, tint: Color, centred: bool) -> void:
	if text.is_empty():
		return
	text = text.to_upper()
	tall = InkLetters.fit(text, tall, room.x - 70.0)
	var width: float = InkLetters.get_width(text, tall)
	var x: float = (room.x - width) * 0.5 if centred else 34.0
	var y: float = (room.y - tall) * 0.5 - 4.0
	var sweep: float = ease(clampf(age / 0.2, 0.0, 1.0), 0.3)
	var right: float = x + (width + 60.0) * sweep
	# The strip has a torn end.
	var tear: PackedVector2Array = [Vector2(x - 26, y + tall * 0.44), Vector2(right, y + tall * 0.3)]
	for i: int in 5:
		tear.append(Vector2(right + (26.0 if i % 2 == 0 else -4.0), y + tall * (0.38 + i * 0.16)))
	tear.append(Vector2(right - 6.0, y + tall * 1.2))
	tear.append(Vector2(x - 40, y + tall * 1.28))
	ink.draw_set_transform(Vector2(7, 8))
	ink.draw_colored_polygon(tear, Color(InkArt.INK, 0.8))
	ink.draw_set_transform(Vector2.ZERO)
	InkArt.shape(ink, tear, tint, 6.0)
	for layer: int in 3:
		var at: float = x
		for i: int in text.length():
			var share: float = clampf((age - i * BETWEEN) / LETTER_TIME, 0.0, 1.0)
			if text[i] != " " and share > 0.0:
				# Falls from the reader's eye onto the paper. Every letter lands a little crooked.
				var odd: float = ((hash(text) + i * 37) % 7 - 3) / 3.0
				var large: float = tall * (1.0 + (1.0 - share) * 1.3) * (1.0 + odd * 0.035)
				var place: Transform2D = InkLetters._place(Vector2(at - (large - tall) * 0.3, y - (large - tall) * 0.5 + odd * tall * 0.03) + (Vector2(tall, tall) * 0.085 if layer == 0 else Vector2.ZERO), large)
				InkLetters.draw_letter(ink, text[i], place * Transform2D(odd * 0.03, Vector2.ZERO), [InkArt.INK, InkArt.INK, ComicButton.PAPER.lerp(ComicButton.GOLD, 0.35)][layer], 0.09 if layer < 2 else 0.0)
			at += InkLetters._get_advance(text[i]) * tall
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)

class_name CreditPanel
extends Control
## One panel of the credits: a coloured page with dots and rays, somebody or something in it, and the names. It can take the
## focus, so that a controller or a keyboard can go through all of them.
##
## data: over (small line above), name (the large lettering), text (lines below), tint, height, letters, and for the picture either
## people [[id, mood], ...] or icon.

const ENTER_TIME: float = 0.32
const FRAME: float = 1.0 / 20.0

var data: Dictionary = {}
var ink: InkBatch = InkBatch.new()

var _age: float = 0.0
var _time: float = 0.0
var _wait: float = 0.0


func _init(new_data: Dictionary) -> void:
	data = new_data
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_PASS
	custom_minimum_size.y = data.get("height", 250.0)
	for wake: Signal in [focus_entered, focus_exited, resized]:
		wake.connect(queue_redraw)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not _is_in_view():
		return
	_time += delta
	_age += delta
	_wait -= delta
	var is_calm: bool = SettingsManager.get_value(&"reduced_effects")
	if _age < ENTER_TIME + 0.1 or _wait <= 0.0 and not is_calm:
		_wait = FRAME
		queue_redraw()


## Slams its letters onto the page again.
func replay() -> void:
	_age = 0.0


func _is_in_view() -> bool:
	var box: Rect2 = get_global_rect()
	return box.end.y > 60.0 and box.position.y < get_viewport_rect().size.y - 40.0


func _draw() -> void:
	ink.keeps_text_on_top = true
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var tint: Color = data.tint
	var share: float = 1.0 if SettingsManager.get_value(&"reduced_effects") else ease(clampf(_age / ENTER_TIME, 0.0, 1.0), 0.3)
	var box: Rect2 = Rect2(Vector2(14, 12), size - Vector2(34, 32))
	for layer: Array in [[Vector2(9, 11), 6.0, Color(InkArt.INK, 0.7)], [Vector2.ZERO, 16.0 if has_focus() else 11.0, ComicButton.GOLD if has_focus() else InkArt.INK], [Vector2.ZERO, 7.0, InkArt.INK], [Vector2.ZERO, 0.0, tint]]:
		ink.draw_colored_polygon(_get_shape(box, layer[1], layer[0]), layer[2])
	var mark: int = ink.get_mark()
	var wide: float = minf(box.size.x * 0.34, box.size.y * 1.25)
	var stage: Vector2 = Vector2(box.position.x + wide * 0.55, box.get_center().y)
	CardArt._rays(ink, stage, box.size.x * 1.1, Color(1.0, 0.96, 0.75, 0.2), _time * 0.05)
	for row: int in 9:
		for column: int in 26 - row:
			ink.draw_circle(box.end - Vector2(column * 21.0 + (row % 2) * 10.5, row * 18.0), maxf(8.5 - (column + row) * 0.32, 0.8), Color(tint.darkened(0.45), 0.5))
	_paint_picture(stage + Vector2((share - 1.0) * 260.0, 0), box.size.y, wide)
	ink.clip_since(mark, Transform2D.IDENTITY, box.grow(-1.0))
	_paint_words(Rect2(box.position.x + wide * 1.12, box.position.y, box.size.x - wide * 1.12 - 34.0, box.size.y), share)


func _paint_picture(at: Vector2, tall: float, wide: float) -> void:
	if data.has("icon"):
		var nod: float = sin(_time * 1.6) * 0.06
		for layer: Array in [[Vector2(8, 10), Color(InkArt.INK, 0.7)], [Vector2.ZERO, ComicButton.PAPER]]:
			MenuIcons.draw(ink, Transform2D(nod, Vector2.ONE * tall * 0.27, 0.0, at + layer[0]), data.icon, layer[1])
		return
	var people: Array = data.people
	var radius: float = tall * (0.36 if people.size() == 1 else 0.21)
	for i: int in people.size():
		var place: Vector2 = at + Vector2((i - (people.size() - 1) * 0.5) * wide * 0.82 / people.size() - wide * 0.08 * float(people.size() > 1), tall * (0.04 + 0.05 * (i % 2)) + sin(_time * 2.2 + i) * 2.5)
		ComicArt._bust(ink, Transform2D.IDENTITY, people[i][0], place, Vector2(radius, radius), people[i][1])
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_words(room: Rect2, share: float) -> void:
	var lines: Array = data.get("text", [])
	var over: float = float(data.get("letters", 56.0)) * 0.46
	var letters: float = InkLetters.fit(data.name, data.get("letters", 56.0), room.size.x)
	var foot: int = 25
	var tall: float = over + 26.0 + letters + (26.0 + lines.size() * foot * 1.36 if not lines.is_empty() else 0.0)
	var y: float = room.get_center().y - tall * 0.5
	var small: float = InkLetters.fit(data.over, over, room.size.x - 40.0)
	var strip: float = InkLetters.get_width(data.over, small) + 44.0
	InkArt.panel(ink, Rect2(room.position.x + 8.0, y - 12.0, strip * share, small + 24.0), ComicButton.PAPER, 8.0, 5.0)
	if share > 0.9:
		InkLetters.draw(ink, data.over, Vector2(room.position.x + 30.0, y), small, InkArt.INK)
	y += over + 30.0
	# The name falls from the reader's eye onto the page.
	var large: float = 1.0 + (1.0 - share) * 0.8
	var centre: Vector2 = Vector2(room.position.x + 8.0 + InkLetters.get_width(data.name, letters) * 0.5, y + letters * 0.5)
	var place: Transform2D = Transform2D(-0.012, Vector2(large, large), 0.0, centre)
	InkLetters.draw_centred(ink, data.name, Vector2.ZERO, letters, Color(data.get("ink", ComicButton.GOLD), share), maxf(letters * 0.09, 4.0), Vector2.ONE * letters * 0.09, InkArt.INK, place)
	y += letters + 24.0
	var font: Font = ComicButton.get_bold()
	for line: String in lines:
		var fitted: int = foot
		var width: float = font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, foot).x
		if width > room.size.x:
			fitted = maxi(int(foot * room.size.x / width), 12)
		ink.draw_string_outline(font, Vector2(room.position.x + 12.0, y + foot), line, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted, 8, InkArt.INK)
		ink.draw_string(font, Vector2(room.position.x + 12.0, y + foot), line, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted, ComicButton.PAPER)
		y += foot * 1.36


func _get_shape(box: Rect2, grow: float, offset: Vector2) -> PackedVector2Array:
	var b: Rect2 = Rect2(box.position + offset, box.size).grow(grow)
	return PackedVector2Array([b.position + Vector2(5, 3), Vector2(b.end.x, b.position.y - 3), b.end - Vector2(6, 2), Vector2(b.position.x - 4, b.end.y + 3)])

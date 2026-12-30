class_name CoverArt
extends MenuBackdrop
## The main menu as the cover of a comic: the name in cut letters, Mabullet on a roof over the city, and two panels with the
## people the story is about.

const NAME_AGE: float = 0.18
## When the last letter lands.
const SLAM_AGE: float = 0.62
const THREAD: Color = Color(0.88, 0.14, 0.16)
## Panels on the right edge: who, mood, colours, words, height of the panel.
const INSETS: Array = [
	[&"nia", &"worried", Color(0.98, 0.72, 0.28), Color(0.95, 0.45, 0.3), "DAD!"],
	[&"don_alessandro", &"angry", Color(0.5, 0.08, 0.16), Color(0.16, 0.05, 0.12), ""],
]

## Shown in the corner box of the cover.
var issue: String = ""

var _far: Control = Control.new()
var _name: Control = Control.new()
var _side: Control = Control.new()
var _thread: Control = Control.new()
var _eyes: Array[Blinker] = [Blinker.new(), Blinker.new()]
var _shown_moods: Array[StringName] = [&"", &""]
var _is_named: bool = false


func _init() -> void:
	super({
		"kind": &"cover", "actor": &"mabullet", "bust": false, "size": 4.0, "side": -1.0, "weapon": &"katana", "mood": &"determined", "top": Color(0.13, 0.1, 0.27), "bottom": Color(0.93, 0.44, 0.3),
		"ray": Color(1.0, 0.82, 0.5, 0.2), "centre": Vector2(0.68, 0.42), "acts": [&"roll_neck", &"touch_wrist", &"shift"],
		"pose": {"leg_f": 0.42, "knee_f": 0.1, "leg_b": -0.42, "knee_b": 0.12, "arm_f": 0.35, "elbow_f": 0.5, "weapon": -0.75, "arm_b": 0.25, "elbow_b": 1.2, "lean": 0.02, "head": 0.02, "drop": 8.0},
	})
	for layer: Array in [[_far, _paint_far, 2], [_side, _paint_side, -1], [_name, _paint_name, -1], [_thread, _paint_thread, -1]]:
		var node: Control = layer[0]
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(node)
		if layer[2] >= 0:
			move_child(node, 1)
		node.draw.connect(func() -> void:
			ink.begin(node)
			layer[1].call()
			ink.flush())


func fit(view: Vector2, safe: Rect2) -> Rect2:
	area = safe
	(_page.material as ShaderMaterial).set_shader_parameter(&"view", view)
	split = safe.position.x + 60.0 + 830.0
	for node: Control in [_far, _still, _panel, _name, _side, _thread]:
		node.queue_redraw()
	return Rect2(safe.position.x + 60.0, safe.position.y + 20.0, 800.0, safe.size.y - 34.0)


## The name is slammed on when the menu appears, not every time a page closes.
func enter() -> void:
	super()
	if _is_named:
		_age = 2.0
	_is_named = true
	_name.queue_redraw()
	_thread.queue_redraw()
	_side.queue_redraw()


func _process(delta: float) -> void:
	var was: float = _age
	super(delta)
	if not is_visible_in_tree():
		return
	if was < SLAM_AGE and _age >= SLAM_AGE:
		AudioManager.play(&"title_slam", -7.0, 0.0)
	if was < 1.6:
		_name.queue_redraw()
		_thread.queue_redraw()
		_side.queue_redraw()
	if not SettingsManager.get_value(&"reduced_effects"):
		_far.position.x = sin(_time * 0.09) * 26.0
		_still.position.x = sin(_time * 0.09) * -9.0
		# The thread under the name never lies quite still.
		if Engine.get_process_frames() % 4 == 0:
			_thread.queue_redraw()
	for i: int in 2:
		_eyes[i].update(delta)
		var mood: StringName = _eyes[i].apply(INSETS[i][1])
		if mood != _shown_moods[i]:
			_shown_moods[i] = mood
			_side.queue_redraw()


func _get_person_place() -> Vector2:
	# Between the buttons and the panels, on the edge of the roof.
	return Vector2(lerpf(split, area.end.x - _get_side_width(), 0.52), size.y - 34.0)


func _get_side_width() -> float:
	return clampf(area.size.x * 0.17, 290.0, 420.0)


func _paint_far() -> void:
	var sun: Vector2 = Vector2(size.x * 0.68, size.y * 0.42)
	for layer: Array in [[1.03, InkArt.INK], [1.0, Color(1.0, 0.83, 0.5)], [0.86, Color(1.0, 0.9, 0.66)]]:
		ink.draw_circle(sun, 340.0 * layer[0], layer[1])
	for i: int in 7:
		var y: float = sun.y + 60.0 + i * 38.0
		var half: float = sqrt(maxf(340.0 * 340.0 - (y - sun.y) * (y - sun.y), 0.0))
		ink.draw_rect(Rect2(sun.x - half, y, half * 2.0, 7.0 + i * 3.0), Color(0.95, 0.5, 0.32))
	_paint_city(ink, Rect2(-60, 0, size.x + 120, size.y), ["#6a3150", 0.46, "#ffc890"], 11)


func _paint_still() -> void:
	_paint_city(ink, Rect2(-40, 0, size.x + 80, size.y), ["#35193c", 0.6, "#ffd180"], 23)
	# The roof he stands on.
	var y: float = size.y - 74.0
	ink.draw_rect(Rect2(-40, y, size.x + 80, 120), InkArt.INK)
	ink.draw_rect(Rect2(-40, y + 8, size.x + 80, 20), Color(0.42, 0.24, 0.36))
	for i: int in int(size.x / 92.0) + 2:
		ink.draw_rect(Rect2(-36 + i * 92.0, y + 34, 84, 26), Color(0.2, 0.12, 0.22))
		ink.draw_rect(Rect2(-82 + i * 92.0, y + 64, 84, 26), Color(0.17, 0.1, 0.19))
	FacadeArt.water_tank(ink, Vector2(split + 40.0, y + 6.0), 1.5)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


## Darkness behind the buttons, torn along its edge.
func _paint_panel() -> void:
	for layer: Array in [[26.0, InkArt.INK], [14.0, ComicButton.RED], [0.0, InkArt.INK]]:
		var points: PackedVector2Array = [Vector2(-520, -10)]
		for i: int in 9:
			points.append(Vector2(split + layer[0] + 24.0 - i * 12.0 + (17.0 if i % 2 == 0 else -13.0), -10.0 + (size.y + 20.0) * i / 8.0))
		points.append(Vector2(-520, size.y + 10))
		ink.draw_colored_polygon(points, Color(layer[1], 1.0 if layer[0] > 0.0 else 0.94))
	for row: int in 10:
		for column: int in 18 - row:
			ink.draw_circle(Vector2(area.position.x + 6.0 + column * 26.0 + (row % 2) * 13.0, size.y - 8.0 - row * 22.0), maxf(10.0 - (column + row) * 0.55, 0.8), Color(0.45, 0.16, 0.3, 0.4))


func _paint_name() -> void:
	var from: Vector2 = area.position + Vector2(52, 34)
	var tall: float = _get_letter_height()
	var word: String = "BLOODLINE"
	var width: float = InkLetters.get_width(word, tall)
	var age: float = _age - NAME_AGE
	for layer: int in 4:
		var x: float = from.x
		for i: int in word.length():
			var share: float = clampf((age - i * 0.035) / 0.17, 0.0, 1.0)
			if share > 0.0:
				var odd: float = [0.0, 1.0, -0.6, 0.5, -1.0, 0.6, -0.3, 0.9, -0.5][i]
				var large: float = tall * (1.0 + (1.0 - share) * 1.5) * (1.0 + odd * 0.03)
				var shift: Vector2 = [Vector2(15, 17), Vector2(8, 9), Vector2.ZERO, Vector2.ZERO][layer]
				var place: Transform2D = InkLetters._place(Vector2(x, from.y + odd * 5.0) - Vector2(large - tall, large - tall) * 0.5 + shift, large)
				InkLetters.draw_letter(ink, word[i], place, [InkArt.INK, ComicButton.RED, InkArt.INK, Color(1.0, 0.8, 0.3)][layer], [0.075, 0.06, 0.06, 0.0][layer])
				if layer == 3:
					# Light on the upper half of the strokes.
					InkLetters.draw_letter(ink, word[i], place * Transform2D(0.0, Vector2(-0.025, -0.03)), Color(1.0, 0.93, 0.66), -0.062)
			x += InkLetters._get_advance(word[i]) * tall
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)
	var banner: float = clampf((age - 0.42) / 0.2, 0.0, 1.0)
	if banner > 0.0:
		var t: float = banner - 1.0
		var pop: float = 1.0 + 2.7 * t * t * t + 1.7 * t * t
		var place: Transform2D = Transform2D(-0.02, Vector2(pop, pop), 0.0, Vector2(from.x + 330.0, from.y + tall + 72.0))
		InkLetters.draw_centred(ink, "THE LAST PROMISE", Vector2.ZERO, 50.0, ComicButton.PAPER, 9.0, Vector2(6, 7), ComicButton.RED, place)


func _get_letter_height() -> float:
	return minf(196.0, 196.0 * (area.size.x - 700.0) / 1220.0)

## Nia's thread runs under the whole name.
func _paint_thread() -> void:
	var from: Vector2 = area.position + Vector2(52, 34)
	var tall: float = _get_letter_height()
	var width: float = InkLetters.get_width("BLOODLINE", tall)
	var age: float = _age - NAME_AGE
	var drawn: float = ease(clampf((age - 0.34) / 0.4, 0.0, 1.0), 0.4)
	var thread: PackedVector2Array = []
	var sway: float = 0.0 if SettingsManager.get_value(&"reduced_effects") else _time
	for i: int in int(34 * drawn) + 1:
		var s: float = i / 33.0
		thread.append(Vector2(from.x - 20.0 + s * (width + 50.0), from.y + tall + 26.0 + sin(s * 9.0 + sway * 1.3) * (7.0 + s * 9.0)))
	if thread.size() > 1:
		# Changes all the time, so it is not worth remembering as a shape.
		for layer: Array in [[17.0, InkArt.INK], [9.0, THREAD]]:
			for i: int in thread.size() - 1:
				ink.draw_line(thread[i], thread[i + 1] + (thread[i + 1] - thread[i]) * 0.12, layer[1], layer[0])


func _paint_side() -> void:
	var width: float = _get_side_width()
	var tall: float = (size.y - 150.0) * 0.5
	for i: int in INSETS.size():
		var spec: Array = INSETS[i]
		var share: float = ease(clampf((_age - 0.12 - i * 0.12) / 0.26, 0.0, 1.0), 0.25)
		var at: Vector2 = Vector2(area.end.x - width - 14.0 + (1.0 - share) * (width + 220.0), 46.0 + i * (tall + 34.0) + 46.0 * float(i == 0))
		var box: Rect2 = Rect2(Vector2.ZERO, Vector2(width, tall - 46.0 * float(i == 0)))
		var place: Transform2D = Transform2D(Vector2(1.0, -0.035 if i == 0 else 0.03), Vector2(-0.06, 1.0), at + Vector2(14, 0))
		ink.draw_set_transform_matrix(place * Transform2D(0.0, Vector2(13, 15)))
		ink.draw_rect(box.grow(10.0), Color(InkArt.INK, 0.6))
		ink.draw_set_transform_matrix(place)
		ink.draw_rect(box.grow(16.0), InkArt.INK)
		ink.draw_rect(box.grow(10.0), ComicButton.PAPER)
		ink.draw_rect(box.grow(4.0), InkArt.INK)
		ink.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(box.size.x, 0), box.size, Vector2(0, box.size.y)]), PackedColorArray([spec[2], spec[2], spec[3], spec[3]]))
		var mark: int = ink.get_mark()
		var middle: Vector2 = Vector2(box.size.x * 0.5, box.size.y * 0.5)
		CardArt._rays(ink, middle, box.size.length(), Color(1, 1, 1, 0.12), 0.1)
		CardArt._dots(ink, box, spec[3])
		CardArt._head(ink, place, spec[0], middle, minf(box.size.y * 0.27, box.size.x * 0.37), _shown_moods[i] if _shown_moods[i] != &"" else spec[1])
		ink.clip_since(mark, place, box)
		if spec[4] != "" and _age > 0.55:
			var t: float = clampf((_age - 0.55) / 0.18, 0.0, 1.0) - 1.0
			var pop: float = 1.0 + 2.7 * t * t * t + 1.7 * t * t
			var words: Transform2D = place * Transform2D(-0.14, Vector2(pop, pop), 0.0, Vector2(26, 44))
			ink.draw_set_transform_matrix(words)
			for layer: Array in [[1.12, InkArt.INK], [1.0, ComicButton.PAPER]]:
				var burst: PackedVector2Array = []
				for k: int in 20:
					burst.append(Vector2.from_angle(TAU * k / 20.0) * Vector2(112, 74) * layer[0] * (1.0 if k % 2 == 0 else 0.76))
				ink.draw_colored_polygon(burst, layer[1])
			InkLetters.draw_centred(ink, spec[4], Vector2.ZERO, 42.0, ComicButton.RED, 0.0, Vector2.ZERO, InkArt.INK, words)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)
	if not issue.is_empty():
		var font: Font = ComicButton.get_bold()
		var wide: float = font.get_string_size(issue, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 44.0
		var tag: Rect2 = Rect2(area.end.x - wide - 26.0, 20.0, wide, 42.0)
		InkArt.panel(ink, tag, Color(1.0, 0.86, 0.45), 6.0, 5.0)
		ink.draw_string(font, tag.position + Vector2(0, 30), issue, HORIZONTAL_ALIGNMENT_CENTER, wide, 24, InkArt.INK)

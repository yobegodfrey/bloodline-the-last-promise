class_name MenuBackdrop
extends Control
## The illustration behind a menu: a printed page of dots and rays, a district, somebody who breathes and blinks, what he or
## she says, and the dark panel that carries the buttons. What to show comes from MenuScreen._get_scene().
##
## Only the person is redrawn while nothing happens, twenty times a second. Everything else is drawn once.

const PAGE: Shader = preload("res://assets/shaders/comic_page.gdshader")
const PANEL: Color = Color(0.105, 0.085, 0.165)
const SLIDE_TIME: float = 0.24
## Milliseconds before a sentence is spoken again.
const SAY_AGAIN: int = 45000
const BUBBLE_DELAY: float = 0.24
## People move twenty times a second, twelve in performance mode, like a hand-drawn film.
const FRAME: float = 1.0 / 20.0
const SLOW_FRAME: float = 1.0 / 12.0
## Room between the edge of the panel and what stands on it.
const INSET: float = 60.0

var scene: Dictionary = {}
var area: Rect2
## Left edge of the panel, half way down.
var split: float = 740.0
var ink: InkBatch = InkBatch.new()

var _page: ColorRect = ColorRect.new()
var _still: Control = Control.new()
var _person: Control = Control.new()
var _panel: Control = Control.new()
var _bubble: Control = Control.new()
## Sentence -> when it may be heard again, in milliseconds. Shared by all menus.
static var _said: Dictionary = {}
var _blinker: Blinker = Blinker.new()
var _age: float = 9.0
var _time: float = 0.0
var _wait: float = 0.0
var _act: StringName = &""
var _act_age: float = 0.0
var _next_act: float = 3.0
var _has_spoken: bool = true


func _init(new_scene: Dictionary = {}) -> void:
	scene = new_scene
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = PAGE
	_page.material = paint
	for layer: Array in [[_page, Callable()], [_still, _paint_still], [_person, _paint_person], [_panel, _paint_panel], [_bubble, _paint_bubble]]:
		var node: Control = layer[0]
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(node)
		if layer[1].is_valid():
			node.draw.connect(func() -> void:
				ink.begin(node)
				layer[1].call()
				ink.flush())


func _ready() -> void:
	_color_page()
	SettingsManager.changed.connect(func(key: StringName) -> void:
		if key == &"reduced_effects":
			_color_page())


func is_wide() -> bool:
	return scene.get("kind", &"page") != &"page"


## Where the buttons may go.
func fit(view: Vector2, safe: Rect2) -> Rect2:
	area = safe
	(_page.material as ShaderMaterial).set_shader_parameter(&"view", view)
	var result: Rect2
	if is_wide():
		var width: float = minf(safe.size.x - 150.0, scene.get("width", 1700.0))
		result = Rect2(safe.get_center().x - width * 0.5, safe.position.y + 34.0, width, safe.size.y - 62.0)
	else:
		# `share` of the width is for the picture, unless the panel would become too narrow.
		split = safe.position.x + minf(safe.size.x - scene.get("panel", 1170.0), safe.size.x * scene.get("share", 0.42))
		result = Rect2(split + INSET, safe.position.y + 26.0, safe.end.x - split - INSET - 34.0, safe.size.y - 40.0)
	for node: Control in [_still, _panel, _bubble]:
		node.queue_redraw()
	return result


## Where a picture of its own may stand beside the panel.
func get_picture_area() -> Rect2:
	return Rect2(area.position, Vector2(split - area.position.x - 60.0, area.size.y))


## Plays the entrance: the panel slides in, then the person speaks.
func enter() -> void:
	_age = 0.0
	_has_spoken = not scene.has("bubble")
	if SettingsManager.get_value(&"reduced_effects"):
		_age = SLIDE_TIME
		_panel.position.x = 0.0
	_bubble.queue_redraw()


## Says what is in the balloon. Whoever flips through the menus hears each sentence once in a while, not every time.
func _speak() -> void:
	var id: String = VoiceBank.get_headline_id(scene.bubble)
	var now: int = Time.get_ticks_msec()
	if VoiceBank.get_line(id).is_empty() or SettingsManager.get_value(&"voice_volume") <= 0.0 or now < int(_said.get(id, 0)):
		AudioManager.play(scene.get("voice", &"bubble"), 0.0, 0.05)
		return
	_said[id] = now + SAY_AGAIN
	AudioManager.say(id)


func say(words: String, mood: StringName = &"") -> void:
	scene.bubble = words
	if mood != &"":
		scene.mood = mood
	_has_spoken = false
	_age = SLIDE_TIME


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	if _age < 2.0:
		_age += delta
		_panel.position.x = (1.0 - ease(clampf(_age / SLIDE_TIME, 0.0, 1.0), 0.28)) * 420.0 * float(not is_wide())
		if _age > BUBBLE_DELAY and scene.get("bubble", "") != "":
			_bubble.queue_redraw()
			if not _has_spoken:
				_has_spoken = true
				_speak()
	if not scene.has("actor"):
		return
	_blinker.update(delta)
	_move_person(delta)
	_wait -= delta
	if _wait <= 0.0:
		_wait = SLOW_FRAME if SettingsManager.get_value(&"performance_mode") else FRAME
		_person.queue_redraw()


## Now and then he does something small.
func _move_person(delta: float) -> void:
	var acts: Array = scene.get("acts", [])
	if acts.is_empty() or SettingsManager.get_value(&"reduced_effects"):
		return
	if _act != &"":
		_act_age += delta
		if _act_age >= IdleArt.TIMES[_act]:
			_act = &""
			_next_act = _time + 4.0 + fmod(_time * 7.0, 4.0)
	elif _time > _next_act:
		_act = acts[int(_time) % acts.size()]
		_act_age = 0.0


func _color_page() -> void:
	var paint: ShaderMaterial = _page.material
	paint.set_shader_parameter(&"top", scene.get("top", Color(0.14, 0.12, 0.28)))
	paint.set_shader_parameter(&"bottom", scene.get("bottom", Color(0.62, 0.27, 0.34)))
	paint.set_shader_parameter(&"ray", scene.get("ray", Color(1.0, 0.75, 0.4, 0.14)))
	paint.set_shader_parameter(&"dots", scene.get("dots", Color(0.05, 0.04, 0.075, 0.34)))
	paint.set_shader_parameter(&"centre", scene.get("centre", Vector2(0.2, 0.55)))
	paint.set_shader_parameter(&"speed", 0.0 if SettingsManager.get_value(&"reduced_effects") else 1.0)
	_page.visible = not scene.get("see_through", false)
	_page.self_modulate.a = 1.0


# --- The parts of the picture. `ink` is ready when they are called.

func _paint_still() -> void:
	if scene.get("see_through", false):
		# The game stands still behind the menu.
		ink.draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.04, 0.09, 0.62))
		for i: int in 9:
			var x: float = size.x * i / 8.0
			ink.draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 40, 0), Vector2(x - 330, size.y), Vector2(x - 420, size.y)]), Color(0.05, 0.04, 0.09, 0.22))
	if scene.has("doodle"):
		_paint_doodle(scene.doodle)
	if scene.has("skyline"):
		_paint_city(ink, Rect2(0, 0, size.x, size.y), scene.skyline, 5)
	if scene.has("spot"):
		var at: Vector2 = _get_person_place()
		for layer: Array in [[1.06, InkArt.INK], [1.0, scene.spot]]:
			ink.draw_circle(at + Vector2(0, -20), 330.0 * layer[0], layer[1])
		for i: int in 5:
			for k: int in 14 - i:
				ink.draw_circle(at + Vector2(-300 + k * 40 + i * 20, 180 + i * 26 - absf(k - 6.5) * 12), 9.0 + i, Color(InkArt.INK, 0.16))


## One of Nia's drawings, pinned to the page.
func _paint_doodle(kind: String) -> void:
	var large: float = minf((split - area.position.x - 60.0) / 900.0, 0.95)
	var place: Transform2D = Transform2D(-0.05, Vector2(large, large), 0.0, Vector2(area.position.x + 40.0 - 170.0 * large, area.position.y + area.size.y * 0.36))
	ink.draw_set_transform_matrix(place * Transform2D(0.0, Vector2(18, 22)))
	var paper: PackedVector2Array = [Vector2(210, 30), Vector2(1010, 10), Vector2(1040, 600), Vector2(180, 612)]
	ink.draw_colored_polygon(paper, Color(InkArt.INK, 0.6))
	ink.draw_set_transform_matrix(place)
	InkArt.shape(ink, paper, Color(0.97, 0.95, 0.88), 9.0)
	ComicArt._doodle(ink, kind)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)

## Roofs in one colour with a few lit windows.
static func _paint_city(canvas: InkBatch, box: Rect2, spec: Array, seed_: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_
	var x: float = box.position.x - 20.0
	var body: Color = Color(spec[0])
	var light: Color = Color(spec[2])
	while x < box.end.x:
		var wide: float = rng.randf_range(0.07, 0.13) * maxf(box.size.y, 260.0)
		var top: float = box.position.y + box.size.y * (float(spec[1]) + rng.randf_range(0.0, 0.2))
		var from: float = maxf(x, box.position.x)
		var to: float = minf(x + wide, box.end.x)
		if to > from:
			canvas.draw_rect(Rect2(from, top, to - from + 1.0, box.end.y - top), body.lightened(rng.randf() * 0.05))
			var unit: float = box.size.y * 0.018
			for i: int in 9:
				var at: Vector2 = Vector2(x + wide * rng.randf_range(0.12, 0.75), top + unit * (2.0 + rng.randi_range(0, 9) * 3.0))
				if at.x > box.position.x and at.x + unit < box.end.x and at.y + unit * 1.4 < box.end.y:
					canvas.draw_rect(Rect2(at, Vector2(unit, unit * 1.4)), Color(light, rng.randf_range(0.35, 0.9)))
		x += wide


func _get_person_place() -> Vector2:
	var at: Vector2 = scene.get("at", Vector2(0.5, 0.56))
	return Vector2(area.position.x + (split - area.position.x) * at.x, area.position.y + area.size.y * at.y)


func _paint_person() -> void:
	if not scene.has("actor"):
		return
	var breath: float = sin(_time * 2.2)
	var at: Vector2 = _get_person_place()
	var mood: StringName = _blinker.apply(scene.get("mood", &"determined"))
	var large: float = scene.get("size", 190.0)
	var side: float = scene.get("side", 1.0)
	var enter_share: float = ease(clampf(_age / 0.3, 0.0, 1.0), 0.3)
	at.x -= (1.0 - enter_share) * 300.0
	if scene.get("bust", true):
		ComicArt._bust(ink, Transform2D.IDENTITY, scene.actor, at + Vector2(0, breath * 3.5), Vector2(large * side, large), mood)
		return
	var look: FigureLook = Cast.get_look(scene.actor)
	var pose: PackedFloat32Array = Pose.make(scene.get("pose", {}))
	pose[Pose.HIP_DROP] += breath * 1.2
	pose[Pose.ARM_F] += breath * 0.025
	pose[Pose.ARM_B] -= breath * 0.03
	pose[Pose.HEAD] += sin(_time * 1.1) * 0.03
	if _act != &"":
		pose = IdleArt.apply(pose, _act, _act_age / IdleArt.TIMES[_act])
	var weapon: StringName = scene.get("weapon", &"")
	if WeaponGrip.is_long(weapon):
		GunPose.carry(pose, look.bulk, weapon, true, breath * 0.6)
	if not _act in PlayerVisual.HANDY_ACTS:
		WeaponGrip.attach(pose, look.bulk, weapon)
	ink.draw_colored_polygon(FigureArt._oval(at, Vector2(58, 13) * large), Color(InkArt.INK, 0.45))
	FigureArt.draw(ink, Transform2D(0.0, Vector2(side * large, large), 0.0, at), look, pose, weapon, 0.0, mood, &"knife" if weapon == &"knives" else &"")


func _paint_panel() -> void:
	if scene.get("kind") == &"plain":
		return
	var tint: Color = scene.get("edge", ComicButton.RED)
	if is_wide():
		var box: Rect2 = area.grow_individual(-24, -76, -24, -18)
		if box.size.x > float(scene.get("width", 1700.0)) + 110.0:
			box = Rect2(area.get_center().x - scene.get("width", 1700.0) * 0.5 - 55.0, box.position.y, scene.get("width", 1700.0) + 110.0, box.size.y)
		for layer: Array in [[18.0, InkArt.INK], [11.0, ComicButton.PAPER], [0.0, InkArt.INK], [-5.0, PANEL]]:
			var b: Rect2 = box.grow(layer[0])
			ink.draw_colored_polygon(PackedVector2Array([b.position + Vector2(8, 6), Vector2(b.end.x - 4, b.position.y - 4), Vector2(b.end.x + 4, b.end.y - 4), Vector2(b.position.x - 6, b.end.y + 2)]), layer[1])
		_paint_corner(Vector2(box.end.x - 14, box.end.y - 14), tint)
		return
	var slant: float = 46.0
	# Reaches beyond the edge, so that nothing opens while it slides.
	var far: float = size.x + 500.0
	for layer: Array in [[-44.0, InkArt.INK], [-36.0, tint], [-22.0, InkArt.INK], [-15.0, ComicButton.PAPER], [-4.0, InkArt.INK], [2.0, PANEL]]:
		var x: float = split + layer[0]
		ink.draw_colored_polygon(PackedVector2Array([Vector2(x + slant, -10), Vector2(far, -10), Vector2(far, size.y + 10), Vector2(x - slant, size.y + 10)]), layer[1])
	_paint_corner(Vector2(size.x - 6, size.y - 6), tint)


func _paint_corner(from: Vector2, tint: Color) -> void:
	for row: int in 9:
		for column: int in 14 - row:
			ink.draw_circle(from - Vector2(column * 24.0 + (row % 2) * 12.0, row * 20.0), maxf(9.0 - (column + row) * 0.62, 0.8), Color(tint, 0.2))


## What the person says, in a balloon near the top of the picture.
func _paint_bubble() -> void:
	var words: String = scene.get("bubble", "")
	if words.is_empty() or is_wide() or _age < BUBBLE_DELAY:
		return
	var t: float = clampf((_age - BUBBLE_DELAY) / 0.2, 0.0, 1.0) - 1.0
	var pop: float = 1.0 + 2.7 * t * t * t + 1.7 * t * t
	if pop <= 0.02:
		return
	var lines: PackedStringArray = words.split("\n")
	var font: Font = ComicButton.get_bold()
	var font_size: int = 33
	var wide: float = 0.0
	for line: String in lines:
		wide = maxf(wide, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	var room: float = split - area.position.x - 150.0
	if wide > room:
		font_size = int(font_size * room / wide)
		wide = room
	var half: Vector2 = Vector2(wide * 0.5 + 44.0, lines.size() * font_size * 0.66 + 26.0)
	var at: Vector2 = Vector2(area.position.x + 48.0 + half.x, area.position.y + 54.0 + half.y)
	var face: Vector2 = _get_person_place() if scene.get("bust", true) else _get_person_place() - Vector2(0, 190.0 * scene.get("size", 1.0))
	var place: Transform2D = Transform2D(-0.03, Vector2(pop, pop), 0.0, at)
	ink.draw_set_transform_matrix(place)
	var way: Vector2 = (face - at).limit_length(half.y + 78.0)
	for layer: Array in [[8.0, InkArt.INK], [0.0, ComicButton.PAPER]]:
		var foot: float = clampf(way.x * 0.35, -half.x * 0.5, half.x * 0.5)
		if layer[0] > 0.0:
			ink.draw_set_transform_matrix(place * Transform2D(0.0, Vector2(9, 10)))
			ink.draw_colored_polygon(_get_cloud(half, layer[0]), Color(InkArt.INK, 0.6))
			ink.draw_set_transform_matrix(place)
		ink.draw_colored_polygon(PackedVector2Array([Vector2(foot - 26.0 - layer[0], half.y * 0.6), way + way.normalized() * layer[0] * 1.8, Vector2(foot + 26.0 + layer[0], half.y * 0.6)]), layer[1])
		ink.draw_colored_polygon(_get_cloud(half, layer[0]), layer[1])
	for i: int in lines.size():
		ink.draw_string(font, Vector2(-half.x, (i - (lines.size() - 1) * 0.5) * font_size * 1.28 + font_size * 0.36), lines[i], HORIZONTAL_ALIGNMENT_CENTER, half.x * 2.0, font_size, InkArt.INK)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _get_cloud(half: Vector2, grow: float) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i: int in 28:
		var way: Vector2 = Vector2.from_angle(TAU * i / 28.0)
		# Between a box and an oval, with a little unrest in the line.
		var round_: float = pow(pow(absf(way.x), 3.0) + pow(absf(way.y), 3.0), -1.0 / 3.0)
		points.append(way * round_ * (half + Vector2(grow, grow)) * (1.0 + 0.012 * sin(i * 2.6)))
	return points

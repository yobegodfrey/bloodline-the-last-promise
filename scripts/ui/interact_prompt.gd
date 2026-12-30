class_name InteractPrompt
extends Node2D
## A comic balloon over something Mabullet can use: a key cap on a burst of colour, the verb in heavy lettering, and a tail
## that points at the thing. It pops in, breathes, answers the press and folds away. In a fight it shrinks to the key.

## What kind of thing it is decides colour and picture. Found by the first word of the verb.
const KINDS: Dictionary = {
	"Read": &"paper", "Look": &"eye", "Listen": &"speech", "Talk": &"speech", "Ask": &"speech", "Answer": &"speech", "Untie": &"hand", "Pick": &"hand",
	"Go": &"door", "Leave": &"door", "Enter": &"door", "Open": &"hand", "Take": &"door", "Board": &"door", "Climb": &"door", "Jump": &"door", "Get": &"door", "Sit": &"heart", "Light": &"heart",
	"Cut": &"bolt", "Shut": &"bolt", "Pull": &"bolt", "Search": &"eye", "Raise": &"bolt", "Sign": &"paper", "Start": &"bolt", "Turn": &"bolt", "Man": &"hand", "Ring": &"speech", "Break": &"hand", "Slip": &"door", "Crawl": &"door", "Follow": &"door", "Cross": &"door", "Send": &"bolt", "Set": &"bolt", "Free": &"hand", "Switch": &"bolt", "Ride": &"door", "Drop": &"door", "Call": &"bolt",
}
const COLORS: Dictionary = {
	&"paper": Color(0.98, 0.93, 0.8), &"eye": Color(0.62, 0.86, 0.88), &"speech": Color(1.0, 1.0, 0.97), &"hand": Color(1.0, 0.82, 0.36), &"door": Color(1.0, 0.72, 0.34),
	&"bolt": Color(1.0, 0.86, 0.24), &"heart": Color(1.0, 0.72, 0.66),
}
const RED: Color = Color(0.74, 0.14, 0.14)
const POP_TIME: float = 0.26
const FOLD_TIME: float = 0.14
const PRESS_TIME: float = 0.34
const GROUP: StringName = &"interact_prompts"
const FONT_SIZE: int = 32
## Above the head of somebody who stands on the ground.
const HEAD_ROOM: float = 302.0
## Enemies this close make it small, so that it never covers a fight.
const FIGHT_RANGE: float = 640.0
const CHECK_TIME: float = 0.25

var verb: String = "Use"
## Small from the start, for things that lie about everywhere.
var is_small: bool = false
var ink: InkBatch = InkBatch.new()

var _is_wanted: bool = false
var _age: float = 0.0
var _open: float = 0.0
var _press: float = -1.0
## A copy that only plays the answer to a press and then removes itself.
var _is_echo: bool = false
var _check: float = 0.0
var _is_quiet: bool = false


func _ready() -> void:
	z_index = 60
	if not _is_echo:
		add_to_group(GROUP)
	hide()


## Shows or folds away. Called every time the choice of the nearest thing changes.
func set_wanted(on: bool) -> void:
	if on == _is_wanted:
		return
	_is_wanted = on
	if on:
		_age = 0.0
		_check = 0.0
		_place()
		show()
		queue_redraw()
		if not _is_echo:
			AudioManager.play(&"prompt_in", 0.0, 0.1)


func is_wanted() -> bool:
	return _is_wanted


## Where it can be tapped on a touch screen, a little larger than the picture.
func get_screen_rect() -> Rect2:
	var size: Vector2 = Vector2(_get_width(), 92.0) + Vector2(28.0, 28.0)
	return Rect2(get_global_transform_with_canvas().origin - size * 0.5, size)


## Leaves a copy behind that shows the key going down, since the thing itself may disappear at once.
func answer_press() -> void:
	var item: Node2D = get_parent()
	if not visible or item == null or item.get_parent() == null:
		return
	var echo: InteractPrompt = InteractPrompt.new()
	echo.verb = verb
	echo.is_small = is_small
	echo._is_quiet = _is_quiet
	echo._is_echo = true
	echo._open = 1.0
	echo._press = 0.0
	echo._age = 1.0
	echo.process_mode = Node.PROCESS_MODE_ALWAYS
	item.get_parent().add_child(echo)
	echo.global_position = global_position
	echo.show()
	AudioManager.play(&"prompt_press", 0.0, 0.05)
	_open = 0.0
	_age = -PRESS_TIME


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	if _press >= 0.0:
		_press += delta
		if _press >= PRESS_TIME:
			queue_free()
	elif _is_wanted:
		_open = minf(_open + delta / POP_TIME, 1.0) if _age > 0.0 else 0.0
		_check -= delta
		if _check <= 0.0:
			_check = CHECK_TIME
			_is_quiet = _is_fight_near()
		_place()
	else:
		_open = maxf(_open - delta / FOLD_TIME, 0.0)
		if _open <= 0.0:
			hide()
	queue_redraw()


func _is_fight_near() -> bool:
	for box: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		if box.team == Hurtbox.Team.ENEMY and not box.health.is_dead() and absf(box.global_position.x - global_position.x) < FIGHT_RANGE:
			return true
	return false


## Over the thing, but never across Mabullet's face and never outside the picture.
func _place() -> void:
	var item: Node2D = get_parent()
	if _is_echo or item == null:
		return
	var y: float = minf(item.global_position.y - 128.0, Ledge.PLANE_Y - HEAD_ROOM)
	var x: float = item.global_position.x
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera != null:
		var half: float = get_viewport_rect().size.x * 0.5 - _get_width() * 0.5 - 24.0
		x = clampf(x, camera.global_position.x - half, camera.global_position.x + half)
	global_position = Vector2(x, y)


func _get_kind() -> StringName:
	return KINDS.get(verb.get_slice(" ", 0), &"hand")


func _get_key() -> String:
	var button: String = InputPrompts.for_action(&"interact")
	return button if not button.is_empty() else "TAP"


func _get_key_width() -> float:
	return maxf(ThemeDB.fallback_font.get_string_size(_get_key(), HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 30.0, 58.0)


func _get_width() -> float:
	if _is_quiet:
		return _get_key_width() + 40.0
	return _get_key_width() + InkArt.get_title_font().get_string_size(verb, HORIZONTAL_ALIGNMENT_LEFT, -1, _get_font_size()).x + (76.0 if is_small else 128.0)


func _get_font_size() -> int:
	return 24 if is_small else FONT_SIZE


func _draw() -> void:
	ink.keeps_text_on_top = true
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var calm: bool = SettingsManager.get_value(&"reduced_effects")
	# Overshoots a little on the way in, like something slapped onto the page.
	var size: float = _open
	if _is_wanted or _is_echo:
		var t: float = _open - 1.0
		size = 1.0 + 2.7 * t * t * t + 1.7 * t * t
	var alpha: float = clampf(_open * 2.0, 0.0, 1.0)
	if _press >= 0.0:
		var share: float = _press / PRESS_TIME
		size *= 1.0 + 0.16 * sin(minf(share * 2.0, 1.0) * PI)
		alpha *= 1.0 - smoothstep(0.55, 1.0, share)
	if size <= 0.02 or alpha <= 0.02:
		return
	var bob: float = 0.0
	var tilt: float = 0.0
	if not calm and _press < 0.0:
		bob = sin(_age * 3.4) * 5.0
		size *= 1.0 + 0.018 * sin(_age * 6.8)
		tilt = -0.035 + sin(_age * 1.7) * 0.012 + (1.0 - _open) * -0.3
	if _is_quiet:
		size *= 0.8
		alpha *= 0.85
	var place: Transform2D = Transform2D(tilt, Vector2(size, size), 0.0, Vector2(0.0, bob))
	ink.draw_set_transform_matrix(place)
	if _is_quiet:
		_paint_burst(Vector2.ZERO, 46.0, alpha)
		_paint_key(Vector2(-_get_key_width() * 0.5, -30.0), alpha)
	else:
		_paint_balloon(place, alpha)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


func _paint_balloon(place: Transform2D, alpha: float) -> void:
	var tint: Color = COLORS[_get_kind()]
	var half: Vector2 = Vector2(_get_width() * 0.5, 30.0 if is_small else 42.0)
	var shape: PackedVector2Array = _get_outline(half)
	var tail: PackedVector2Array = _get_tail(half)
	# Shadow, ink, paper.
	ink.draw_set_transform_matrix(place * Transform2D(0.0, Vector2(8, 10)))
	ink.draw_colored_polygon(shape, Color(InkArt.INK, 0.6 * alpha))
	ink.draw_set_transform_matrix(place)
	SceneryLife._add_triangle(ink, tail[0] + Vector2(-7, 0), tail[1] + (tail[1] - (tail[0] + tail[2]) * 0.5).normalized() * 11.0, tail[2] + Vector2(7, 0), Color(InkArt.INK, alpha))
	ink.draw_colored_polygon(shape, Color(InkArt.INK, alpha))
	var inner: PackedVector2Array = _get_outline(half - Vector2(6.0, 6.0))
	var paper: Color = Color(tint.lerp(Color.WHITE, 0.75 if _press >= 0.0 and _press < 0.1 else 0.0), alpha)
	ink.draw_colored_polygon(inner, paper)
	SceneryLife._add_triangle(ink, tail[0] + Vector2(1, -8), tail[1], tail[2] + Vector2(-1, -8), paper)
	# Halftone that thins out toward the middle, and a red edge like the header of a note.
	var mark: int = ink.get_mark()
	for i: int in 24:
		var column: int = i % 8
		ink.draw_circle(Vector2(half.x - 14 - column * 15, half.y - 11 - int(i / 8.0) * 15 - (column % 2) * 7), 5.4 - column * 0.62, Color(tint.darkened(0.42), 0.55 * alpha))
	ink.draw_rect(Rect2(-half.x, half.y - 15, half.x * 2.0, 6), Color(RED, 0.9 * alpha))
	ink.clip_since(mark, place, Rect2(-half + Vector2(13, 8), half * 2.0 - Vector2(26, 16)))
	var key_x: float = -half.x + (14.0 if is_small else 28.0)
	var width: float = _get_key_width()
	if not is_small:
		_paint_burst(Vector2(key_x + width * 0.5, -4.0), 56.0, alpha)
	_paint_key(Vector2(key_x, -32.0 if not is_small else -29.0), alpha)
	var font: Font = InkArt.get_title_font()
	var font_size: int = _get_font_size()
	var at: Vector2 = Vector2(key_x + width + (14.0 if is_small else 26.0), font_size * 0.32)
	ink.draw_string_outline(font, at + Vector2(2.5, 3), verb, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color(1, 1, 1, 0.7 * alpha))
	ink.draw_string(font, at, verb, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(InkArt.INK, alpha))
	if not is_small:
		_paint_icon(Vector2(half.x - 34.0, -2.0), _get_kind(), alpha)


## A hand-drawn box: straight sides, uneven corners.
func _get_outline(half: Vector2) -> PackedVector2Array:
	var points: PackedVector2Array = [
		Vector2(-half.x + 14, -half.y), Vector2(-half.x * 0.2, -half.y - 4), Vector2(half.x - 6, -half.y + 2), Vector2(half.x + 5, -half.y + 12), Vector2(half.x + 1, 0),
		Vector2(half.x - 4, half.y - 8), Vector2(half.x - 16, half.y), Vector2(half.x * 0.1, half.y + 3), Vector2(-half.x + 9, half.y - 2), Vector2(-half.x - 5, half.y - 13), Vector2(-half.x, 0), Vector2(-half.x - 2, -half.y + 11),
	]
	return points


## From the lower edge toward the thing itself.
func _get_tail(half: Vector2) -> PackedVector2Array:
	var aim: Vector2 = Vector2(0, 120)
	if not _is_echo and get_parent() is Node2D:
		aim = (get_parent() as Node2D).global_position - global_position
	var foot: float = clampf(aim.x * 0.4, -half.x + 60.0, half.x - 60.0)
	var base: Vector2 = Vector2(foot, half.y - 3.0)
	return PackedVector2Array([base + Vector2(-17, 0), base + (aim - base).limit_length(38.0 if not is_small else 24.0), base + Vector2(17, 0)])


## Spikes behind the key. Pressing throws them outward.
func _paint_burst(at: Vector2, radius: float, alpha: float) -> void:
	var push: float = 0.0 if _press < 0.0 else _press / PRESS_TIME
	var points: PackedVector2Array = []
	for i: int in 18:
		points.append(Vector2.from_angle(TAU * i / 18.0) * radius * (1.0 if i % 2 == 0 else 0.68))
	var place: Transform2D = ink._place
	ink.draw_set_transform_matrix(place * Transform2D(0.1, Vector2.ONE * (1.12 + push * 0.5), 0.0, at))
	ink.draw_colored_polygon(points, Color(InkArt.INK, alpha))
	ink.draw_set_transform_matrix(place * Transform2D(0.1, Vector2.ONE * (1.0 + push * 0.5), 0.0, at))
	ink.draw_colored_polygon(points, Color(RED.lerp(Color(1.0, 0.7, 0.2), push), alpha))
	ink.draw_set_transform_matrix(place)
	if push > 0.0:
		for i: int in 9:
			var way: Vector2 = Vector2.from_angle(TAU * i / 9.0 + 0.2)
			ink.draw_line(at + way * radius * (1.1 + push), at + way * radius * (1.35 + push * 1.6), Color(1.0, 0.95, 0.7, alpha * (1.0 - push)), 7.0)


## A key as it stands on a keyboard: sides, a hollow top, light from above. Round for pads and the touch screen.
func _paint_key(at: Vector2, alpha: float) -> void:
	var size: Vector2 = Vector2(_get_key_width(), 50.0)
	# It goes down when pressed, and dips by itself now and then to show what to do.
	var dip: float = 0.0
	if _press >= 0.0:
		dip = 9.0 * (1.0 - smoothstep(0.35, 0.8, _press / PRESS_TIME))
	elif not SettingsManager.get_value(&"reduced_effects"):
		dip = 6.0 * maxf(sin(fmod(_age, 1.5) * PI / 0.32), 0.0) * float(fmod(_age, 1.5) < 0.32)
	var top: Rect2 = Rect2(at + Vector2(0, dip), size)
	var is_keyboard: bool = InputManager.device_kind == InputManager.DeviceKind.KEYBOARD
	var face: Color = Color(0.94, 0.92, 0.86)
	var word: Color = InkArt.INK
	if not is_keyboard:
		face = PromptArt.PAD_COLORS.get(_get_key(), Color(0.24, 0.3, 0.44))
		word = Color.WHITE
	if is_keyboard:
		ink.draw_rect(Rect2(at + Vector2(-5, 2), size + Vector2(10, 16)), Color(InkArt.INK, alpha))
		ink.draw_rect(Rect2(at + Vector2(0, 12), size + Vector2(0, 1)), Color(face.darkened(0.45), alpha))
		ink.draw_rect(top.grow(5.0), Color(InkArt.INK, alpha))
		ink.draw_rect(top, Color(face.darkened(0.12), alpha))
		ink.draw_rect(Rect2(top.position + Vector2(6, 3), top.size - Vector2(12, 11)), Color(face, alpha))
		ink.draw_rect(Rect2(top.position + Vector2(8, 5), Vector2(top.size.x - 16, 4)), Color(1, 1, 1, 0.9 * alpha))
	else:
		var radius: float = 27.0
		for step: Array in [[radius + 5.0, InkArt.INK, 7.0], [radius, face.darkened(0.4), 7.0], [radius, face, dip]]:
			for x: float in [top.position.x + radius, maxf(top.end.x - radius, top.position.x + radius)]:
				ink.draw_circle(Vector2(x, at.y + 25.0 + step[2]), step[0], Color(step[1], alpha))
			if top.size.x > radius * 2.0:
				ink.draw_rect(Rect2(top.position.x + radius, at.y + 25.0 + step[2] - step[0], top.size.x - radius * 2.0, step[0] * 2.0), Color(step[1], alpha))
	ink.draw_string(ThemeDB.fallback_font, Vector2(top.position.x, top.position.y + 35.0), _get_key(), HORIZONTAL_ALIGNMENT_CENTER, top.size.x, 32 if _get_key().length() < 3 else 24, Color(word, alpha))


## A small picture of what will happen.
func _paint_icon(at: Vector2, kind: StringName, alpha: float) -> void:
	var ink_color: Color = Color(InkArt.INK, 0.85 * alpha)
	match kind:
		&"paper":
			for i: int in 3:
				ink.draw_line(at + Vector2(-13, -11 + i * 10), at + Vector2(13 - i * 5, -11 + i * 10), ink_color, 5.0)
		&"eye":
			ink.draw_polyline(PackedVector2Array([at + Vector2(-17, 0), at + Vector2(-7, -10), at + Vector2(7, -10), at + Vector2(17, 0), at + Vector2(7, 10), at + Vector2(-7, 10), at + Vector2(-17, 0)]), ink_color, 4.0)
			ink.draw_circle(at, 6.0, ink_color)
		&"speech":
			for i: int in 3:
				ink.draw_circle(at + Vector2(-12 + i * 12, 0), 4.6, ink_color)
		&"door":
			ink.draw_line(at + Vector2(-15, 0), at + Vector2(9, 0), ink_color, 6.0)
			ink.draw_colored_polygon(PackedVector2Array([at + Vector2(4, -12), at + Vector2(18, 0), at + Vector2(4, 12)]), ink_color)
		&"bolt":
			ink.draw_colored_polygon(PackedVector2Array([at + Vector2(4, -18), at + Vector2(-11, 3), at + Vector2(-1, 3), at + Vector2(-5, 18), at + Vector2(11, -4), at + Vector2(1, -4)]), ink_color)
		&"heart":
			ink.draw_colored_polygon(PackedVector2Array([at + Vector2(0, 14), at + Vector2(-15, -1), at + Vector2(-10, -12), at + Vector2(0, -5), at + Vector2(10, -12), at + Vector2(15, -1)]), Color(RED, alpha))
		_:
			ink.draw_circle(at + Vector2(0, 4), 9.0, ink_color)
			for i: int in 4:
				ink.draw_line(at + Vector2(-7 + i * 5, 2), at + Vector2(-9 + i * 6, -14 + absf(i - 1.5) * 3), ink_color, 4.6)

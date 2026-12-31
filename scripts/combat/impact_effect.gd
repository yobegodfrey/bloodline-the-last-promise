class_name ImpactEffect
extends Node2D
## What a blow looks like where it lands. Every weapon and kind of hit has its own shape.
## Finished effects wait, hidden, to be used again.

enum Style { SLASH, CHOP, STAB, BULLET, BLAST, GUARD, EVADE, DUST, STRIKE, GRAZE, CUT, HACK }

const LIFETIMES: Dictionary = {
	Style.SLASH: 0.2, Style.CHOP: 0.28, Style.STAB: 0.16, Style.BULLET: 0.16, Style.BLAST: 0.6, Style.GUARD: 0.2, Style.EVADE: 0.3,
	Style.DUST: 0.42, Style.STRIKE: 0.18, Style.GRAZE: 0.26, Style.CUT: 0.24, Style.HACK: 0.34,
}
const WEAPON_STYLES: Dictionary = {&"katana": Style.SLASH, &"axe": Style.CHOP, &"knives": Style.STAB}
const WORDS: Dictionary = {
	Style.STRIKE: ["POW!", "WHAM!", "BAM!", "THOK!"],
	Style.SLASH: ["SHING!", "SLASH!"], Style.CHOP: ["KRAK!", "WHUMP!"], Style.STAB: ["SNIKT!", "THWIP!"], Style.BLAST: ["BOOM!", "KA-BOOM!"], Style.CUT: ["SHIIING!", "SLICE!", "SWISH!"], Style.HACK: ["CHOP!", "KRUNCH!", "THUNK!"],
}

var ink: InkBatch = InkBatch.new()

var style: Style = Style.STRIKE
var color: Color = Color.WHITE
var radius: float = 50.0
## Direction of the blow, in radians.
var angle: float = 0.0
## A comic word beside the blow, or empty.
var word: String = ""

var _time: float = 0.0
var _seed: int = randi() % 1000

## Milliseconds between two words, so that they never cover each other.
const WORD_PAUSE: int = 420
static var _next_word: int = 0

## Hidden effects ready for use. They stay under their parent and leave with it.
static var _idle: Array[ImpactEffect] = []


static func spawn(
	parent: Node, at: Vector2, new_style: Style, new_color: Color, new_radius: float, new_angle: float = 0.0, with_word: bool = false
) -> ImpactEffect:
	var effect: ImpactEffect = _take(parent)
	effect.style = new_style
	effect.color = new_color
	effect.radius = new_radius
	effect.angle = new_angle
	effect.word = ""
	effect._time = 0.0
	effect._seed = randi() % 1000
	var now: int = Time.get_ticks_msec()
	if with_word and WORDS.has(new_style) and now >= _next_word and not SettingsManager.get_value(&"reduced_effects"):
		_next_word = now + WORD_PAUSE
		effect.word = WORDS[new_style].pick_random()
	effect.z_index = 0 if new_style == Style.DUST else 50
	effect.global_position = at
	effect.show()
	effect.set_process(true)
	return effect


static func _take(parent: Node) -> ImpactEffect:
	_idle = _idle.filter(func(item: Variant) -> bool: return is_instance_valid(item) and not item.is_queued_for_deletion())
	for i: int in _idle.size():
		if _idle[i].get_parent() == parent:
			return _idle.pop_at(i)
	var effect: ImpactEffect = ImpactEffect.new()
	parent.add_child(effect)
	return effect


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time >= _get_lifetime():
		hide()
		set_process(false)
		_idle.append(self)


func _get_lifetime() -> float:
	return maxf(LIFETIMES[style], 0.5 if not word.is_empty() else 0.0)


func _draw() -> void:
	ink.begin(self)
	_paint(clampf(_time / LIFETIMES[style], 0.0, 1.0))
	if not word.is_empty():
		_draw_word()
	ink.flush()


func _paint(progress: float) -> void:
	var fade: float = 1.0 - progress
	match style:
		Style.SLASH:
			_cut(angle - 0.5, radius * 2.6, 13.0 * fade, color)
			_cut(angle - 0.5, radius * 2.1, 6.0 * fade, Color.WHITE)
			_sparks(5, progress, 1.7, Color(1.0, 0.95, 0.8, fade))
		Style.CHOP:
			_star(9, radius * (0.7 + progress * 0.8), 0.45, Color(InkArt.INK, fade))
			_star(9, radius * (0.6 + progress * 0.7), 0.45, Color(color, fade))
			_star(9, radius * (0.35 + progress * 0.4), 0.5, Color(1.0, 0.95, 0.7, fade))
			_chips(8, progress, Color(0.35, 0.3, 0.32, fade))
		Style.CUT:
			# One line right through him, thin as the edge. It is there at once and closes from its tail.
			var along: Vector2 = Vector2.from_angle(angle)
			var tail: Vector2 = along * radius * 2.3 * lerpf(-1.0, 0.7, progress)
			var tip: Vector2 = along * radius * 2.6
			var side: Vector2 = along.orthogonal() * (9.0 * fade + 1.0)
			ink.draw_colored_polygon(PackedVector2Array([tail, side * 1.9, tip, -side * 1.9]), Color(InkArt.INK, minf(fade * 1.6, 1.0)))
			ink.draw_colored_polygon(PackedVector2Array([tail, side, tip, -side]), Color(1.0, 1.0, 1.0, minf(fade * 2.0, 1.0)))
			_sparks(4, progress, 2.4, Color(0.85, 0.95, 1.0, fade))
		Style.HACK:
			# A wedge driven in, cracks running away from it, and splinters.
			_star(11, radius * (0.8 + progress * 0.7), 0.5, Color(InkArt.INK, fade))
			_star(11, radius * (0.68 + progress * 0.6), 0.5, Color(0.8, 0.08, 0.08, fade))
			_star(7, radius * (0.4 + progress * 0.3), 0.45, Color(1.0, 0.93, 0.75, fade))
			for i: int in 5:
				var crack: Vector2 = Vector2.from_angle(angle + (i - 2) * 0.42)
				var bend: Vector2 = crack.orthogonal() * radius * 0.12 * (1.0 if i % 2 == 0 else -1.0)
				var far: float = radius * (1.2 + progress * 0.9)
				ink.draw_line(crack * radius * 0.6, crack * far * 0.8 + bend, Color(InkArt.INK, fade), 9.0 * fade + 1.0)
				ink.draw_line(crack * far * 0.8 + bend, crack * far * 1.15, Color(InkArt.INK, fade), 5.0 * fade + 1.0)
			_chips(10, progress, Color(0.5, 0.05, 0.07, fade))
		Style.STAB:
			_cut(angle + 0.35, radius * 1.7, 9.0 * fade, color)
			_cut(angle - 0.35, radius * 1.7, 9.0 * fade, color)
			_sparks(3, progress, 1.3, Color(1, 1, 1, fade))
		Style.BULLET:
			_star(6, radius * (0.5 + progress * 0.7), 0.35, Color(color, fade))
			_sparks(6, progress, 2.2, Color(1.0, 0.8, 0.35, fade))
		Style.BLAST:
			_blast(progress)
		Style.GUARD:
			ink.draw_arc(Vector2.ZERO, radius * (0.6 + progress), angle - 1.2, angle + 1.2, 14, Color(color, fade), 10.0 * fade + 1.0)
			_sparks(6, progress, 1.9, Color(0.85, 0.93, 1.0, fade))
		Style.EVADE:
			for i: int in 2:
				ink.draw_arc(Vector2.ZERO, radius * (0.35 + progress * (0.8 + i * 0.4)), 0.0, TAU, 28, Color(color, fade * 0.8), 7.0 * fade + 1.0)
			_star(4, radius * 0.7 * fade, 0.16, Color(1, 1, 1, fade))
		Style.DUST:
			for i: int in 5:
				var side: float = (i - 2) / 2.0
				ink.draw_circle(Vector2(side * radius * (0.4 + progress), -radius * 0.25 * progress * (1.0 + (i * 37 % 10) * 0.1)), radius * (0.16 + 0.2 * progress), Color(color, 0.42 * fade))
		Style.GRAZE:
			# Torn air along the way of a bullet.
			for i: int in 3:
				var y: float = (i - 1) * 13.0 * (1.0 + progress)
				var way: float = cos(angle)
				ink.draw_line(Vector2(-radius * 1.3 * way, y), Vector2(radius * (0.6 + progress * 1.8) * way, y * 0.5), Color(color, fade * 0.85), (6.0 - absf(i - 1) * 2.5) * fade + 0.5)
		_:
			_star(8, radius * (0.5 + progress * 0.7), 0.4, Color(color, 1.0 - progress * 0.8))


func _blast(progress: float) -> void:
	var fade: float = 1.0 - progress
	for i: int in 7:
		var at: Vector2 = Vector2.from_angle(i * 0.9 + _seed) * radius * (0.35 + progress * 0.95) + Vector2(0, -radius * progress * 0.5)
		ink.draw_circle(at, radius * (0.42 + 0.25 * progress), Color(0.16, 0.13, 0.17, 0.75 * fade))
	if progress < 0.55:
		var hot: float = 1.0 - progress / 0.55
		_star(11, radius * (0.9 + progress), 0.62, Color(0.95, 0.32, 0.08, hot))
		_star(11, radius * (0.65 + progress), 0.6, Color(1.0, 0.7, 0.2, hot))
		_star(9, radius * 0.5, 0.6, Color(1.0, 0.97, 0.8, hot))
	ink.draw_arc(Vector2.ZERO, radius * (0.6 + progress * 1.7), 0.0, TAU, 36, Color(1.0, 0.85, 0.6, fade * 0.7), 9.0 * fade + 1.0)
	_chips(12, progress, Color(0.25, 0.2, 0.2, fade))


## A thin lens along a direction, like a cut seen for an instant.
func _cut(way: float, length: float, width: float, tint: Color) -> void:
	var along: Vector2 = Vector2.from_angle(way) * length * 0.5
	var side: Vector2 = along.normalized().orthogonal() * width
	ink.draw_colored_polygon(PackedVector2Array([-along, side, along, -side]), tint)


func _star(points: int, size: float, depth: float, tint: Color) -> void:
	var shape: PackedVector2Array = []
	for i: int in points * 2:
		shape.append(Vector2.from_angle(TAU * i / (points * 2.0) + _seed) * size * (1.0 if i % 2 == 0 else depth))
	ink.draw_colored_polygon(shape, tint)


func _sparks(count: int, progress: float, distance: float, tint: Color) -> void:
	for i: int in count:
		var way: Vector2 = Vector2.from_angle(angle + (fmod(i * 0.618 + _seed * 0.1, 1.0) - 0.5) * 2.4)
		var far: float = radius * distance * (0.4 + progress)
		ink.draw_line(way * far * 0.72, way * far, tint, 5.0 * (1.0 - progress) + 1.0)


func _chips(count: int, progress: float, tint: Color) -> void:
	if SettingsManager.get_value(&"reduced_effects"):
		return
	for i: int in count:
		var way: Vector2 = Vector2.from_angle(TAU * fmod(i * 0.618 + _seed * 0.1, 1.0))
		var at: Vector2 = way * radius * (0.5 + progress * 1.6) + Vector2(0, radius * 1.6 * progress * progress)
		ink.draw_set_transform(at, progress * 9.0 + i, Vector2.ONE)
		ink.draw_rect(Rect2(-5, -4, 10, 8), tint)
	ink.draw_set_transform(Vector2.ZERO)


func _draw_word() -> void:
	var share: float = clampf(_time / _get_lifetime(), 0.0, 1.0)
	var pop: float = minf(share * 7.0, 1.0)
	var tint: Color = Color(1.0, 0.86, 0.25) if style != Style.BLAST else Color(1.0, 0.5, 0.2)
	ink.draw_set_transform(Vector2(cos(angle) * 30.0, -radius - 58.0 - share * 26.0), -0.12, Vector2.ONE * (1.35 - 0.35 * pop))
	InkArt.text(ink, Vector2.ZERO, word, 58, Color(tint, minf((1.0 - share) * 3.0, 1.0)), 16, 500.0)
	ink.draw_set_transform(Vector2.ZERO)

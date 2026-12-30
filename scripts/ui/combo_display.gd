class_name ComboDisplay
extends RefCounted
## The hit counter in the corner of the view. It grows louder with every tier, shows how much time is left, names what
## joined the string, and says how it ended.

const COLORS: Array[Color] = [Color(1.0, 0.95, 0.85), Color(1.0, 0.78, 0.25), Color(1.0, 0.52, 0.16), Color(1.0, 0.24, 0.16), Color(1.0, 0.9, 0.45)]
const SPLASHES: Array[Color] = [Color(0.14, 0.12, 0.19), Color(0.36, 0.14, 0.08), Color(0.5, 0.12, 0.06), Color(0.32, 0.02, 0.05), Color(0.62, 0.1, 0.04)]
const BAR: float = 230.0
const END_TIME: float = 0.95
const TAG_TIME: float = 0.9
## Strings shorter than this end without a word.
const WORTH_SAYING: int = 5

var combo: ComboCounter

var _time: float = 0.0
var _pop: float = 0.0
var _burst: float = 0.0
var _ending: float = 0.0
var _ended_at: int = 0
var _ended_tier: int = 0
var _broken: bool = false
var _tag: String = ""
var _tag_left: float = 0.0
## Set while the last blow was one used too often.
var _stale_left: float = 0.0


func _init(new_combo: ComboCounter) -> void:
	combo = new_combo
	combo.changed.connect(func(count: int) -> void: _pop = 1.0 if count > 0 else 0.0)
	combo.tier_reached.connect(func(_tier: int) -> void: _burst = 1.0)
	combo.milestone_reached.connect(func(_count: int) -> void: _burst = 1.0)
	combo.tagged.connect(func(label: String) -> void:
		_tag = label
		_tag_left = TAG_TIME)
	combo.stale.connect(func() -> void: _stale_left = TAG_TIME)
	combo.ended.connect(_on_ended)


func update(delta: float) -> void:
	_time += delta
	_pop = maxf(_pop - delta * 6.0, 0.0)
	_burst = maxf(_burst - delta * 1.8, 0.0)
	_ending = maxf(_ending - delta, 0.0)
	_tag_left = maxf(_tag_left - delta, 0.0)
	_stale_left = maxf(_stale_left - delta, 0.0)


func is_ending() -> bool:
	return _ending > 0.0


## `place` puts the display on the screen. Its corner is the top left of the number.
func paint(ink: InkBatch, place: Transform2D) -> void:
	if combo.count >= 2:
		_paint_running(ink, place)
	elif _ending > 0.0:
		_paint_ending(ink, place)
	ink.draw_set_transform_matrix(place)


func _paint_running(ink: InkBatch, place: Transform2D) -> void:
	var tier: int = combo.get_tier()
	var calm: bool = SettingsManager.get_value(&"reduced_effects")
	var tremble: Vector2 = Vector2.ZERO
	if tier >= 2 and not calm:
		tremble = Vector2(sin(_time * 47.0), cos(_time * 39.0)) * (tier - 1) * 1.3
	var middle: Vector2 = Vector2(96, 52) + tremble
	ink.draw_set_transform_matrix(place * Transform2D(-0.07, middle))
	_paint_splash(ink, tier, calm)
	var size: int = int((78.0 + tier * 9.0) * (1.0 + 0.35 * _pop))
	_write(ink, Vector2(-70, size * 0.34), str(combo.count), size, COLORS[tier].lerp(Color.WHITE, _pop * 0.6))
	var width: float = InkArt.get_title_font().get_string_size(str(combo.count), HORIZONTAL_ALIGNMENT_LEFT, -1, 78 + tier * 9).x
	_write(ink, Vector2(-56 + width, 24), "HITS", 36, Color.WHITE)
	if tier > 0:
		_write(ink, Vector2(-66, 74), ComboCounter.NAMES[tier], 36, COLORS[tier])
	# The time that is left. It blinks before it runs out.
	var share: float = combo.get_time_share()
	var bar: Vector2 = Vector2(-70, 86 if tier > 0 else 52)
	ink.draw_rect(Rect2(bar - Vector2(4, 4), Vector2(BAR + 8, 17)), InkArt.INK)
	var urgent: bool = share < 0.3 and fmod(_time, 0.2) < 0.1
	ink.draw_rect(Rect2(bar, Vector2(BAR * share, 9)), Color.WHITE if urgent else COLORS[tier])
	if _tag_left > 0.0:
		var age: float = 1.0 - _tag_left / TAG_TIME
		_write(ink, Vector2(-66 + ease(minf(age * 5.0, 1.0), 0.3) * 24.0, bar.y + 54), "+ " + _tag, 34, Color(0.5, 0.92, 1.0, minf(_tag_left * 4.0, 1.0)))

	elif _stale_left > 0.0:
		_write(ink, Vector2(-66, bar.y + 50), "SAME MOVE: WEAKER", 25, Color(0.78, 0.76, 0.74, minf(_stale_left * 3.0, 1.0)))


## A blot of ink behind the number. Higher tiers turn it into a star that beats.
func _paint_splash(ink: InkBatch, tier: int, calm: bool) -> void:
	if tier == 0:
		return
	var beat: float = 1.0 + (0.0 if calm else 0.05 * sin(_time * (6.0 + tier * 3.0))) + _burst * 0.5
	var points: int = 9 + tier * 2
	for layer: Array in [[1.12, InkArt.INK], [1.0, SPLASHES[tier]]]:
		var shape: PackedVector2Array = []
		for i: int in points * 2:
			var far: float = (1.0 if i % 2 == 0 else 0.7 - tier * 0.04) * (1.0 + 0.13 * sin(i * 7.3))
			var way: Vector2 = Vector2.from_angle(TAU * i / (points * 2.0) + (0.0 if calm else floorf(_time * 8.0) * 0.12 * float(tier >= 3)))
			shape.append(Vector2(24, 6) + way * far * Vector2(142, 78) * beat * layer[0])
		ink.draw_colored_polygon(shape, Color(layer[1], 0.86))
	if tier >= 4 and not calm:
		# Sparks fly up from a legendary string.
		for i: int in 7:
			var rise: float = fmod(_time * 1.3 + i * 0.37, 1.0)
			ink.draw_circle(Vector2(-90 + i * 38, 60 - rise * 170.0), 6.0 * (1.0 - rise), Color(1.0, 0.75, 0.25, 1.0 - rise))
	if _burst > 0.0:
		var ring: float = 1.0 - _burst
		for i: int in 14:
			var way: Vector2 = Vector2.from_angle(TAU * i / 14.0)
			ink.draw_line(Vector2(24, 6) + way * (120.0 + ring * 130.0), Vector2(24, 6) + way * (150.0 + ring * 190.0), Color(COLORS[tier], _burst), 9.0 * _burst + 1.0)


## A good end is stamped and slides away. A broken one splits in two and falls.
func _paint_ending(ink: InkBatch, place: Transform2D) -> void:
	var age: float = 1.0 - _ending / END_TIME
	var fade: float = minf(_ending * 3.5, 1.0)
	var text: String = "%d HITS" % _ended_at
	if _broken:
		for half: int in [-1, 1]:
			var fall: Vector2 = Vector2(half * 26.0 * age, 150.0 * age * age * (1.0 + half * 0.2))
			ink.draw_set_transform_matrix(place * Transform2D(half * 0.35 * age - 0.07, Vector2(70 + half * 58, 52) + fall))
			var part: String = str(_ended_at) if half < 0 else "HITS"
			_write(ink, Vector2(-44, 22), part, 62, Color(0.85, 0.3, 0.26, fade))
		ink.draw_set_transform_matrix(place)
		var crack: PackedVector2Array = [Vector2(112, -16), Vector2(98, 22), Vector2(122, 40), Vector2(104, 86)]
		ink.draw_polyline(crack, Color(1.0, 0.25, 0.2, fade), 7.0 * fade + 1.0)
		_write(ink, Vector2(0, 126), "BROKEN", 38, Color(1.0, 0.35, 0.28, fade))
		return
	var stamp: float = 1.0 + 0.8 * maxf(1.0 - age * 7.0, 0.0)
	var slide: float = -420.0 * maxf(age - 0.7, 0.0) / 0.3
	ink.draw_set_transform_matrix(place * Transform2D(-0.07, Vector2.ONE * stamp, 0.0, Vector2(30 + slide, 60)))
	_write(ink, Vector2(-10, 20), text, 66, Color(COLORS[_ended_tier], fade))
	if _ended_tier > 0:
		_write(ink, Vector2(-8, 62), ComboCounter.NAMES[_ended_tier] + "!", 38, Color(1, 1, 1, fade))


func _on_ended(count: int, reason: StringName) -> void:
	if count < WORTH_SAYING:
		return
	_ended_at = count
	_ended_tier = 0
	for needed: int in ComboCounter.TIERS:
		_ended_tier += int(count >= needed)
	_broken = reason in [ComboCounter.HURT, ComboCounter.MISSED]
	_ending = END_TIME


static func _write(ink: InkBatch, at: Vector2, text: String, font_size: int, color: Color) -> void:
	ink.draw_string_outline(InkArt.get_title_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 15, Color(InkArt.INK, color.a))
	ink.draw_string(InkArt.get_title_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

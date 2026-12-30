class_name SceneryLife
extends Node2D
## The few things in a block that move: neon, smoke, candles, fans, passers-by. Drawn twenty times a second, only in view.
##
## Every entry is [kind, place, ...]. The painters below read the rest.

const FRAMES_BETWEEN: int = 3

## People on the pavement run for it while there is a fight.
static var is_alarmed: bool = false

var entries: Array = []
var width: float = 1600.0
var ink: InkBatch = InkBatch.new()

var _time: float = 0.0
var _hurry: float = 0.0


func _ready() -> void:
	z_index = 2
	_time = randf() * 20.0


func _process(delta: float) -> void:
	_time += delta
	if is_alarmed:
		_hurry += delta * 5.0
	if SettingsManager.get_value(&"performance_mode"):
		# One still picture is enough there.
		set_process(false)
		queue_redraw()
	elif (Engine.get_process_frames() + get_instance_id()) % FRAMES_BETWEEN == 0 and _is_in_view():
		queue_redraw()


func _is_in_view() -> bool:
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera == null:
		return true
	var half: float = get_viewport_rect().size.x * 0.5 + 120.0
	return camera.global_position.x + half > global_position.x and camera.global_position.x - half < global_position.x + width


func _draw() -> void:
	ink.begin(self)
	for entry: Array in entries:
		if entry[0] == "walker":
			_walker(entry)
		else:
			paint(ink, entry, _time)
	ink.flush()


## True for lights that shine evenly.
static func is_still(entry: Array) -> bool:
	match entry[0]:
		"spill":
			return true
		"neon", "street_lamp", "lamp":
			return not entry[3]
		"beam", "flood":
			return true
	return false


static func paint(ink: InkBatch, entry: Array, time: float) -> void:
	var kind: String = entry[0]
	match kind:
		"tv":
			var on: float = 0.5 + 0.25 * sin(time * 7.0 + entry[2]) + 0.25 * sin(time * 17.0 + entry[2] * 3.0)
			ink.draw_rect(entry[1], Color(0.45, 0.65, 1.0, 0.18 + 0.3 * on))
		"neon":
			_neon(ink, entry, time)
		"lamp":
			var power: float = _get_flicker(entry[1].x, time) if entry[3] else 1.0
			InkArt.glow(ink, entry[1], 62.0, Color(entry[2], 0.5 * power))
			ink.draw_circle(entry[1], 8.0, Color(entry[2].lightened(0.5), power))
		"street_lamp":
			_street_lamp(ink, entry, time)
		"spill":
			var at: Vector2 = entry[1]
			ink.draw_colored_polygon(PackedVector2Array([at + Vector2(-entry[2], 0), at + Vector2(entry[2], 0), at + Vector2(entry[2] * 1.35, 92), at + Vector2(-entry[2] * 1.35 - 50, 92)]), Color(entry[3], 0.13))
		"beam":
			var way: float = entry[2]
			ink.draw_colored_polygon(PackedVector2Array([entry[1] + Vector2(0, -9), entry[1] + Vector2(430 * way, -64), entry[1] + Vector2(430 * way, 72), entry[1] + Vector2(0, 10)]), Color(1.0, 0.95, 0.72, 0.13))
			InkArt.glow(ink, entry[1], 44.0, Color(1.0, 0.95, 0.72, 0.8))
		"flood":
			InkArt.glow(ink, entry[1], 190.0, Color(entry[2], entry[2].a * 0.4))
		"hazard":
			if fmod(time * 1.5 + entry[1].x * 0.01, 1.0) < 0.5:
				InkArt.glow(ink, entry[1], 46.0, Color(entry[2], 0.75))
				ink.draw_circle(entry[1], 8.0, entry[2].lightened(0.4))
		"blink":
			if fmod(time * 0.8 + entry[1].x * 0.013, 1.0) < 0.55:
				InkArt.glow(ink, entry[1], 24.0, Color(entry[2], 0.7))
				ink.draw_circle(entry[1], 4.0, entry[2].lightened(0.3))
		"police":
			var red: bool = fmod(time * 2.4, 1.0) < 0.5
			var tint: Color = Color(1.0, 0.2, 0.2) if red else Color(0.25, 0.45, 1.0)
			InkArt.glow(ink, entry[1] + Vector2(-17 if red else 17, 0), 170.0, Color(tint, 0.5))
			ink.draw_colored_polygon(FigureArt._oval(entry[1] + Vector2(0, 210), Vector2(330, 34)), Color(tint, 0.13))
		"signal":
			var step: float = fmod(time * 0.16 + entry[1].x * 0.002, 1.0)
			var lit: int = 2 if step < 0.5 else (1 if step < 0.6 else 0)
			var color: Color = [Color(1.0, 0.25, 0.2), Color(1.0, 0.75, 0.2), Color(0.35, 1.0, 0.5)][lit]
			var lamp: Vector2 = entry[1] + Vector2(0, lit * entry[2])
			InkArt.glow(ink, lamp, 48.0, Color(color, 0.6))
			ink.draw_circle(lamp, 10.0, color)
		"fan":
			var spin: float = time * 9.0
			for i: int in 3:
				ink.draw_line(entry[1], entry[1] + Vector2.from_angle(spin + TAU * i / 3.0) * entry[2], Color(0.5, 0.52, 0.56), 4.0)
		"big_fan":
			_big_fan(ink, entry, time)
		"barber":
			_barber(ink, entry[1], time)
		"smoke", "steam":
			_smoke(ink, entry, time)
		"sparks":
			var beat: float = fmod(time * 0.45 + entry[1].x * 0.01, 1.0)
			if beat < 0.16:
				for i: int in 7:
					var fly: Vector2 = Vector2.from_angle(0.5 + i * 0.4) * (beat * 330.0 + i * 3.0)
					ink.draw_line(entry[1] + fly * 0.7, entry[1] + fly, Color(1.0, 0.9, 0.5, 1.0 - beat * 6.0), 3.0)
				InkArt.glow(ink, entry[1], 60.0, Color(0.7, 0.85, 1.0, 0.7 * (1.0 - beat * 6.0)))
		"candle":
			var sway: float = sin(time * 6.0 + entry[1].x) * 2.0
			InkArt.glow(ink, entry[1], 26.0 + sway, Color(1.0, 0.72, 0.3, 0.6))
			ink.draw_colored_polygon(PackedVector2Array([entry[1] + Vector2(-4, 5), entry[1] + Vector2(sway, -11), entry[1] + Vector2(4, 5)]), Color(1.0, 0.9, 0.55))
		"fire":
			_fire(ink, entry, time)
		"rushing":
			_rushing(ink, entry, time)
		"sheet":
			_sheet(ink, entry, time)
		"advert":
			_advert(ink, entry, time)
		"ripple":
			var grow: float = fmod(time * 0.7 + entry[1].x * 0.01, 1.0)
			ink.draw_set_transform_matrix(Transform2D(0.0, Vector2(1.0, 0.16), 0.0, entry[1]))
			ink.draw_arc(Vector2.ZERO, snappedf(8.0 + grow * entry[2].x * 0.5, 4.0), 0.0, TAU, 18, Color(1, 1, 1, 0.3 * (1.0 - grow)), 4.0)
			ink.draw_set_transform_matrix(Transform2D.IDENTITY)
		"drip":
			var fall: float = fmod(time * 0.8 + entry[1].x * 0.013, 1.0)
			ink.draw_line(entry[1] + Vector2(0, fall * fall * entry[2]), entry[1] + Vector2(0, fall * fall * entry[2] + 9), Color(0.75, 0.86, 1.0, 0.6), 3.0)
		"bird":
			_bird(ink, entry, time)
		"swing":
			_swing(ink, entry, time)
		"gear":
			_gear(ink, entry, time)
		"screen":
			_screen(ink, entry, time)
		"reel":
			var face: int = int(time * 3.0 + entry[2] * 1.7) % 3 if fmod(time * 0.2 + entry[2] * 0.11, 1.0) < 0.4 else int(entry[2]) % 3
			ink.draw_circle(entry[1], 8.0, [Color(0.9, 0.2, 0.2), Color(0.95, 0.75, 0.2), Color(0.25, 0.65, 0.35)][face])
		"scan":
			var sweep: float = sin(time * 0.7 + entry[1].x) * 0.5
			ink.draw_set_transform_matrix(Transform2D(sweep, entry[1]))
			ink.draw_colored_polygon(PackedVector2Array([Vector2(-12, 0), Vector2(12, 0), Vector2(150, 620), Vector2(-150, 620)]), Color(entry[2], 0.09))
			ink.draw_set_transform_matrix(Transform2D.IDENTITY)
			InkArt.glow(ink, entry[1], 40.0, Color(entry[2], 0.7))


## Between 0 and 1: steady for a while, then it stutters.
static func _get_flicker(phase: float, time: float) -> float:
	var beat: float = fmod(time * 0.37 + phase * 0.0131, 1.0)
	if beat < 0.72:
		return 1.0
	return 0.25 + 0.75 * float(sin(time * 41.0 + phase) > -0.1)


static func _neon(ink: InkBatch, entry: Array, time: float) -> void:
	var rect: Rect2 = entry[1]
	var power: float = _get_flicker(rect.position.x, time) if entry[3] else 1.0
	ink.draw_rect(rect, Color(entry[2], 0.95 * power), false, 4.0)
	ink.draw_rect(rect.grow(-1.0), Color(entry[2].lightened(0.6), 0.8 * power), false, 1.5)
	var middle: Vector2 = rect.get_center()
	ink.draw_set_transform_matrix(Transform2D(0.0, Vector2(rect.size.x * 0.62, rect.size.y * 0.5 + 60.0), 0.0, middle))
	for i: int in 3:
		ink.draw_circle(Vector2.ZERO, 1.0 - i * 0.24, Color(entry[2], 0.055 * power))
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _street_lamp(ink: InkBatch, entry: Array, time: float) -> void:
	var at: Vector2 = entry[1]
	var power: float = _get_flicker(at.x, time) if entry[3] else 1.0
	var ground: float = 1010.0 - at.y
	ink.draw_polygon(PackedVector2Array([at + Vector2(-26, 0), at + Vector2(26, 0), at + Vector2(210, ground), at + Vector2(-210, ground)]), PackedColorArray([
		Color(entry[2], 0.24 * power), Color(entry[2], 0.24 * power), Color(entry[2], 0.0), Color(entry[2], 0.0)]))
	InkArt.glow(ink, at, 84.0, Color(entry[2], 0.5 * power))
	ink.draw_rect(Rect2(at.x - 22, at.y - 4, 44, 6), Color(entry[2].lightened(0.6), power))
	ink.draw_colored_polygon(FigureArt._oval(Vector2(at.x, 772), Vector2(210, 34)), Color(entry[2], 0.11 * power))


static func _smoke(ink: InkBatch, entry: Array, time: float) -> void:
	var size: float = entry[2]
	var tone: Color = Color(0.86, 0.9, 0.95) if entry[0] == "steam" else Color(0.42, 0.4, 0.45)
	for i: int in 6:
		var age: float = fmod(time * 0.24 + i / 6.0, 1.0)
		var at: Vector2 = entry[1] + Vector2(sin(time * 0.8 + i * 2.0) * 13.0 + age * 74.0, -age * 230.0) * size
		ink.draw_circle(at, (13.0 + age * 48.0) * size, Color(tone, 0.24 * (1.0 - age)))


## Lights of a tunnel, seen through the window of a train.
static func _rushing(ink: InkBatch, entry: Array, time: float) -> void:
	var pane: Rect2 = entry[1]
	for i: int in 3:
		var x: float = pane.end.x - fmod(time * 900.0 * float(entry[2]) + i * 260.0 + pane.position.x, 780.0)
		if x > pane.position.x and x + 40.0 < pane.end.x:
			ink.draw_rect(Rect2(x, pane.position.y + 34.0 + i * 22.0, 40.0, 10.0), Color(1.0, 0.86, 0.5, 0.85))
			ink.draw_rect(Rect2(x - 4.0, pane.position.y + 28.0 + i * 22.0, 48.0, 22.0), Color(1.0, 0.8, 0.4, 0.16))


static func _fire(ink: InkBatch, entry: Array, time: float) -> void:
	var size: float = entry[2]
	if entry.size() < 4 or entry[3]:
		InkArt.glow(ink, entry[1] + Vector2(0, -20) * size, (120.0 + 12.0 * sin(time * 11.0)) * size, Color(1.0, 0.5, 0.14, 0.4))
	for step: Array in [[1.0, Color(0.95, 0.35, 0.1)], [0.65, Color(1.0, 0.68, 0.2)], [0.34, Color(1.0, 0.95, 0.65)]]:
		for i: int in 3:
			var tall: float = (52.0 + 18.0 * sin(time * 9.0 + i * 2.1 + entry[1].x)) * step[0] * size
			var foot: Vector2 = entry[1] + Vector2((i - 1) * 16.0 * step[0] * size, 0)
			var half: float = 14.0 * step[0] * size
			var lean: float = sin(time * 6.0 + i) * 7.0 * size
			_add_triangle(ink, foot + Vector2(-half, 0), foot + Vector2(lean, -tall), foot + Vector2(half, 0), step[1])


## Straight into the mesh: these change every time, so storing them would only fill the memory.
static func _add_triangle(ink: InkBatch, a: Vector2, b: Vector2, c: Vector2, color: Color) -> void:
	ink._add(PackedVector2Array([a, b, c]), ink._place, color)


## Cloth or plastic sheet that hangs from its upper edge.
static func _sheet(ink: InkBatch, entry: Array, time: float) -> void:
	var size: Vector2 = entry[2]
	var before: Vector2 = Vector2.ZERO
	var above: Vector2 = Vector2.ZERO
	for i: int in 9:
		var t: float = i / 8.0
		var top: Vector2 = entry[1] + Vector2(size.x * t, sin(t * PI) * 5.0)
		var low: Vector2 = top + Vector2(sin(time * 2.2 + t * 5.0) * 13.0, size.y + sin(time * 2.7 + t * 7.0) * 8.0)
		if i > 0:
			var tone: Color = entry[3].darkened(0.14 + 0.13 * sin(time * 2.2 + t * 6.0))
			_add_triangle(ink, above, top, low, tone)
			_add_triangle(ink, above, low, before, tone)
			ink.draw_line(before, low, InkArt.INK, 3.0)
		above = top
		before = low


## Three posters take turns behind the glass.
static func _advert(ink: InkBatch, entry: Array, time: float) -> void:
	var rect: Rect2 = Rect2(entry[1], entry[2])
	var share: float = fmod(time * 0.14 + entry[3] * 0.33, 1.0)
	var index: int = int(share * 3.0) % 3
	var back: Color = [Color(0.62, 0.2, 0.24), Color(0.16, 0.42, 0.46), Color(0.84, 0.62, 0.2)][index]
	ink.draw_rect(rect, back)
	var middle: Vector2 = rect.get_center()
	match index:
		0:
			ink.draw_circle(middle + Vector2(0, -20), rect.size.x * 0.27, Color(1.0, 0.86, 0.5))
			ink.draw_rect(Rect2(middle.x - rect.size.x * 0.35, middle.y + rect.size.y * 0.25, rect.size.x * 0.7, 10), Color(0.95, 0.92, 0.86))
		1:
			ink.draw_rect(Rect2(middle.x - 13, middle.y - 46, 26, 74), Color(0.9, 0.95, 0.95))
			ink.draw_rect(Rect2(middle.x - 7, middle.y - 62, 14, 18), Color(0.9, 0.95, 0.95))
			ink.draw_rect(Rect2(middle.x - 13, middle.y - 18, 26, 22), Color(0.84, 0.3, 0.25))
		2:
			_add_triangle(ink, middle + Vector2(-36, 34), middle + Vector2(-4, -44), middle + Vector2(36, 34), Color(0.4, 0.16, 0.24))
			ink.draw_circle(middle + Vector2(20, -38), 12.0, Color(1.0, 0.95, 0.8))
	# The change wipes across.
	var wipe: float = fmod(share * 3.0, 1.0)
	if wipe > 0.92:
		ink.draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x * (wipe - 0.92) / 0.08, rect.size.y), Color(0.95, 0.94, 0.9))


static func _barber(ink: InkBatch, at: Vector2, time: float) -> void:
	InkArt.box(ink, Rect2(at.x - 9, at.y, 18, 66), Color(0.94, 0.93, 0.9), 3.5)
	for i: int in 4:
		var y: float = fmod(i * 17.0 + time * 14.0, 66.0)
		ink.draw_rect(Rect2(at.x - 7, at.y + y, 14, minf(8.0, 66.0 - y)), Color(0.8, 0.2, 0.2) if i % 2 == 0 else Color(0.2, 0.3, 0.7))
	for y: float in [-7.0, 64.0]:
		InkArt.box(ink, Rect2(at.x - 12, at.y + y, 24, 9), Color(0.7, 0.72, 0.76), 3.0)


static func _big_fan(ink: InkBatch, entry: Array, time: float) -> void:
	var size: float = entry[2]
	ink.draw_circle(entry[1], size, Color(0.05, 0.05, 0.08))
	for i: int in 5:
		var turn: float = time * 1.6 + TAU * i / 5.0
		_add_triangle(ink, entry[1], entry[1] + Vector2.from_angle(turn) * size * 0.93, entry[1] + Vector2.from_angle(turn + 0.6) * size * 0.93, Color(0.3, 0.32, 0.38))
	ink.draw_circle(entry[1], size * 0.18, Color(0.45, 0.47, 0.53))
	ink.draw_arc(entry[1], size, 0.0, TAU, 28, InkArt.INK, 9.0)


static func _gear(ink: InkBatch, entry: Array, time: float) -> void:
	var size: float = entry[2]
	ink.draw_set_transform_matrix(Transform2D(time * entry[3], entry[1]))
	for i: int in 10:
		ink.draw_line(Vector2.from_angle(TAU * i / 10.0) * size * 0.8, Vector2.from_angle(TAU * i / 10.0) * size * 1.14, InkArt.INK, size * 0.26)
	ink.draw_circle(Vector2.ZERO, size, InkArt.INK)
	ink.draw_circle(Vector2.ZERO, size * 0.9, entry[4])
	for i: int in 5:
		ink.draw_circle(Vector2.from_angle(TAU * i / 5.0) * size * 0.56, size * 0.16, InkArt.INK)
	ink.draw_circle(Vector2.ZERO, size * 0.22, entry[4].lightened(0.25))
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


## Hangs from its place on a chain and sways a little.
static func _swing(ink: InkBatch, entry: Array, time: float) -> void:
	ink.draw_set_transform_matrix(Transform2D(sin(time * 0.9 + entry[1].x) * 0.05, entry[1]))
	ink.draw_line(Vector2.ZERO, Vector2(0, entry[2]), InkArt.INK, 6.0)
	ink.draw_line(Vector2.ZERO, Vector2(0, entry[2]), Color(0.5, 0.5, 0.55), 2.5)
	match entry[3]:
		"hook":
			ink.draw_arc(Vector2(0, entry[2] + 18), 18.0, -1.2, 3.4, 12, InkArt.INK, 13.0)
			ink.draw_arc(Vector2(0, entry[2] + 18), 18.0, -1.2, 3.4, 12, Color(0.62, 0.62, 0.66), 7.0)
		"lamp":
			InkArt.shape(ink, PackedVector2Array([Vector2(-26, entry[2]), Vector2(26, entry[2]), Vector2(52, entry[2] + 38), Vector2(-52, entry[2] + 38)]), Color(0.25, 0.27, 0.32), 5.0)
			InkArt.glow(ink, Vector2(0, entry[2] + 42), 90.0, Color(entry[4], 0.5))
			ink.draw_polygon(PackedVector2Array([Vector2(-48, entry[2] + 40), Vector2(48, entry[2] + 40), Vector2(270, 800), Vector2(-270, 800)]), PackedColorArray([Color(entry[4], 0.2), Color(entry[4], 0.2), Color(entry[4], 0.0), Color(entry[4], 0.0)]))
		"bag":
			InkArt.box(ink, Rect2(-30, entry[2], 60, 150), Color(0.5, 0.2, 0.18), 5.0)
			for y: float in [30.0, 112.0]:
				ink.draw_line(Vector2(-30, entry[2] + y), Vector2(30, entry[2] + y), Color(0.86, 0.8, 0.7), 8.0)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _bird(ink: InkBatch, entry: Array, time: float) -> void:
	var peck: float = maxf(sin(time * 2.0 + entry[1].x), 0.0)
	var at: Vector2 = entry[1]
	var tone: Color = Color(0.4, 0.42, 0.5)
	ink.draw_colored_polygon(FigureArt._oval(at + Vector2(0, -11), Vector2(13, 8)), InkArt.INK)
	ink.draw_colored_polygon(FigureArt._oval(at + Vector2(0, -11), Vector2(10, 6)), tone)
	ink.draw_circle(at + Vector2(10, -19 + peck * 11.0), 5.0, InkArt.INK)
	ink.draw_line(at + Vector2(-2, -4), at + Vector2(-2, 1), Color(0.8, 0.45, 0.3), 2.0)


## A monitor or a board with changing lines.
static func _screen(ink: InkBatch, entry: Array, time: float) -> void:
	var rect: Rect2 = entry[1]
	ink.draw_rect(rect, Color(entry[2].darkened(0.72)))
	for i: int in int(rect.size.y / 9.0):
		var long: float = 0.3 + 0.6 * absf(sin(floorf(time * 1.5) * 1.7 + i * 2.3 + rect.position.x))
		ink.draw_line(rect.position + Vector2(5, 6 + i * 9), rect.position + Vector2(5 + (rect.size.x - 10) * long, 6 + i * 9), Color(entry[2], 0.75), 3.0)


## Somebody on the way home. [walker, start, speed, coat, umbrella or not, size]
func _walker(entry: Array) -> void:
	var speed: float = entry[2]
	var x: float = fposmod(entry[1].x + speed * (_time + _hurry), width + 240.0) - 120.0
	var step: float = sin((_time + _hurry) * absf(speed) * 0.09 + entry[1].x) * 0.45
	var size: float = entry[5]
	ink.draw_set_transform_matrix(Transform2D(0.0, Vector2(signf(speed) * size, size), 0.0, Vector2(x, entry[1].y)))
	var coat: Color = entry[3]
	ink.draw_colored_polygon(FigureArt._oval(Vector2(0, 1), Vector2(28, 6)), Color(0, 0, 0, 0.35))
	for way: float in [step, -step]:
		ink.draw_line(Vector2(0, -74), Vector2(sin(way) * 62.0, -8), InkArt.INK, 17.0)
		ink.draw_line(Vector2(0, -74), Vector2(sin(way) * 62.0, -8), coat.darkened(0.45), 11.0)
		ink.draw_line(Vector2(sin(way) * 62.0 - 3, -6), Vector2(sin(way) * 62.0 + 12, -5), InkArt.INK, 10.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(-19, -140), Vector2(17, -140), Vector2(24, -58), Vector2(-24, -58)]), coat, 4.0)
	ink.draw_circle(Vector2(3, -158), 18.0, InkArt.INK)
	ink.draw_circle(Vector2(3, -158), 14.0, entry[6])
	InkArt.shape(ink, PackedVector2Array([Vector2(-15, -160), Vector2(-9, -177), Vector2(12, -177), Vector2(17, -164)]), coat.darkened(0.35), 3.0)
	if entry[4]:
		ink.draw_line(Vector2(12, -112), Vector2(16, -202), InkArt.INK, 4.0)
		InkArt.shape(ink, PackedVector2Array([Vector2(-44, -196), Vector2(-26, -226), Vector2(14, -240), Vector2(54, -226), Vector2(74, -196)]), coat.lightened(0.12), 4.0)
	ink.draw_line(Vector2(0, -126), Vector2(12 - step * 30.0, -92), coat.lightened(0.1), 11.0)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)

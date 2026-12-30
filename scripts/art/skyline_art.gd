class_name SkylineArt
extends Node2D
## A distant row of buildings, 2400 pixels wide, that repeats inside a Parallax2D. Each city district has its own outline.

const WIDTH: float = 2400.0
const FOOT: float = 760.0
const KINDS: PackedStringArray = ["city", "old", "factory", "harbour", "hills", "ruins"]

@export var color: Color = Color(0.15, 0.14, 0.26)
@export var variant: int = 1
@export var top: float = 120.0
## Windows glow in this colour.
@export var light: Color = Color(1.0, 0.82, 0.5)
@export_enum("city", "old", "factory", "harbour", "hills", "ruins") var kind: String = "city"
@export var has_moon: bool = false

var ink: InkBatch = InkBatch.new()

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _draw() -> void:
	_rng.seed = variant * 101
	ink.begin(self)
	call("_paint_" + kind)
	# Mist gathers at the foot of the buildings and separates one layer from the next.
	var mist: Color = Color(color.lightened(0.22), 0.55)
	ink.draw_polygon(PackedVector2Array([Vector2(0, 420), Vector2(WIDTH, 420), Vector2(WIDTH, 620), Vector2(0, 620)]), PackedColorArray([Color(mist, 0.0), Color(mist, 0.0), mist, mist]))
	ink.flush()


func _windows(rect: Rect2, step: Vector2, size: Vector2, share: float) -> void:
	var y: float = rect.position.y + 18.0
	while y < minf(rect.end.y, 600.0):
		var x: float = rect.position.x + 12.0
		while x < rect.end.x - size.x - 8.0:
			if _rng.randf() < share:
				ink.draw_rect(Rect2(x, y, size.x, size.y), Color(light, _rng.randf_range(0.25, 0.75)))
			x += step.x
		y += step.y


func _paint_city() -> void:
	var x: float = 0.0
	var index: int = 0
	while x < WIDTH:
		var size: float = minf(_rng.randf_range(90, 210), WIDTH - x)
		var height: float = top + _rng.randf_range(0, 230)
		var body: Color = color.lightened(_rng.randf() * 0.05)
		match index % 5:
			1:
				# Steps back twice toward the top.
				for i: int in 3:
					ink.draw_rect(Rect2(x + i * size * 0.14, height + (2 - i) * 54, size * (1.0 - i * 0.28) + 1, FOOT - height), body.lightened(i * 0.02))
			2:
				ink.draw_rect(Rect2(x, height + 40, size + 1, FOOT - height), body)
				ink.draw_colored_polygon(PackedVector2Array([Vector2(x, height + 41), Vector2(x + size * 0.5, height - 50), Vector2(x + size + 1, height + 41)]), body.lightened(0.03))
				ink.draw_line(Vector2(x + size * 0.5, height - 50), Vector2(x + size * 0.5, height - 116), body, 5.0)
			3:
				ink.draw_colored_polygon(PackedVector2Array([Vector2(x, height + 60), Vector2(x + size + 1, height), Vector2(x + size + 1, FOOT), Vector2(x, FOOT)]), body)
			_:
				ink.draw_rect(Rect2(x, height, size + 1, FOOT - height), body)
				ink.draw_rect(Rect2(x + size * 0.2, height - 18, size * 0.3, 19), body)
				if _rng.randf() < 0.5:
					ink.draw_line(Vector2(x + size * 0.7, height - 70), Vector2(x + size * 0.7, height), body, 5.0)
					ink.draw_circle(Vector2(x + size * 0.7, height - 72), 4.5, Color(1.0, 0.3, 0.3))
		ink.draw_rect(Rect2(x, height + 62, size * 0.17, FOOT - height), color.darkened(0.25))
		_windows(Rect2(x + size * 0.17, height + 62, size * 0.83, 600), Vector2(18, 26), Vector2(8, 12), 0.33)
		x += size
		index += 1


func _paint_old() -> void:
	var x: float = 0.0
	while x < WIDTH:
		var size: float = minf(_rng.randf_range(120, 220), WIDTH - x)
		var height: float = top + 60 + _rng.randf_range(0, 150)
		var body: Color = color.lightened(_rng.randf() * 0.06)
		ink.draw_rect(Rect2(x, height, size + 1, FOOT - height), body)
		match _rng.randi() % 4:
			0:
				ink.draw_colored_polygon(PackedVector2Array([Vector2(x - 6, height + 1), Vector2(x + size * 0.5, height - 64), Vector2(x + size + 6, height + 1)]), body.darkened(0.12))
			1:
				ink.draw_rect(Rect2(x + size * 0.3, height - 66, 46, 44), body)
				ink.draw_colored_polygon(PackedVector2Array([Vector2(x + size * 0.3 - 6, height - 64), Vector2(x + size * 0.3 + 23, height - 88), Vector2(x + size * 0.3 + 52, height - 64)]), body)
				for leg: float in [4.0, 42.0]:
					ink.draw_line(Vector2(x + size * 0.3 + leg, height - 24), Vector2(x + size * 0.3 + leg, height), body, 5.0)
			2:
				for i: int in 3:
					ink.draw_rect(Rect2(x + 14 + i * size * 0.3, height - 26 - (i % 2) * 12, 17, 40), body.darkened(0.1))
		_windows(Rect2(x, height + 6, size, 600), Vector2(30, 42), Vector2(12, 19), 0.38)
		x += size


func _paint_factory() -> void:
	var x: float = 0.0
	while x < WIDTH:
		var size: float = minf(_rng.randf_range(220, 380), WIDTH - x)
		var height: float = top + 150 + _rng.randf_range(0, 90)
		ink.draw_rect(Rect2(x, height, size + 1, FOOT - height), color)
		for i: int in int(size / 58.0):
			ink.draw_colored_polygon(PackedVector2Array([Vector2(x + i * 58, height + 1), Vector2(x + i * 58, height - 34), Vector2(x + i * 58 + 58, height + 1)]), color)
		for i: int in 1 + _rng.randi() % 2:
			var stack: float = x + size * _rng.randf_range(0.12, 0.85)
			var tall: float = height - _rng.randf_range(130, 260)
			ink.draw_colored_polygon(PackedVector2Array([Vector2(stack - 12, tall), Vector2(stack + 12, tall), Vector2(stack + 20, FOOT), Vector2(stack - 20, FOOT)]), color.lightened(0.03))
			for k: int in 7:
				ink.draw_circle(Vector2(stack + k * 27, tall - 16 - k * 17), 16.0 + k * 8.0, Color(color.lightened(0.28), 0.17))
			ink.draw_circle(Vector2(stack, tall + 8), 4.0, Color(1.0, 0.35, 0.25))
		_windows(Rect2(x, height + 10, size, 400), Vector2(36, 52), Vector2(18, 14), 0.34)
		x += size


func _paint_harbour() -> void:
	ink.draw_rect(Rect2(0, top + 330, WIDTH, FOOT - top - 330), color)
	var x: float = 60.0
	while x < WIDTH - 260.0:
		var foot: float = top + 336.0
		if _rng.randf() < 0.55:
			# A gantry crane.
			for leg: float in [0.0, 84.0]:
				ink.draw_line(Vector2(x + leg, foot), Vector2(x + 20 + leg * 0.5, top + 60), color, 13.0)
			ink.draw_line(Vector2(x - 90, top + 84), Vector2(x + 220, top + 48), color, 15.0)
			ink.draw_line(Vector2(x + 42, top + 4), Vector2(x - 86, top + 82), color, 4.0)
			ink.draw_line(Vector2(x + 42, top + 4), Vector2(x + 210, top + 50), color, 4.0)
			ink.draw_line(Vector2(x + 42, top), Vector2(x + 42, top + 70), color, 9.0)
			ink.draw_line(Vector2(x - 60, top + 80), Vector2(x - 60, top + 190), color, 3.0)
			ink.draw_circle(Vector2(x + 42, top - 4), 5.0, Color(1.0, 0.3, 0.3))
		else:
			ink.draw_colored_polygon(PackedVector2Array([Vector2(x - 40, foot - 74), Vector2(x + 230, foot - 82), Vector2(x + 200, foot + 4), Vector2(x - 14, foot + 4)]), color.lightened(0.03))
			ink.draw_rect(Rect2(x, foot - 150, 74, 78), color.lightened(0.04))
			ink.draw_line(Vector2(x + 120, foot - 82), Vector2(x + 120, foot - 178), color, 6.0)
			_windows(Rect2(x, foot - 158, 74, 66), Vector2(17, 22), Vector2(9, 10), 0.8)
		x += _rng.randf_range(240, 420)


func _paint_hills() -> void:
	var ridge: PackedVector2Array = [Vector2(0, FOOT)]
	for i: int in 25:
		ridge.append(Vector2(i * 100.0, top + 230 + sin(i * TAU / 24.0 * 3.0 + variant) * 60.0 + sin(i * TAU / 24.0 * 5.0) * 26.0))
	ridge.append(Vector2(WIDTH, FOOT))
	ink.draw_colored_polygon(ridge, color)
	for i: int in 60:
		var x: float = (i + _rng.randf()) * WIDTH / 60.0
		var y: float = top + 238 + sin(x / 100.0 * TAU / 24.0 * 3.0 + variant) * 60.0 + sin(x / 100.0 * TAU / 24.0 * 5.0) * 26.0
		var tall: float = _rng.randf_range(34, 86)
		for k: int in 3:
			ink.draw_colored_polygon(PackedVector2Array([Vector2(x - 17 + k * 4, y - k * tall * 0.27 + 6), Vector2(x, y - tall * 0.5 - k * tall * 0.27), Vector2(x + 17 - k * 4, y - k * tall * 0.27 + 6)]), color.darkened(0.1))
	for x: float in [520.0, 1700.0]:
		ink.draw_line(Vector2(x, top + 240), Vector2(x, top + 20), color, 8.0)
		for k: int in 4:
			ink.draw_line(Vector2(x - 28, top + 60 + k * 44), Vector2(x + 28, top + 90 + k * 44), color, 4.0)
		ink.draw_circle(Vector2(x, top + 16), 5.0, Color(1.0, 0.3, 0.3))


func _paint_ruins() -> void:
	var x: float = 0.0
	while x < WIDTH:
		var size: float = minf(_rng.randf_range(110, 230), WIDTH - x)
		var height: float = top + _rng.randf_range(20, 250)
		var edge: PackedVector2Array = [Vector2(x, FOOT)]
		for i: int in 6:
			edge.append(Vector2(x + size * i / 5.0, height + _rng.randf_range(0, 90) * (1.0 if _rng.randf() < 0.6 else 0.1)))
		edge.append(Vector2(x + size + 1, FOOT))
		ink.draw_colored_polygon(edge, color.lightened(_rng.randf() * 0.05))
		# Holes straight through to the sky, and a fire that nobody puts out.
		for i: int in 5:
			ink.draw_rect(Rect2(x + 14 + _rng.randf() * maxf(size - 50, 1.0), height + 110 + _rng.randf() * 200, 16, 22), color.lightened(0.16))
		if _rng.randf() < 0.3:
			var at: Vector2 = Vector2(x + size * 0.5, height + 170)
			InkArt.glow(ink, at, 60.0, Color(1.0, 0.45, 0.15, 0.7))
			for k: int in 8:
				ink.draw_circle(at + Vector2(k * 17, -30 - k * 38), 16.0 + k * 9.0, Color(color.darkened(0.3), 0.4))
		if _rng.randf() < 0.4:
			ink.draw_line(Vector2(x + size * 0.7, height + 60), Vector2(x + size * 0.7 + 34, height - 46), color, 5.0)
		x += size

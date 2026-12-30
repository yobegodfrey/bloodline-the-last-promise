class_name FarTraffic
extends Node2D
## Life in the distance: cars on a raised road, boats, a train, a helicopter. It moves inside a Parallax2D that repeats every
## 2400 pixels, so everything returns after one period.

const WIDTH: float = SkylineArt.WIDTH

## "road", "boats", "train" or "air".
var kind: String = "road"
var color: Color = Color(0.14, 0.12, 0.25)
var line: float = 470.0

var ink: InkBatch = InkBatch.new()

var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	if Engine.get_process_frames() % 3 == 0 and not SettingsManager.get_value(&"performance_mode"):
		queue_redraw()


func _draw() -> void:
	ink.begin(self)
	match kind:
		"road":
			_road()
		"boats":
			for i: int in 3:
				_boat(Vector2(fposmod(i * 800.0 + _time * (13.0 + i * 5.0), WIDTH), line + i * 14.0), 0.55 + i * 0.1)
		"train":
			_viaduct()
			var x: float = fposmod(_time * 210.0, WIDTH * 2.0)
			for i: int in 5:
				var left: float = x - i * 104.0
				if left > -110.0 and left < WIDTH:
					ink.draw_rect(Rect2(left, line - 33, 98, 30), color.lightened(0.1))
					for k: int in 5:
						ink.draw_rect(Rect2(left + 8 + k * 18, line - 27, 11, 11), Color(1.0, 0.85, 0.55, 0.9))
		"air":
			_helicopter()
	ink.flush()


func _road() -> void:
	ink.draw_rect(Rect2(0, line, WIDTH, 17), color)
	ink.draw_rect(Rect2(0, line - 9, WIDTH, 4), color)
	for i: int in 16:
		ink.draw_rect(Rect2(i * 150.0 + 60, line, 15, 300), color.darkened(0.12))
		ink.draw_line(Vector2(i * 150.0 + 20, line - 8), Vector2(i * 150.0 + 20, line - 52), color, 4.0)
		ink.draw_circle(Vector2(i * 150.0 + 24, line - 52), 4.0, Color(1.0, 0.85, 0.55, 0.9))
	for i: int in 13:
		var way: float = 1.0 if i % 2 == 0 else -1.0
		var x: float = fposmod(i * 187.0 + _time * way * (64.0 + (i * 37) % 60), WIDTH)
		var long: float = 25.0 + (i * 13) % 24
		ink.draw_rect(Rect2(x - long * 0.5, line - 17, long, 13), color.darkened(0.3))
		ink.draw_rect(Rect2(x - long * 0.26, line - 24, long * 0.5, 8), color.darkened(0.3))
		ink.draw_circle(Vector2(x + way * long * 0.5, line - 10), 3.6, Color(1.0, 0.95, 0.75))
		ink.draw_circle(Vector2(x - way * long * 0.5, line - 10), 3.0, Color(1.0, 0.25, 0.2))


func _viaduct() -> void:
	ink.draw_rect(Rect2(0, line - 4, WIDTH, 24), color)
	for i: int in 12:
		ink.draw_rect(Rect2(i * 200.0 + 80, line + 18, 34, 300), color.darkened(0.1))


func _boat(at: Vector2, size: float) -> void:
	ink.draw_set_transform(at + Vector2(0, sin(_time * 0.9 + at.y) * 3.0), 0.0, Vector2(size, size))
	ink.draw_colored_polygon(PackedVector2Array([Vector2(-90, -18), Vector2(100, -24), Vector2(78, 14), Vector2(-76, 14)]), color.darkened(0.25))
	ink.draw_rect(Rect2(-58, -58, 52, 40), color.lightened(0.1))
	ink.draw_rect(Rect2(-50, -50, 14, 13), Color(1.0, 0.86, 0.56))
	ink.draw_rect(Rect2(-28, -50, 14, 13), Color(1.0, 0.86, 0.56))
	ink.draw_line(Vector2(20, -20), Vector2(20, -84), color.darkened(0.25), 5.0)
	ink.draw_circle(Vector2(20, -88), 4.0, Color(1.0, 0.35, 0.3))
	ink.draw_set_transform(Vector2.ZERO)


func _helicopter() -> void:
	var at: Vector2 = Vector2(fposmod(_time * 74.0, WIDTH), line - 250.0 + sin(_time * 0.5) * 26.0)
	var dark: Color = color.darkened(0.35)
	ink.draw_set_transform(at)
	ink.draw_colored_polygon(FigureArt._oval(Vector2.ZERO, Vector2(34, 17)), dark)
	ink.draw_line(Vector2(-22, -3), Vector2(-84, -9), dark, 7.0)
	ink.draw_line(Vector2(-84, -22), Vector2(-84, 4), dark, 5.0)
	ink.draw_line(Vector2(0, -16), Vector2(0, -26), dark, 5.0)
	var reach: float = 62.0 * absf(sin(_time * 21.0)) + 8.0
	ink.draw_line(Vector2(-reach, -27), Vector2(reach, -27), Color(dark, 0.8), 3.0)
	ink.draw_line(Vector2(-22, 21), Vector2(26, 21), dark, 3.0)
	if fmod(_time, 1.0) < 0.5:
		ink.draw_circle(Vector2(-84, -24), 4.0, Color(1.0, 0.25, 0.2))
	var sweep: float = sin(_time * 0.6) * 0.4 + 0.2
	ink.draw_set_transform(at + Vector2(22, 12), sweep)
	SceneryLife._add_triangle(ink, Vector2.ZERO, Vector2(-74, 460), Vector2(74, 460), Color(1.0, 0.96, 0.8, 0.09))
	ink.draw_set_transform(Vector2.ZERO)

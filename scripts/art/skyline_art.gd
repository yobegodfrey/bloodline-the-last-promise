class_name SkylineArt
extends Node2D
## A distant row of towers, 2400 pixels wide, that repeats inside a Parallax2D.

const WIDTH: float = 2400.0

var ink: InkBatch = InkBatch.new()

@export var color: Color = Color(0.15, 0.14, 0.26)
@export var variant: int = 1
@export var top: float = 120.0
@export var has_moon: bool = false


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	if has_moon and SettingsManager.get_value(&"performance_mode"):
		return
	if has_moon:
		InkArt.glow(ink, Vector2(1500, 190), 230.0, Color(0.85, 0.85, 1.0, 0.3))
		ink.draw_circle(Vector2(1500, 190), 74.0, Color(0.93, 0.92, 0.85))
		ink.draw_circle(Vector2(1478, 176), 14.0, Color(0.83, 0.82, 0.78))
		ink.draw_circle(Vector2(1522, 214), 20.0, Color(0.85, 0.84, 0.8))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = variant * 101
	var x: float = 0.0
	while x < WIDTH:
		var size: float = minf(rng.randf_range(110, 240), WIDTH - x)
		var height: float = top + rng.randf_range(0, 240)
		ink.draw_rect(Rect2(x, height, size + 1, 760 - height), color)
		ink.draw_rect(Rect2(x, height, size * 0.2, 760 - height), color.darkened(0.25))
		if rng.randf() < 0.4:
			ink.draw_line(Vector2(x + size * 0.5, height - 60), Vector2(x + size * 0.5, height), color, 6.0)
			ink.draw_circle(Vector2(x + size * 0.5, height - 62), 5.0, Color(1.0, 0.3, 0.3))
		for i: int in 12:
			if rng.randf() < 0.6:
				var at: Vector2 = Vector2(x + 14 + int(rng.randf() * (size - 34) / 22.0) * 22.0, height + 20 + int(rng.randf() * 12) * 30.0)
				ink.draw_rect(Rect2(at, Vector2(10, 15)), Color(1.0, 0.82, 0.5, 0.55))
		x += size

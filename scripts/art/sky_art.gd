class_name SkyArt
extends Control
## The sky: colours from top to horizon, stars, a moon or a low sun, and slow clouds.

var top_color: Color = Color(0.08, 0.07, 0.18)
var low_color: Color = Color(0.3, 0.2, 0.36)
var cloud_color: Color = Color(0.4, 0.34, 0.5, 0.3)
var stars: int = 50
## "moon", "sun" or empty.
var body: String = "moon"
var clouds: int = 6
## Beams from the city that search the clouds.
var beams: int = 0

var ink: InkBatch = InkBatch.new()

var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_time += delta
	# Clouds are slow, so a few pictures a second are plenty.
	if Engine.get_process_frames() % 6 == 0 and not SettingsManager.get_value(&"performance_mode"):
		queue_redraw()


func _draw() -> void:
	ink.begin(self)
	var low: float = maxf(size.y - 420.0, 200.0)
	ink.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, low), Vector2(0, low)]), PackedColorArray([top_color, top_color, low_color, low_color]))
	ink.draw_rect(Rect2(0, low, size.x, size.y - low), low_color)
	for i: int in stars:
		var at: Vector2 = Vector2(fmod(i * 0.618034, 1.0) * size.x, fmod(i * 0.377 + 0.13, 1.0) * low * 0.7)
		ink.draw_circle(at, 1.2 + (i % 3) * 0.6, Color(1.0, 1.0, 0.94, 0.35 + 0.3 * sin(_time * 1.3 + i * 2.0)))
	var spot: Vector2 = Vector2(size.x * 0.74, 170.0)
	if body == "moon":
		InkArt.glow(ink, spot, 210.0, Color(0.85, 0.85, 1.0, 0.22))
		ink.draw_circle(spot, 72.0, Color(0.93, 0.92, 0.85))
		for crater: Array in [[-22.0, -14.0, 14.0], [20.0, 24.0, 19.0], [30.0, -26.0, 9.0], [-10.0, 38.0, 8.0]]:
			ink.draw_circle(spot + Vector2(crater[0], crater[1]), crater[2], Color(0.83, 0.82, 0.78))
	elif body == "sun":
		spot = Vector2(size.x * 0.66, 330.0)
		InkArt.glow(ink, spot, 330.0, Color(1.0, 0.6, 0.35, 0.4))
		ink.draw_circle(spot, 94.0, Color(1.0, 0.74, 0.45))
	for i: int in beams:
		var foot: Vector2 = Vector2(size.x * (0.2 + 0.55 * i / maxf(beams - 1, 1)), low + 100.0)
		var way: float = -PI * 0.5 + sin(_time * 0.22 + i * 2.1) * 0.5
		SceneryLife._add_triangle(ink, foot, foot + Vector2.from_angle(way - 0.045) * 1300.0, foot + Vector2.from_angle(way + 0.045) * 1300.0, Color(1.0, 0.95, 0.8, 0.07))
	for i: int in clouds:
		var wide: float = 260.0 + fmod(i * 97.0, 200.0)
		var at: Vector2 = Vector2(fposmod(i * 0.31 * size.x + _time * (5.0 + i % 3 * 3.0), size.x + wide * 2.0) - wide, 60.0 + fmod(i * 83.0, 270.0))
		for k: int in 4:
			ink.draw_set_transform(at + Vector2((k - 1.5) * wide * 0.36, sin(k * 2.0 + i) * 13.0), 0.0, Vector2(wide * 0.36, 22.0 + (k % 2) * 13.0))
			ink.draw_circle(Vector2.ZERO, 1.0, cloud_color)
		ink.draw_set_transform(Vector2.ZERO)
	ink.flush()

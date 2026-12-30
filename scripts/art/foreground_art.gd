class_name ForegroundArt
extends Node2D
## Dark shapes between the viewer and the street, 3200 pixels wide. They stay below the fighters' feet or above the
## fighters' heads and pass by faster than the street, which gives the picture its depth.

const WIDTH: float = 3200.0
## Nothing may reach above this line, where people stand and things lie.
const LIMIT: float = 1006.0

## "street", "market", "yard", "works", "ruins", "roof", "harbour", "office", "casino", "bunker", "tower".
var kind: String = "street"

var ink: InkBatch = InkBatch.new()

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _draw() -> void:
	if SettingsManager.get_value(&"performance_mode"):
		return
	_rng.seed = hash(kind)
	ink.begin(self)
	var dark: Color = Color(0.035, 0.03, 0.06, 0.94)
	for i: int in 6:
		var x: float = 180.0 + i * WIDTH / 6.0 + _rng.randf_range(-90, 90)
		_piece(x, i, dark)
	ink.flush()


func _piece(x: float, i: int, dark: Color) -> void:
	var foot: float = 1088.0
	match kind:
		"street", "market":
			match i % 6:
				0:
					ink.draw_colored_polygon(PackedVector2Array([Vector2(x - 210, foot), Vector2(x - 196, 1050), Vector2(x - 120, 1040), Vector2(x - 74, LIMIT + 4), Vector2(x + 66, LIMIT + 4), Vector2(x + 118, 1042), Vector2(x + 204, 1052), Vector2(x + 214, foot)]), dark)
				1:
					for k: int in 7:
						ink.draw_rect(Rect2(x - 150 + k * 48, 1024, 9, 64), dark)
					ink.draw_rect(Rect2(x - 156, 1030, 312, 8), dark)
				2:
					ink.draw_circle(Vector2(x, 1046), 36.0, dark)
					ink.draw_rect(Rect2(x - 30, 1046, 60, 60), dark)
				3:
					for k: int in 5:
						ink.draw_circle(Vector2(x - 80 + k * 38, 1060 + (k % 2) * 10), 40.0, dark)
				4:
					ink.draw_rect(Rect2(x - 92, 1034, 184, 60), dark)
					ink.draw_line(Vector2(x - 92, 1034), Vector2(x + 60, LIMIT + 8), dark, 8.0)
				5:
					ink.draw_circle(Vector2(x, 1090), 62.0, dark)
					ink.draw_circle(Vector2(x + 130, 1090), 62.0, dark)
		"yard", "harbour", "works", "bunker":
			match i % 4:
				0:
					for k: int in 2:
						ink.draw_circle(Vector2(x + k * 92, 1078), 66.0, dark)
						ink.draw_circle(Vector2(x + k * 92, 1078), 26.0, Color(0.12, 0.11, 0.16, 0.9))
				1:
					ink.draw_line(Vector2(x - 220, 1052), Vector2(x + 220, 1040), dark, 24.0)
					ink.draw_line(Vector2(x - 220, 1082), Vector2(x + 220, 1072), dark, 24.0)
					ink.draw_rect(Rect2(x - 20, 1026, 34, 70), dark)
				2:
					ink.draw_rect(Rect2(x - 120, 1036, 110, 60), dark)
					ink.draw_rect(Rect2(x, 1018, 96, 80), dark)
				3:
					var line: PackedVector2Array = []
					for k: int in 13:
						line.append(Vector2(x - 240 + k * 40, 1050 + sin(k * 0.9) * 17.0))
					ink.draw_polyline(line, dark, 14.0)
		"ruins", "roof":
			match i % 3:
				0:
					for k: int in 6:
						var left: float = x - 170 + k * 58
						ink.draw_colored_polygon(PackedVector2Array([Vector2(left, foot), Vector2(left + 13, 1030 + (k * 17) % 28), Vector2(left + 46, 1024 + (k * 23) % 34), Vector2(left + 74, foot)]), dark)
				1:
					for k: int in 4:
						ink.draw_line(Vector2(x + k * 34, foot), Vector2(x + k * 34 + 26, LIMIT + 10 + k * 9), dark, 7.0)
				2:
					ink.draw_rect(Rect2(x - 140, 1044, 280, 50), dark)
					ink.draw_rect(Rect2(x - 150, 1034, 300, 14), dark)
		_:
			match i % 3:
				0:
					ink.draw_colored_polygon(FigureArt._oval(Vector2(x, 1086), Vector2(180, 62)), dark)
				1:
					ink.draw_rect(Rect2(x - 58, LIMIT + 28, 18, 80), dark)
					ink.draw_rect(Rect2(x + 62, LIMIT + 28, 18, 80), dark)
					ink.draw_rect(Rect2(x - 66, LIMIT + 22, 156, 20), dark)
				2:
					for k: int in 9:
						ink.draw_line(Vector2(x, foot), Vector2(x - 110 + k * 27, 1024 + absf(k - 4) * 9), dark, 13.0)

class_name PropArt
extends Node2D
## Small scenery and objects, drawn standing on their own position.

@export_enum(
	"barrel", "crate", "ammo", "medkit", "table", "chair", "cake", "drawer", "lockbox", "van", "gate", "bin", "hydrant", "car", "sketchbook", "note"
) var kind: String = "crate":
	set(value):
		kind = value
		queue_redraw()
@export var open: bool = false:
	set(value):
		open = value
		queue_redraw()


func _draw() -> void:
	paint(self, Transform2D.IDENTITY, kind, open)


## Draws a prop on any canvas, so comic panels can show the same objects.
static func paint(canvas: CanvasItem, place: Transform2D, what: String, is_open: bool) -> void:
	canvas.draw_set_transform_matrix(place)
	match what:
		"barrel":
			_shadow(canvas, 54)
			InkArt.shape(canvas, PackedVector2Array([Vector2(-42, -128), Vector2(42, -128), Vector2(47, -64), Vector2(42, 4), Vector2(-42, 4), Vector2(-47, -64)]), Color(0.78, 0.2, 0.14), 5.0)
			canvas.draw_rect(Rect2(-42, -122, 20, 120), Color(0.45, 0.1, 0.16))
			for y: float in [-100.0, -28.0]:
				canvas.draw_line(Vector2(-45, y), Vector2(45, y), InkArt.INK, 5.0)
			InkArt.shape(canvas, PackedVector2Array([Vector2(4, -90), Vector2(32, -40), Vector2(-24, -40)]), Color(1.0, 0.82, 0.2), 4.0)
			canvas.draw_string(ThemeDB.fallback_font, Vector2(-1, -46), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, InkArt.INK)
		"crate":
			_shadow(canvas, 104)
			InkArt.box(canvas, Rect2(-90, -130, 180, 160), Color(0.62, 0.42, 0.25), 6.0)
			canvas.draw_rect(Rect2(-90, -130, 34, 160), Color(0.4, 0.25, 0.22))
			InkArt.box(canvas, Rect2(-90, -130, 180, 24), Color(0.72, 0.5, 0.3), 5.0)
			InkArt.box(canvas, Rect2(-90, 6, 180, 24), Color(0.72, 0.5, 0.3), 5.0)
			canvas.draw_line(Vector2(-80, 4), Vector2(80, -102), InkArt.INK, 24.0)
			canvas.draw_line(Vector2(-80, 4), Vector2(80, -102), Color(0.7, 0.48, 0.28), 16.0)
		"ammo":
			_shadow(canvas, 42)
			InkArt.box(canvas, Rect2(-34, -42, 68, 42), Color(0.45, 0.5, 0.3), 5.0)
			InkArt.box(canvas, Rect2(-37, -48, 74, 14), Color(0.55, 0.6, 0.36), 4.0)
			for x: float in [-16.0, 0.0, 16.0]:
				canvas.draw_line(Vector2(x, -10), Vector2(x, -24), Color(1.0, 0.8, 0.35), 8.0)
		"medkit":
			_shadow(canvas, 42)
			InkArt.box(canvas, Rect2(-36, -46, 72, 46), Color(0.93, 0.92, 0.88), 5.0)
			canvas.draw_line(Vector2(-12, -46), Vector2(-12, -56), InkArt.INK, 5.0)
			canvas.draw_line(Vector2(12, -46), Vector2(12, -56), InkArt.INK, 5.0)
			canvas.draw_line(Vector2(-14, -56), Vector2(14, -56), InkArt.INK, 5.0)
			canvas.draw_rect(Rect2(-6, -38, 12, 30), Color(0.2, 0.7, 0.4))
			canvas.draw_rect(Rect2(-15, -29, 30, 12), Color(0.2, 0.7, 0.4))
		"table":
			_shadow(canvas, 190)
			for x: float in [-140.0, 128.0]:
				InkArt.box(canvas, Rect2(x, -96, 14, 98), Color(0.4, 0.24, 0.16), 4.0)
			InkArt.box(canvas, Rect2(-172, -118, 344, 26), Color(0.62, 0.4, 0.25), 5.0)
			InkArt.shape(canvas, PackedVector2Array([Vector2(-80, -120), Vector2(84, -120), Vector2(100, -72), Vector2(66, -86), Vector2(30, -70), Vector2(-10, -88), Vector2(-50, -70), Vector2(-96, -78)]), Color(0.92, 0.88, 0.8), 4.0)
			for x: float in [-128.0, 124.0]:
				canvas.draw_line(Vector2(x - 24, -121), Vector2(x + 24, -121), Color(0.92, 0.9, 0.95), 7.0)
		"cake":
			InkArt.box(canvas, Rect2(-46, -44, 92, 44), Color(0.95, 0.8, 0.72), 4.0)
			canvas.draw_rect(Rect2(-44, -42, 88, 14), Color(0.92, 0.45, 0.5))
			# Closed means the candles are still missing.
			for x: float in ([-30.0, -15.0, 0.0, 15.0, 30.0] if is_open else []):
				canvas.draw_line(Vector2(x, -46), Vector2(x, -64), Color(0.4, 0.75, 0.8), 5.0)
				InkArt.glow(canvas, Vector2(x, -72), 20.0, Color(1.0, 0.8, 0.3, 0.7))
				canvas.draw_circle(Vector2(x, -70), 4.5, Color(1.0, 0.9, 0.5))
		"chair":
			_shadow(canvas, 44)
			canvas.draw_set_transform_matrix(place * Transform2D(-1.4, Vector2(0, -20)) if is_open else place)
			for x: float in [-26.0, 18.0]:
				InkArt.box(canvas, Rect2(x, -56, 9, 56), Color(0.45, 0.28, 0.18), 3.5)
			InkArt.box(canvas, Rect2(-32, -66, 64, 14), Color(0.62, 0.4, 0.25), 4.0)
			InkArt.box(canvas, Rect2(-32, -140, 11, 80), Color(0.5, 0.32, 0.2), 4.0)
		"drawer":
			_shadow(canvas, 76)
			InkArt.box(canvas, Rect2(-66, -108, 132, 110), Color(0.72, 0.58, 0.4), 5.0)
			for y: float in [-98.0, -50.0]:
				InkArt.box(canvas, Rect2(-56 + (0 if not is_open or y < -60 else 10), y, 112, 40), Color(0.8, 0.66, 0.46), 4.0)
				canvas.draw_circle(Vector2(0, y + 20), 6.0, InkArt.INK)
		"lockbox":
			_shadow(canvas, 80)
			InkArt.box(canvas, Rect2(-66, -52, 132, 54), Color(0.3, 0.33, 0.4), 5.0)
			if is_open:
				InkArt.shape(canvas, PackedVector2Array([Vector2(-66, -52), Vector2(66, -52), Vector2(58, -104), Vector2(-58, -104)]), Color(0.24, 0.26, 0.32), 5.0)
				InkArt.glow(canvas, Vector2(0, -56), 90.0, Color(1.0, 0.75, 0.35, 0.4))
			else:
				InkArt.box(canvas, Rect2(-70, -72, 140, 24), Color(0.38, 0.41, 0.48), 5.0)
				InkArt.box(canvas, Rect2(-13, -56, 26, 28), Color(0.85, 0.68, 0.3), 4.0)
		"gate":
			for x: float in [-10.0, 10.0]:
				InkArt.box(canvas, Rect2(x - 7, -330, 14, 334), Color(0.4, 0.42, 0.5), 4.0)
			for i: int in 7:
				InkArt.box(canvas, Rect2(-34, -316 + i * 46, 68, 11), Color(0.5, 0.52, 0.6), 3.0)
		"bin":
			_shadow(canvas, 46)
			InkArt.shape(canvas, PackedVector2Array([Vector2(-36, -92), Vector2(36, -92), Vector2(30, 2), Vector2(-30, 2)]), Color(0.42, 0.47, 0.52), 5.0)
			InkArt.box(canvas, Rect2(-42, -106, 84, 16), Color(0.52, 0.57, 0.62), 4.0)
			for x: float in [-14.0, 6.0]:
				canvas.draw_line(Vector2(x, -84), Vector2(x, -8), Color(InkArt.INK, 0.5), 4.0)
		"hydrant":
			_shadow(canvas, 30)
			InkArt.box(canvas, Rect2(-17, -66, 34, 68), Color(0.85, 0.3, 0.2), 5.0)
			InkArt.box(canvas, Rect2(-28, -48, 56, 16), Color(0.75, 0.25, 0.18), 4.0)
			canvas.draw_circle(Vector2(0, -70), 17, InkArt.INK)
			canvas.draw_circle(Vector2(0, -70), 13, Color(0.85, 0.3, 0.2))
		"sketchbook":
			InkArt.shape(canvas, PackedVector2Array([Vector2(-40, -8), Vector2(26, -20), Vector2(42, 0), Vector2(-26, 14)]), Color(0.98, 0.95, 0.88), 4.0)
			canvas.draw_line(Vector2(-12, -4), Vector2(14, -8), Color(0.95, 0.75, 0.2), 6.0)
		"note":
			InkArt.glow(canvas, Vector2(0, -12), 46.0, Color(1.0, 0.85, 0.4, 0.6))
			InkArt.shape(canvas, PackedVector2Array([Vector2(-22, -14), Vector2(12, -26), Vector2(26, -2), Vector2(-10, 12)]), Color(0.96, 0.9, 0.74), 3.5)
			canvas.draw_line(Vector2(-10, -10), Vector2(8, -17), InkArt.INK, 2.5)
			canvas.draw_line(Vector2(-5, -2), Vector2(14, -9), InkArt.INK, 2.5)
		"van":
			_vehicle(canvas, Color(0.2, 0.2, 0.27), true, is_open)
		"car":
			_vehicle(canvas, Color(0.25, 0.42, 0.55), false, is_open)


static func _shadow(canvas: CanvasItem, half: float) -> void:
	canvas.draw_colored_polygon(FigureArt._oval(Vector2.ZERO, Vector2(half, half * 0.24)), Color(0, 0, 0, 0.4))


static func _vehicle(canvas: CanvasItem, color: Color, is_van: bool, is_open: bool) -> void:
	_shadow(canvas, 250)
	if is_van:
		InkArt.shape(canvas, PackedVector2Array([
			Vector2(-220, -30), Vector2(-222, -220), Vector2(-206, -238), Vector2(110, -238), Vector2(172, -140), Vector2(226, -118), Vector2(232, -30),
		]), color, 7.0)
		InkArt.shape(canvas, PackedVector2Array([Vector2(84, -218), Vector2(108, -218), Vector2(158, -138), Vector2(84, -138)]), Color(0.45, 0.6, 0.75), 5.0)
		canvas.draw_line(Vector2(-60, -232), Vector2(-60, -36), InkArt.INK, 5.0)
		canvas.draw_line(Vector2(70, -232), Vector2(70, -36), InkArt.INK, 5.0)
		if is_open:
			InkArt.box(canvas, Rect2(-222, -222, 30, 176), Color(0.06, 0.05, 0.09), 5.0)
		# The Covenant's mark: a closed eye.
		canvas.draw_arc(Vector2(-140, -140), 26, 0.15 * PI, 0.85 * PI, 12, Color(0.8, 0.2, 0.2), 6.0)
		for i: int in 3:
			canvas.draw_line(Vector2(-155 + i * 15, -114 + (4 if i == 1 else 0)), Vector2(-159 + i * 19, -98 + (4 if i == 1 else 0)), Color(0.8, 0.2, 0.2), 5.0)
	else:
		InkArt.shape(canvas, PackedVector2Array([
			Vector2(-218, -34), Vector2(-222, -92), Vector2(-130, -102), Vector2(-84, -154), Vector2(62, -154), Vector2(116, -100), Vector2(212, -86), Vector2(222, -34),
		]), color, 7.0)
		InkArt.shape(canvas, PackedVector2Array([Vector2(-108, -102), Vector2(-74, -142), Vector2(-14, -142), Vector2(-14, -102)]), Color(0.4, 0.52, 0.65), 4.0)
		InkArt.shape(canvas, PackedVector2Array([Vector2(0, -102), Vector2(0, -142), Vector2(54, -142), Vector2(92, -102)]), Color(0.4, 0.52, 0.65), 4.0)
	canvas.draw_circle(Vector2(222, -78), 13, Color(1.0, 0.92, 0.65))
	canvas.draw_circle(Vector2(-218, -78), 10, Color(1.0, 0.25, 0.2))
	for x: float in [-140.0, 140.0]:
		canvas.draw_circle(Vector2(x, -28), 42, InkArt.INK)
		canvas.draw_circle(Vector2(x, -28), 20, Color(0.6, 0.62, 0.7))

class_name MenuIcons
extends RefCounted
## Small pictures on the buttons of the menus. Each is drawn around the origin, about one unit in every direction.

## The first words of a button -> its picture. Longer texts come first.
const BY_TEXT: Dictionary = {
	"save battery": &"", "continue": &"play", "resume": &"play", "next level": &"play", "new game": &"burst", "level selection": &"map", "weapons": &"attack_light", "collection": &"note", "settings": &"gear",
	"practice": &"target", "credits": &"heart", "exit": &"door", "quit": &"door", "return": &"door", "back": &"back", "cancel": &"back", "restart": &"again", "play again": &"again", "restore": &"again",
	"reset": &"again", "save": &"check", "carry": &"hand", "carried": &"check", "enemies": &"fist", "movement": &"boot", "difficulty": &"skull", "touch controls": &"hand", "music": &"speaker", "replace": &"again", "test": &"burst",
	"show notices": &"note", "bindings": &"pad", "try it": &"hand", "graphics": &"eye",
}


static func find(text: String) -> StringName:
	var low: String = text.to_lower()
	for start: String in BY_TEXT:
		if low.begins_with(start):
			return BY_TEXT[start]
	return &""


static func draw(ink: InkBatch, place: Transform2D, id: StringName, color: Color) -> void:
	ink.draw_set_transform_matrix(place)
	match id:
		&"play":
			ink.draw_colored_polygon(PackedVector2Array([Vector2(-0.6, -0.85), Vector2(0.85, 0), Vector2(-0.6, 0.85)]), color)
		&"back":
			ink.draw_colored_polygon(PackedVector2Array([Vector2(-0.95, 0), Vector2(-0.1, -0.78), Vector2(-0.1, -0.28), Vector2(0.9, -0.28), Vector2(0.9, 0.28), Vector2(-0.1, 0.28), Vector2(-0.1, 0.78)]), color)
		&"burst":
			var points: PackedVector2Array = []
			for i: int in 16:
				points.append(Vector2.from_angle(TAU * i / 16.0 - 0.2) * (1.0 if i % 2 == 0 else 0.52))
			ink.draw_colored_polygon(points, color)
		&"map":
			for i: int in 3:
				var x: float = -0.95 + i * 0.64
				var fold: float = 0.16 if i % 2 == 0 else -0.16
				ink.draw_colored_polygon(PackedVector2Array([Vector2(x, -0.62 - fold), Vector2(x + 0.56, -0.62 + fold), Vector2(x + 0.56, 0.62 + fold), Vector2(x, 0.62 - fold)]), color)
		&"note":
			ink.draw_colored_polygon(PackedVector2Array([Vector2(-0.68, -0.92), Vector2(0.3, -0.92), Vector2(0.7, -0.5), Vector2(0.7, 0.92), Vector2(-0.68, 0.92)]), color)
			for i: int in 3:
				ink.draw_line(Vector2(-0.42, -0.25 + i * 0.4), Vector2(0.44 - 0.24 * float(i == 2), -0.25 + i * 0.4), Color(InkArt.INK, color.a) if color.get_luminance() > 0.4 else Color(1, 0.95, 0.85, color.a), 0.15)
		&"gear":
			for i: int in 8:
				var way: Vector2 = Vector2.from_angle(TAU * i / 8.0 + 0.2)
				ink.draw_line(way * 0.55, way * 0.98, color, 0.32)
			ink.draw_arc(Vector2.ZERO, 0.52, 0.0, TAU, 24, color, 0.36)
		&"target":
			ink.draw_arc(Vector2.ZERO, 0.8, 0.0, TAU, 28, color, 0.2)
			ink.draw_arc(Vector2.ZERO, 0.4, 0.0, TAU, 20, color, 0.18)
			ink.draw_circle(Vector2.ZERO, 0.14, color)
		&"door":
			ink.draw_polyline(PackedVector2Array([Vector2(0.1, -0.85), Vector2(-0.75, -0.85), Vector2(-0.75, 0.85), Vector2(0.1, 0.85)]), color, 0.24)
			ink.draw_line(Vector2(-0.3, 0), Vector2(0.5, 0), color, 0.26)
			ink.draw_colored_polygon(PackedVector2Array([Vector2(0.35, -0.5), Vector2(0.98, 0), Vector2(0.35, 0.5)]), color)
		&"again":
			ink.draw_arc(Vector2.ZERO, 0.66, -0.9, 3.9, 24, color, 0.26)
			ink.draw_colored_polygon(PackedVector2Array([Vector2(0.02, -0.98), Vector2(0.86, -0.78), Vector2(0.36, -0.12)]), color)
		&"ring":
			ink.draw_arc(Vector2.ZERO, 0.62, 0.0, TAU, 24, color, 0.2)
		&"check":
			ink.draw_polyline(PackedVector2Array([Vector2(-0.8, 0.0), Vector2(-0.25, 0.6), Vector2(0.85, -0.65)]), color, 0.32)
		&"hand":
			IconArt.draw_in(ink, place, &"interact", color)
		&"fist":
			ink.draw_colored_polygon(PackedVector2Array([Vector2(-0.85, -0.5), Vector2(0.55, -0.62), Vector2(0.9, -0.2), Vector2(0.8, 0.5), Vector2(-0.1, 0.72), Vector2(-0.85, 0.5)]), color)
			for i: int in 3:
				ink.draw_line(Vector2(-0.42 + i * 0.36, -0.5), Vector2(-0.42 + i * 0.36, 0.05), Color(InkArt.INK, color.a * 0.8), 0.09)
		&"boot":
			ink.draw_colored_polygon(PackedVector2Array([Vector2(-0.6, -0.9), Vector2(0.1, -0.9), Vector2(0.14, 0.05), Vector2(0.9, 0.35), Vector2(0.95, 0.8), Vector2(-0.65, 0.8)]), color)
		&"skull":
			ink.draw_circle(Vector2(0, -0.2), 0.72, color)
			ink.draw_rect(Rect2(-0.4, 0.3, 0.8, 0.55), color)
			for x: float in [-0.28, 0.28]:
				ink.draw_circle(Vector2(x, -0.14), 0.19, Color(InkArt.INK, color.a))
		&"speaker":
			ink.draw_colored_polygon(PackedVector2Array([Vector2(-0.9, -0.3), Vector2(-0.5, -0.3), Vector2(0.05, -0.8), Vector2(0.05, 0.8), Vector2(-0.5, 0.3), Vector2(-0.9, 0.3)]), color)
			for i: int in 2:
				ink.draw_arc(Vector2(0.1, 0), 0.45 + i * 0.35, -0.8, 0.8, 10, color, 0.16)
		&"pad":
			ink.draw_colored_polygon(PackedVector2Array([Vector2(-0.6, -0.5), Vector2(0.6, -0.5), Vector2(1.0, 0.55), Vector2(0.7, 0.75), Vector2(0.35, 0.3), Vector2(-0.35, 0.3), Vector2(-0.7, 0.75), Vector2(-1.0, 0.55)]), color)
			ink.draw_line(Vector2(-0.6, -0.1), Vector2(-0.2, -0.1), Color(InkArt.INK, color.a), 0.13)
			ink.draw_line(Vector2(-0.4, -0.3), Vector2(-0.4, 0.1), Color(InkArt.INK, color.a), 0.13)
			ink.draw_circle(Vector2(0.4, -0.1), 0.13, Color(InkArt.INK, color.a))
		&"keyboard":
			ink.draw_colored_polygon(PackedVector2Array([Vector2(-1.0, -0.5), Vector2(1.0, -0.5), Vector2(1.0, 0.55), Vector2(-1.0, 0.55)]), color)
			for i: int in 10:
				ink.draw_rect(Rect2(-0.84 + (i % 5) * 0.35, -0.36 + int(i / 5.0) * 0.28, 0.24, 0.18), Color(InkArt.INK, color.a))
			ink.draw_rect(Rect2(-0.5, 0.22, 1.0, 0.18), Color(InkArt.INK, color.a))
		&"mouse":
			ink.draw_colored_polygon(InkArt.smooth(PackedVector2Array([Vector2(-0.45, -0.9), Vector2(0.45, -0.9), Vector2(0.62, 0.0), Vector2(0.4, 0.9), Vector2(-0.4, 0.9), Vector2(-0.62, 0.0)])), color)
			ink.draw_line(Vector2(0, -0.95), Vector2(0, -0.15), Color(InkArt.INK, color.a), 0.1)
			ink.draw_line(Vector2(-0.6, -0.12), Vector2(0.6, -0.12), Color(InkArt.INK, color.a), 0.1)
			ink.draw_line(Vector2(0, -0.66), Vector2(0, -0.4), Color(InkArt.INK, color.a), 0.24)
		&"eye":
			ink.draw_colored_polygon(PackedVector2Array([Vector2(-1, 0), Vector2(-0.45, -0.52), Vector2(0.45, -0.52), Vector2(1, 0), Vector2(0.45, 0.52), Vector2(-0.45, 0.52)]), color)
			ink.draw_circle(Vector2.ZERO, 0.3, Color(InkArt.INK, color.a))
		&"lock":
			ink.draw_arc(Vector2(0, -0.2), 0.42, PI, TAU, 14, color, 0.22)
			for x: float in [-0.42, 0.42]:
				ink.draw_line(Vector2(x, -0.24), Vector2(x, 0.1), color, 0.22)
			ink.draw_rect(Rect2(-0.7, -0.02, 1.4, 0.95), color)
			ink.draw_circle(Vector2(0, 0.4), 0.17, Color(InkArt.INK, color.a))
		&"star":
			var points: PackedVector2Array = []
			for i: int in 10:
				points.append(Vector2.from_angle(-PI * 0.5 + TAU * i / 10.0) * (1.0 if i % 2 == 0 else 0.44))
			ink.draw_colored_polygon(points, color)
		_:
			IconArt.draw_in(ink, place, id, color)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)

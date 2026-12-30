class_name IconArt
extends RefCounted
## Symbols for touch buttons and the HUD. Each is drawn around the origin, about one unit in every direction.


static func draw(ink: InkBatch, at: Vector2, size: float, id: StringName, color: Color = Color.WHITE) -> void:
	draw_in(ink, Transform2D(0.0, Vector2(size, size), 0.0, at), id, color)


static func draw_in(ink: InkBatch, place: Transform2D, id: StringName, color: Color = Color.WHITE) -> void:
	ink.draw_set_transform_matrix(place)
	match id:
		&"attack_light":
			_blade(ink, -0.8, 0.8, color)
			ink.draw_arc(Vector2(-0.1, 0.1), 0.95, -1.9, -0.2, 10, Color(color, 0.5), 0.1)
		&"attack_heavy":
			ink.draw_line(Vector2(-0.7, 0.85), Vector2(0.35, -0.5), color, 0.2)
			ink.draw_colored_polygon(PackedVector2Array([Vector2(-0.1, -0.95), Vector2(0.45, -0.95), Vector2(0.95, -0.25), Vector2(0.8, 0.2), Vector2(0.3, -0.15)]), color)
		&"shoot":
			ink.draw_arc(Vector2.ZERO, 0.62, 0.0, TAU, 24, color, 0.14)
			for i: int in 4:
				var way: Vector2 = Vector2.from_angle(i * PI * 0.5)
				ink.draw_line(way * 0.35, way * 0.98, color, 0.14)
			ink.draw_circle(Vector2.ZERO, 0.11, color)
		&"jump":
			_arrow(ink, Vector2(0, 0.45), Vector2(0, -0.95), color)
			ink.draw_line(Vector2(-0.75, 0.85), Vector2(0.75, 0.85), color, 0.17)
		&"dodge":
			ink.draw_arc(Vector2(-0.05, 0.05), 0.66, -2.6, 1.9, 20, color, 0.2)
			ink.draw_colored_polygon(PackedVector2Array([Vector2(-1.0, -0.15), Vector2(-0.2, -0.2), Vector2(-0.72, -0.85)]), color)
		&"parry":
			ink.draw_colored_polygon(PackedVector2Array([Vector2(0, -0.95), Vector2(0.8, -0.65), Vector2(0.72, 0.2), Vector2(0, 0.98), Vector2(-0.72, 0.2), Vector2(-0.8, -0.65)]), color)
			ink.draw_line(Vector2(0, -0.62), Vector2(0, 0.6), InkArt.INK, 0.14)
			ink.draw_line(Vector2(-0.46, -0.18), Vector2(0.46, -0.18), InkArt.INK, 0.14)
		&"ghost_fury":
			ink.draw_colored_polygon(PackedVector2Array([
				Vector2(-0.62, 0.3), Vector2(-0.6, -0.25), Vector2(-0.3, 0.0), Vector2(-0.12, -0.98), Vector2(0.28, -0.35), Vector2(0.5, -0.6), Vector2(0.72, 0.2),
				Vector2(0.45, 0.8), Vector2(0.0, 0.98), Vector2(-0.45, 0.8),
			]), color)
			ink.draw_colored_polygon(PackedVector2Array([Vector2(-0.22, 0.45), Vector2(0.05, -0.1), Vector2(0.32, 0.45), Vector2(0.04, 0.82)]), InkArt.INK)
		&"pause":
			for x: float in [-0.58, 0.18]:
				ink.draw_rect(Rect2(x, -0.72, 0.4, 1.44), color)
		&"switch_melee":
			_blade(ink, -0.6, 0.55, color)
			_swap(ink, color)
		&"switch_ranged":
			ink.draw_colored_polygon(PackedVector2Array([Vector2(-0.75, -0.42), Vector2(0.75, -0.42), Vector2(0.75, -0.08), Vector2(0.0, -0.04), Vector2(-0.18, 0.5), Vector2(-0.6, 0.45), Vector2(-0.45, -0.06), Vector2(-0.75, -0.1)]), color)
			_swap(ink, color)
		&"reload":
			for i: int in 3:
				var x: float = -0.52 + i * 0.52
				ink.draw_colored_polygon(PackedVector2Array([Vector2(x - 0.17, 0.8), Vector2(x - 0.17, -0.25), Vector2(x, -0.8), Vector2(x + 0.17, -0.25), Vector2(x + 0.17, 0.8)]), color)
		&"interact":
			# An open hand.
			ink.draw_circle(Vector2(0.02, 0.36), 0.5, color)
			for i: int in 4:
				ink.draw_line(Vector2(-0.34 + i * 0.24, 0.3), Vector2(-0.46 + i * 0.31, -0.72 - (0.2 if i in [1, 2] else 0.0)), color, 0.2)
			ink.draw_line(Vector2(-0.3, 0.5), Vector2(-0.88, -0.02), color, 0.22)
		&"heart":
			ink.draw_circle(Vector2(-0.38, -0.3), 0.47, color)
			ink.draw_circle(Vector2(0.38, -0.3), 0.47, color)
			ink.draw_colored_polygon(PackedVector2Array([Vector2(-0.8, -0.08), Vector2(0.8, -0.08), Vector2(0, 0.95)]), color)
	ink.draw_set_transform(Vector2.ZERO)


static func _blade(ink: InkBatch, from: float, to: float, color: Color) -> void:
	ink.draw_line(Vector2(from, -from), Vector2(from * 0.35, -from * 0.35), color, 0.2)
	ink.draw_line(Vector2(from * 0.75, -from * 0.05), Vector2(from * 0.05, -from * 0.75), color, 0.15)
	ink.draw_colored_polygon(PackedVector2Array([Vector2(from * 0.4, -from * 0.12), Vector2(to, -to), Vector2(from * 0.12, -from * 0.4)]), color)


static func _arrow(ink: InkBatch, from: Vector2, to: Vector2, color: Color) -> void:
	var way: Vector2 = (to - from).normalized()
	var side: Vector2 = way.orthogonal()
	ink.draw_line(from, to - way * 0.4, color, 0.3)
	ink.draw_colored_polygon(PackedVector2Array([to, to - way * 0.65 + side * 0.6, to - way * 0.65 - side * 0.6]), color)


static func _swap(ink: InkBatch, color: Color) -> void:
	ink.draw_arc(Vector2.ZERO, 0.98, 0.5, 1.9, 10, Color(color, 0.7), 0.1)
	ink.draw_colored_polygon(PackedVector2Array([Vector2(1.05, 0.25), Vector2(0.62, 0.42), Vector2(1.0, 0.72)]), Color(color, 0.7))

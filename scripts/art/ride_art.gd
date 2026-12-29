class_name RideArt
extends Node2D
## The floor of something that moves: a lorry's trailer or a goods lift. It sways, and the world passes behind.

var ink: InkBatch = InkBatch.new()

@export_enum("lorry", "lift") var kind: String = "lorry"
@export var width: float = 2400.0

var _age: float = 0.0


func _process(delta: float) -> void:
	_age += delta
	position.y = sin(_age * 9.0) * 1.6


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	if kind == "lorry":
		InkArt.box(ink, Rect2(0, 616, width, 404), Color(0.4, 0.34, 0.3), 8.0)
		for i: int in int(width / 100.0):
			ink.draw_line(Vector2(i * 100.0, 618), Vector2(i * 100.0, 1018), Color(InkArt.INK, 0.35), 4.0)
		InkArt.box(ink, Rect2(-10, 1016, width + 20, 34), Color(0.75, 0.3, 0.18), 7.0)
		for i: int in int(width / 200.0) + 1:
			InkArt.box(ink, Rect2(i * 200.0 - 8, 540, 16, 84), Color(0.5, 0.52, 0.56), 4.0)
		ink.draw_line(Vector2(0, 552), Vector2(width, 552), InkArt.INK, 13.0)
		ink.draw_line(Vector2(0, 552), Vector2(width, 552), Color(0.62, 0.64, 0.7), 7.0)
		InkArt.box(ink, Rect2(width, 230, 560, 800), Color(0.75, 0.3, 0.18), 9.0)
		InkArt.box(ink, Rect2(width + 60, 300, 300, 200), Color(0.45, 0.6, 0.72), 7.0)
		return
	InkArt.box(ink, Rect2(0, 616, width, 480), Color(0.42, 0.44, 0.5), 8.0)
	for i: int in int(width / 80.0):
		ink.draw_line(Vector2(i * 80.0, 620), Vector2(i * 80.0 - 80, 1090), Color(InkArt.INK, 0.25), 4.0)
	for i: int in int(width / 60.0):
		ink.draw_colored_polygon(PackedVector2Array([Vector2(i * 60, 1040), Vector2(i * 60 + 30, 1040), Vector2(i * 60 + 14, 1066), Vector2(i * 60 - 16, 1066)]), Color(0.95, 0.75, 0.2))
	for y: float in [470.0, 545.0]:
		ink.draw_line(Vector2(0, y), Vector2(width, y), InkArt.INK, 13.0)
		ink.draw_line(Vector2(0, y), Vector2(width, y), Color(0.85, 0.65, 0.2), 7.0)
	for i: int in int(width / 240.0) + 1:
		InkArt.box(ink, Rect2(i * 240.0 - 9, 460, 18, 160), Color(0.85, 0.65, 0.2), 4.0)

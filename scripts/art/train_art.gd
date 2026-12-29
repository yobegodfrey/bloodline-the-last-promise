class_name TrainArt
extends Node2D
## A train that crosses the elevated line and throws moving light on the street below.

const SPEED: float = 1900.0
const CARS: int = 5
const CAR: float = 620.0

var ink: InkBatch = InkBatch.new()

var _left: float = 0.0


## Starts outside the view on the right and removes itself on the left.
static func pass_by(parent: Node, view_centre: float) -> void:
	var train: TrainArt = TrainArt.new()
	train.position = Vector2(view_centre + 1500.0, -14.0)
	train._left = view_centre - 1500.0 - CARS * CAR
	parent.add_child(train)


func _process(delta: float) -> void:
	position.x -= SPEED * delta
	if position.x < _left:
		queue_free()


## Drawn once; only its place changes.
func _draw() -> void:
	ink.begin(self)
	for i: int in CARS:
		var x: float = i * CAR
		InkArt.box(ink, Rect2(x, -96, CAR - 18, 122), Color(0.62, 0.62, 0.68), 7.0)
		ink.draw_rect(Rect2(x, -10, CAR - 18, 16), Color(0.75, 0.22, 0.2))
		for k: int in 6:
			InkArt.box(ink, Rect2(x + 26 + k * 98, -76, 68, 50), Color(1.0, 0.86, 0.5), 5.0)
			ink.draw_colored_polygon(PackedVector2Array([Vector2(x + 26 + k * 98, 60), Vector2(x + 94 + k * 98, 60), Vector2(x + 190 + k * 98, 900), Vector2(x - 60 + k * 98, 900)]), Color(1.0, 0.9, 0.55, 0.05))
	ink.flush()

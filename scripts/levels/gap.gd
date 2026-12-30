class_name Gap
extends Node2D
## A hole across the whole path: an alley between roofs, or open water. Jump it or ride a platform.
## Its position is the middle of the hole.

signal fell(gap: Gap)

## The feet may hang over the edge a little, which forgives late jumps.
const GRACE: float = 26.0
const RETURN_DISTANCE: float = 130.0

var ink: InkBatch = InkBatch.new()

@export var width: float = 240.0
@export_enum("alley", "water") var kind: String = "alley"

var player: Player

var _age: float = 0.0


func _ready() -> void:
	add_to_group(&"gaps")


func _physics_process(delta: float) -> void:
	_age += delta
	if kind == "water" and InkBatch.is_near_view(self, width * 0.5):
		queue_redraw()
	# Beams and planks may lead across.
	if player.is_airborne() or player.height > 1.0 or player.combat.health.is_dead() or absf(player.position.x - global_position.x) > width * 0.5 - GRACE:
		return
	for platform: MovingPlatform in get_tree().get_nodes_in_group(&"platforms"):
		if platform.carries(player.position):
			return
	fell.emit(self)


## Solid ground on the side nearest to `x`.
func get_return_point(x: float) -> Vector2:
	var side: float = -1.0 if x < global_position.x else 1.0
	return Vector2(global_position.x + side * (width * 0.5 + RETURN_DISTANCE), Ledge.PLANE_Y)


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var half: float = width * 0.5
	if kind == "water":
		ink.draw_rect(Rect2(-half, 520, width, 700), Color(0.08, 0.2, 0.3))
		for i: int in int(width / 34.0):
			var at: Vector2 = Vector2(-half + 20 + fmod(i * 173.0, width - 90.0), 560 + fmod(i * 97.0, 500.0))
			var drift: float = sin(_age * 1.6 + i) * 14.0
			ink.draw_line(at + Vector2(drift, 0), at + Vector2(46 + drift, 0), Color(0.55, 0.8, 0.9, 0.5), 5.0)
	else:
		ink.draw_rect(Rect2(-half, 518, width, 682), Color(0.05, 0.045, 0.09))
		for i: int in 5:
			ink.draw_rect(Rect2(-half + width * 0.2, 640 + i * 90, width * 0.14, 44), Color(1.0, 0.75, 0.35, 0.3))
			ink.draw_rect(Rect2(-half + width * 0.62, 690 + i * 90, width * 0.14, 44), Color(0.4, 0.5, 0.7, 0.25))
	for side: float in [-half, half]:
		ink.draw_line(Vector2(side, 612), Vector2(side, 1200), InkArt.INK, 9.0)
		ink.draw_line(Vector2(side - signf(side) * -7.0, 616), Vector2(side - signf(side) * -7.0, 1200), Color(1.0, 0.8, 0.25), 7.0)

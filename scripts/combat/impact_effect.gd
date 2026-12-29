class_name ImpactEffect
extends Node2D
## PLACEHOLDER burst drawn where a blow lands. Frees itself.

const LIFETIME: float = 0.18

var ink: InkBatch = InkBatch.new()

var color: Color = Color.WHITE
var radius: float = 50.0
var _time: float = 0.0


static func spawn(parent: Node, at: Vector2, new_color: Color, new_radius: float) -> void:
	var effect: ImpactEffect = ImpactEffect.new()
	effect.color = new_color
	effect.radius = new_radius
	effect.z_index = 50
	parent.add_child(effect)
	effect.global_position = at


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time >= LIFETIME:
		queue_free()


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var progress: float = clampf(_time / LIFETIME, 0.0, 1.0)
	var points: PackedVector2Array = []
	for i: int in 16:
		var length: float = radius * (0.5 + progress * 0.7) * (1.0 if i % 2 == 0 else 0.4)
		points.append(Vector2.from_angle(TAU * i / 16.0) * length)
	ink.draw_colored_polygon(points, Color(color, 1.0 - progress * 0.8))

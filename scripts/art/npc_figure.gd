class_name NpcFigure
extends Node2D
## A character who only stands in the scene.

@export var look_id: StringName = &"nia"
@export var size: float = 0.68
@export var facing: int = -1
@export var mood: StringName = &"happy"

var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_colored_polygon(FigureArt._oval(Vector2.ZERO, Vector2(44, 12) * size), Color(0, 0, 0, 0.4))
	var breath: float = sin(_time * 2.4)
	var pose: PackedFloat32Array = Pose.make({
		"drop": 1.0 + breath, "arm_f": 0.35 + breath * 0.05, "elbow_f": 1.5, "arm_b": 0.3, "elbow_b": 1.4, "leg_f": 0.08, "knee_f": 0.04,
		"leg_b": -0.1, "knee_b": 0.04, "head": breath * 0.03,
	})
	FigureArt.draw(self, Transform2D(0.0, Vector2(facing * size, size), 0.0, Vector2.ZERO), Cast.get_look(look_id), pose, &"", 0.0, mood)

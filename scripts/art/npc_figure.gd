class_name NpcFigure
extends Node2D
## A character who only stands in the scene.

var ink: InkBatch = InkBatch.new()

@export var look_id: StringName = &"nia"
@export var size: float = 0.68
@export var facing: int = -1
@export var mood: StringName = &"happy"
@export var weapon: StringName = &""

var _time: float = 0.0
var _blinker: Blinker = Blinker.new()


func _process(delta: float) -> void:
	_time += delta
	_blinker.update(delta)
	if InkBatch.is_near_view(self):
		queue_redraw()


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	ink.draw_colored_polygon(FigureArt._oval(Vector2.ZERO, Vector2(44, 12) * size), Color(0, 0, 0, 0.4))
	FigureArt.draw(ink, Transform2D(0.0, Vector2(facing * size, size), 0.0, Vector2.ZERO), Cast.get_look(look_id), _get_pose(), weapon, 0.0, _blinker.apply(mood))


func _get_pose() -> PackedFloat32Array:
	var breath: float = sin(_time * 2.4)
	return Pose.make({
		"drop": 1.0 + breath, "arm_f": 0.35 + breath * 0.05, "elbow_f": 1.5, "arm_b": 0.3, "elbow_b": 1.4, "leg_f": 0.08, "knee_f": 0.04,
		"leg_b": -0.1, "knee_b": 0.04, "head": breath * 0.03,
	})

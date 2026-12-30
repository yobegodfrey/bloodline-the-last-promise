class_name HoldZone
extends Node2D
## A stretch of ground that has to be held. Its bar fills only while Mabullet stands inside, so the enemies' best plan is to
## drive him out of it. Nothing that was filled is ever lost.

signal filled

const EDGE: Color = Color(0.45, 0.9, 1.0)

var ink: InkBatch = InkBatch.new()

var half: float = 320.0
## Seconds he has to spend inside.
var seconds: float = 25.0
var player: Player
var share: float = 0.0
## What stands in the middle, painted by the kits, or empty.
var thing: String = ""

var _age: float = 0.0


func _ready() -> void:
	position.y = Ledge.PLANE_Y - 1.0


func is_inside() -> bool:
	return absf(player.position.x - position.x) <= half and not player.combat.health.is_dead()


func _physics_process(delta: float) -> void:
	_age += delta
	if share < 1.0 and is_inside():
		share = minf(share + delta / seconds, 1.0)
		if share >= 1.0:
			filled.emit()
	queue_redraw()


func _draw() -> void:
	ink.begin(self)
	var color: Color = EDGE if is_inside() else Color(1.0, 0.75, 0.3)
	var beat: float = 0.5 + 0.5 * sin(_age * 5.0)
	ink.draw_rect(Rect2(-half, -10, half * 2.0, 34), Color(color, 0.1 + 0.08 * beat))
	ink.draw_rect(Rect2(-half, -10, half * 2.0 * share, 34), Color(color, 0.4))
	for side: float in [-1.0, 1.0]:
		var x: float = half * side
		ink.draw_line(Vector2(x, 28), Vector2(x, -78), InkArt.INK, 13.0)
		ink.draw_line(Vector2(x, 26), Vector2(x, -74), color, 6.0)
		InkArt.shape(ink, PackedVector2Array([Vector2(x, -76), Vector2(x - side * 52, -58), Vector2(x, -38)]), color, 4.0)
		if not is_inside():
			# Back in here.
			var tip: Vector2 = Vector2(x - side * (30.0 + beat * 22.0), -120)
			InkArt.shape(ink, PackedVector2Array([tip, tip + Vector2(side * 42, -24), tip + Vector2(side * 42, 24)]), Color(1.0, 0.75, 0.3), 5.0)
	if thing != "":
		if thing in InteriorKit.KINDS:
			InteriorKit.paint(ink, Vector2(0, -24), thing, 3, {"scale": 1.0}, [])
		else:
			StreetKit.paint(ink, Vector2(0, -24), thing, 3, SceneryStyle.new(), {}, [])
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)
	ink.flush()

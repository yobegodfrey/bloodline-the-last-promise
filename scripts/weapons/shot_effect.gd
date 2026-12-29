class_name ShotEffect
extends Node2D
## PLACEHOLDER muzzle flash and bullet trails. Frees itself.

const LIFETIME: float = 0.07

var ink: InkBatch = InkBatch.new()

var muzzle: Vector2
var ends: PackedVector2Array
var _time: float = 0.0


static func spawn(parent: Node, from: Vector2, to: PackedVector2Array) -> void:
	var effect: ShotEffect = ShotEffect.new()
	effect.muzzle = from
	effect.ends = to
	effect.z_index = 40
	parent.add_child(effect)


func _process(delta: float) -> void:
	_time += delta
	if _time >= LIFETIME:
		queue_free()


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var start: Vector2 = to_local(muzzle)
	for end: Vector2 in ends:
		ink.draw_line(start, to_local(end), Color(1.0, 0.9, 0.55, 0.7), 4.0)
	ink.draw_circle(start, 24.0, Color(1.0, 0.8, 0.3))
	ink.draw_circle(start, 12.0, Color.WHITE)

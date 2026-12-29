class_name RollingHazard
extends Node2D
## Something heavy crossing the path along one lane: a drum, a swinging container or a car.
## The lane is marked ahead of it. Drums can be jumped, the others only avoided by changing lane.

signal struck

## Half width, half depth, height that must be cleared, damage and lane length of each kind.
const KINDS: Dictionary = {
	"drum": [40.0, 26.0, 58.0, 7.0, 620.0],
	"container": [170.0, 70.0, 9999.0, 8.0, 1500.0],
	"car": [215.0, 62.0, 9999.0, 12.0, 1900.0],
}

var ink: InkBatch = InkBatch.new()

var kind: String = "drum"
## Positive rolls left, toward someone walking right.
var speed: float = 240.0
var lifetime: float = 5.0
var player: Player

var _age: float = 0.0
var _has_hit: bool = false


func _physics_process(delta: float) -> void:
	_age += delta
	position.x -= speed * delta
	if _age > lifetime:
		queue_free()
	if not _has_hit and _touches():
		_has_hit = true
		var hit: HitData = HitData.new()
		hit.damage = KINDS[kind][3] * GameSession.difficulty.enemy_damage
		hit.kind = HitData.Kind.HEAVY
		hit.knocks_down = kind != "drum"
		hit.knockback = Vector2(-420.0 * signf(speed), 0.0)
		hit.swing_id = HitData.next_swing_id()
		hit.source = self
		if player.combat.hurtbox.receive(hit) == Hurtbox.Result.HIT:
			struck.emit()
	queue_redraw()


func _touches() -> bool:
	var offset: Vector2 = (player.global_position - global_position).abs()
	return offset.x <= KINDS[kind][0] + 30.0 and offset.y <= KINDS[kind][1] + 14.0 and player.height < KINDS[kind][2]


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var depth: float = KINDS[kind][1]
	var lane: float = KINDS[kind][4]
	if not _has_hit or kind != "drum":
		ink.draw_rect(Rect2(-lane if speed > 0.0 else 0.0, -depth, lane, depth * 2.0), Color(EnemyVisual.DANGER_COLOR, 0.2))
	match kind:
		"container":
			ink.draw_line(Vector2(0, -1400), Vector2(0, -330), InkArt.INK, 9.0)
			ink.draw_line(Vector2(-150, -230), Vector2(0, -330), InkArt.INK, 7.0)
			ink.draw_line(Vector2(150, -230), Vector2(0, -330), InkArt.INK, 7.0)
			PropArt.paint(ink, Transform2D(0.0, Vector2(0, -22 + sin(_age * 5.0) * 6.0)), "container", false)
		"car":
			PropArt.paint(ink, Transform2D(0.0, Vector2(-1.0 if speed > 0.0 else 1.0, 1.0), 0.0, Vector2(0, 40)), "car", false)
		_:
			_draw_drum()
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_drum() -> void:
	ink.draw_colored_polygon(FigureArt._oval(Vector2.ZERO, Vector2(52, 14)), Color(0, 0, 0, 0.45))
	ink.draw_set_transform(Vector2(0, -34), -_age * speed / 34.0)
	ink.draw_circle(Vector2.ZERO, 38.0, InkArt.INK)
	ink.draw_circle(Vector2.ZERO, 33.0, Color(0.42, 0.47, 0.55))
	ink.draw_circle(Vector2.ZERO, 20.0, Color(0.33, 0.37, 0.45))
	ink.draw_line(Vector2(-30, 0), Vector2(30, 0), InkArt.INK, 5.0)
	ink.draw_line(Vector2(0, -30), Vector2(0, 30), InkArt.INK, 5.0)
	ink.draw_set_transform(Vector2.ZERO)

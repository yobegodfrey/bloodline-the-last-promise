class_name RollingHazard
extends Node2D
## Something heavy crossing the path: a drum, swinging cargo or a car. The ground ahead of it is marked.
## All of them can be jumped, or watched from something high enough. Only the timing differs.

signal struck

## Half width, half the height of the marking, height that must be cleared, damage and length of the marking.
const KINDS: Dictionary = {
	"drum": [40.0, 14.0, 58.0, 7.0, 620.0],
	"container": [105.0, 16.0, 96.0, 8.0, 1500.0],
	"car": [140.0, 16.0, 96.0, 12.0, 1900.0],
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
	return absf(player.global_position.x - global_position.x) <= KINDS[kind][0] + 26.0 and player.height < KINDS[kind][2]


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
			ink.draw_line(Vector2(0, -1400), Vector2(0, -190), InkArt.INK, 9.0)
			ink.draw_line(Vector2(-96, -112), Vector2(0, -190), InkArt.INK, 7.0)
			ink.draw_line(Vector2(96, -112), Vector2(0, -190), InkArt.INK, 7.0)
			ink.draw_set_transform(Vector2(0, -6 + sin(_age * 5.0) * 5.0))
			LedgeArt.paint(ink, &"container", 210.0, 104.0)
		"car":
			PropArt.paint(ink, Transform2D(0.0, Vector2(-0.72 if speed > 0.0 else 0.72, 0.72), 0.0, Vector2(0, 14)), "car", false)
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

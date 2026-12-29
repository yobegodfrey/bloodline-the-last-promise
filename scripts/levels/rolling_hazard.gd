class_name RollingHazard
extends Node2D
## A drum that rolls down the street. Jump over it or step aside.

signal struck

const HALF_WIDTH: float = 40.0
const HALF_DEPTH: float = 26.0
const HEIGHT: float = 58.0
const LIFETIME: float = 5.0
const DAMAGE: float = 7.0
## Length of the lane marking ahead of it.
const LANE: float = 620.0

var speed: float = 240.0
var player: Player

var _age: float = 0.0
var _has_hit: bool = false


func _physics_process(delta: float) -> void:
	_age += delta
	position.x -= speed * delta
	if _age > LIFETIME:
		queue_free()
	if not _has_hit and _touches():
		_has_hit = true
		var hit: HitData = HitData.new()
		hit.damage = DAMAGE * GameSession.difficulty.enemy_damage
		hit.kind = HitData.Kind.HEAVY
		hit.knockback = Vector2(-420.0, 0.0)
		hit.swing_id = HitData.next_swing_id()
		hit.source = self
		if player.combat.hurtbox.receive(hit) == Hurtbox.Result.HIT:
			struck.emit()
	queue_redraw()


func _touches() -> bool:
	var offset: Vector2 = (player.global_position - global_position).abs()
	return offset.x <= HALF_WIDTH + 30.0 and offset.y <= HALF_DEPTH + 14.0 and player.height < HEIGHT


func _draw() -> void:
	if not _has_hit:
		draw_rect(Rect2(-LANE, -HALF_DEPTH, LANE, HALF_DEPTH * 2.0), Color(EnemyVisual.DANGER_COLOR, 0.2))
	draw_colored_polygon(FigureArt._oval(Vector2.ZERO, Vector2(52, 14)), Color(0, 0, 0, 0.45))
	draw_set_transform(Vector2(0, -34), -_age * speed / 34.0)
	draw_circle(Vector2.ZERO, 38.0, InkArt.INK)
	draw_circle(Vector2.ZERO, 33.0, Color(0.42, 0.47, 0.55))
	draw_circle(Vector2.ZERO, 20.0, Color(0.33, 0.37, 0.45))
	draw_line(Vector2(-30, 0), Vector2(30, 0), InkArt.INK, 5.0)
	draw_line(Vector2(0, -30), Vector2(0, 30), InkArt.INK, 5.0)
	draw_set_transform(Vector2.ZERO)

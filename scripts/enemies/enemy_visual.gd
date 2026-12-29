class_name EnemyVisual
extends Node2D
## PLACEHOLDER. Draws an enemy and its warnings. Yellow warnings can be parried, red ones cannot.

const PARRY_COLOR: Color = Color(1.0, 0.85, 0.2)
const DANGER_COLOR: Color = Color(1.0, 0.2, 0.12)

@export var enemy: Enemy

var _flinch: float = 0.0
var _clock: float = 0.0


func _ready() -> void:
	enemy.get_node("Health").damaged.connect(func(_hit: HitData, _amount: float) -> void: _flinch = 1.0)


func _process(delta: float) -> void:
	_clock += delta
	_flinch = maxf(_flinch - delta * 5.0, 0.0)
	queue_redraw()


func _draw() -> void:
	var scale_by: float = enemy.data.size
	draw_circle(Vector2.ZERO, 38.0 * scale_by, Color(0, 0, 0, 0.3))
	var warning: bool = enemy.state == Enemy.State.WINDUP
	if warning:
		_draw_ground_warning()
	var tint: Color = (enemy.get_phase().color if enemy is Boss else enemy.data.color).lerp(Color.WHITE, _flinch * 0.7)
	if warning:
		tint = tint.lerp(_get_warning_color(), 0.35 + 0.25 * sin(_clock * 22.0))
	_draw_body(tint, scale_by)
	draw_set_transform(Vector2.ZERO)
	_draw_overhead(scale_by)


func _draw_body(tint: Color, scale_by: float) -> void:
	var tilt: float = 0.0
	var arm: Vector2 = Vector2(58, -135)
	var step: float = sin(_clock * 11.0) * clampf(enemy.velocity.length() / 200.0, 0.0, 1.0) * 26.0
	match enemy.state:
		Enemy.State.WINDUP:
			arm = Vector2(-48, -185)
			tilt = -0.12
			if enemy.attack.move.kind == EnemyMove.Kind.SHOT:
				arm = Vector2(80, -128)
				tilt = 0.0
		Enemy.State.STRIKE:
			arm = Vector2(115, -128)
			tilt = 0.15
		Enemy.State.RECOVER:
			arm = Vector2(60, -70)
			tilt = 0.22
		Enemy.State.BLOCK:
			arm = Vector2(36, -190)
		Enemy.State.STAGGER:
			arm = Vector2(-30, -90)
			tilt = -0.32
		Enemy.State.DODGE:
			tilt = -0.45
		Enemy.State.SCRIPTED:
			arm = Vector2(40, -235)
		Enemy.State.KNOCKDOWN, Enemy.State.DEAD:
			tilt = -PI * 0.5 * minf(enemy.time / 0.15 if enemy.height <= 0.0 else 1.0, 1.0)
		Enemy.State.GETUP:
			tilt = -PI * 0.5 * (1.0 - enemy.time / Enemy.GETUP_TIME)
	var base: Vector2 = Vector2(randf_range(-5, 5) * _flinch, -enemy.height)
	var side: float = enemy.facing
	# Everything is drawn facing right and mirrored, including the tilt.
	draw_set_transform_matrix(Transform2D(0.0, Vector2(side * scale_by, scale_by), 0.0, base) * Transform2D(tilt, Vector2.ZERO))
	var alpha: float = 1.0
	if enemy.state == Enemy.State.DEAD:
		alpha = clampf((Enemy.DEAD_TIME - enemy.time) * 2.0, 0.0, 1.0)
	tint.a = alpha
	var dark: Color = tint.darkened(0.35)
	draw_line(Vector2(0, -88), Vector2(-14 - step, 0), dark, 22.0)
	draw_line(Vector2(0, -88), Vector2(14 + step, 0), dark, 22.0)
	draw_line(Vector2(0, -78), Vector2(0, -168), tint, 56.0)
	draw_circle(Vector2(2, -190), 25.0, tint.lightened(0.15))
	draw_circle(Vector2(25, -188), 6.0, tint.lightened(0.15))
	draw_line(Vector2(0, -150), arm, dark, 18.0)
	if enemy.data.weapon_length > 0.0:
		var angle: Vector2 = Vector2.RIGHT if enemy.data.slot == EnemyData.Slot.RANGED else Vector2(0.8, -0.6)
		if enemy.state == Enemy.State.STRIKE:
			angle = Vector2.RIGHT
		draw_line(arm, arm + angle * enemy.data.weapon_length, Color(0.8, 0.83, 0.9, alpha), 9.0)
	if enemy.health.armour > 0.0:
		draw_rect(Rect2(-32, -170, 64, 84), Color(0.75, 0.8, 0.9, alpha), false, 8.0)
	if enemy.shield_left > 0.0:
		var open: bool = enemy.is_attacking() or enemy.state == Enemy.State.STAGGER
		var cracked: float = 1.0 - enemy.shield_left / enemy.data.shield
		draw_rect(Rect2(-46 if open else 38, -178, 16, 150), Color(0.55, 0.65, 0.8, alpha).lerp(Color(0.8, 0.35, 0.3), cracked))


func _get_warning_color() -> Color:
	return PARRY_COLOR if enemy.attack.move.can_parry else DANGER_COLOR


## Marks the area about to be hit, filling up as the blow approaches.
func _draw_ground_warning() -> void:
	var move: EnemyMove = enemy.attack.move
	var progress: float = enemy.attack.get_warning_progress()
	var color: Color = _get_warning_color()
	if move.kind == EnemyMove.Kind.SHOT:
		draw_line(Vector2.ZERO, enemy.attack.direction * 800.0, Color(color, 0.15 + 0.45 * progress), 6.0)
		return
	var depth: float = move.attack.depth_reach
	var length: float = move.reach
	if move.kind == EnemyMove.Kind.CHARGE:
		length += move.attack.lunge * move.attack.active
	var left: float = -length if move.attack.both_sides or enemy.facing < 0 else 0.0
	var right: float = length if move.attack.both_sides or enemy.facing > 0 else 0.0
	draw_rect(Rect2(left, -depth, right - left, depth * 2.0), Color(color, 0.16))
	draw_rect(Rect2(left * progress, -depth, (right - left) * progress, depth * 2.0), Color(color, 0.26))


func _draw_overhead(scale_by: float) -> void:
	var top: float = -232.0 * scale_by - enemy.height
	if enemy.state == Enemy.State.WINDUP:
		# Shape as well as colour tells the two warnings apart.
		var at: Vector2 = Vector2(0, top - 34)
		if enemy.attack.move.can_parry:
			draw_circle(at, 22.0, PARRY_COLOR)
		else:
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -30), at + Vector2(30, 22), at + Vector2(-30, 22)]), DANGER_COLOR)
		draw_string(ThemeDB.fallback_font, at + Vector2(-20, 13), "!", HORIZONTAL_ALIGNMENT_CENTER, 40, 38, Color.BLACK)
	elif enemy.state == Enemy.State.ALERT:
		draw_string(ThemeDB.fallback_font, Vector2(-30, top - 12), "!", HORIZONTAL_ALIGNMENT_CENTER, 60, 48, Color.WHITE)
	if enemy.data.shows_boss_bar or enemy.health.is_dead():
		return
	draw_rect(Rect2(-46, top, 92, 8), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(-46, top, 92 * enemy.health.current / enemy.health.maximum, 8), Color(0.9, 0.25, 0.2))

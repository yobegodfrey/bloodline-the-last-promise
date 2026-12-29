class_name EnemyVisual
extends Node2D
## Draws an enemy and its warnings. Yellow warnings can be parried, red ones cannot.

const PARRY_COLOR: Color = Color(1.0, 0.85, 0.2)
const DANGER_COLOR: Color = Color(1.0, 0.2, 0.12)
const WEAPONS: Dictionary = {
	&"gunman": &"pistol", &"assassin": &"knife", &"elite_fighter": &"machete", &"mini_boss": &"pipe", &"street_enforcer": &"chain",
	&"shield_bearer": &"", &"bruiser": &"", &"street_fighter": &"",
}

var ink: InkBatch = InkBatch.new()

@export var enemy: Enemy

var _flinch: float = 0.0
var _clock: float = 0.0
var _phase: float = 0.0
var _pose: PackedFloat32Array = Pose.make()
var _look: FigureLook
var _weapon: StringName = &""
var _was_up: bool = false


func _ready() -> void:
	_look = Cast.get_look(enemy.data.id, enemy.outfit)
	_weapon = enemy.data.weapon if enemy.data.weapon != &"" else WEAPONS.get(enemy.data.id, &"")
	_clock = randf() * 5.0
	enemy.get_node("Health").damaged.connect(func(_hit: HitData, _amount: float) -> void: _flinch = 1.0)


func _process(delta: float) -> void:
	_clock += delta
	_phase += delta * clampf(enemy.velocity.length() / 26.0, 0.0, 19.0)
	_flinch = maxf(_flinch - delta * 5.0, 0.0)
	if _was_up and enemy.height <= 0.0:
		ImpactEffect.spawn(enemy.get_parent(), enemy.global_position, ImpactEffect.Style.DUST, Color(0.8, 0.78, 0.8), 60.0 * enemy.data.size)
	_was_up = enemy.height > 0.0
	var speed: float = 36.0 if enemy.state in [Enemy.State.STRIKE, Enemy.State.STAGGER] else 13.0
	_pose = Pose.blend(_pose, _get_pose(), 1.0 - exp(-speed * delta))
	# The Performance profile changes poses 30 times a second. Movement stays at full rate.
	var skips: bool = SettingsManager.get_value(&"performance_mode") and (Engine.get_process_frames() + get_instance_id()) % 2 == 0
	if not skips and InkBatch.is_near_view(self, 260.0):
		queue_redraw()


func _get_pose() -> PackedFloat32Array:
	if enemy.state == Enemy.State.PATROL and enemy.velocity.length() <= 40.0:
		# Unaware: weight on one leg, weapon down.
		return Pose.make({"drop": 2.0, "lean": -0.04, "head": 0.25 * sin(_clock * 0.9), "arm_f": 0.15, "elbow_f": 0.35, "arm_b": 0.1, "elbow_b": 0.5, "leg_f": 0.16, "knee_f": 0.05, "leg_b": -0.12, "weapon": 1.3})
	match enemy.state:
		Enemy.State.WINDUP:
			return _get_windup()
		Enemy.State.STRIKE:
			match enemy.attack.move.kind:
				EnemyMove.Kind.LOB:
					return Pose.make({"lean": 0.3, "arm_f": 2.0, "elbow_f": 0.1, "arm_b": -0.4, "leg_f": 0.7, "knee_f": 0.4, "leg_b": -0.6})
				EnemyMove.Kind.SHOT:
					return Pose.make({"arm_f": 1.75, "elbow_f": 0.0, "weapon": -0.2, "arm_b": 1.1, "leg_f": 0.4, "leg_b": -0.45})
				EnemyMove.Kind.SLAM:
					return Pose.make({"lean": 0.75, "drop": 34.0, "arm_f": 0.7, "elbow_f": 0.0, "arm_b": 0.6, "elbow_b": 0.0, "leg_f": 0.9, "knee_f": 1.4, "leg_b": -0.6, "weapon": 0.8})
				EnemyMove.Kind.CHARGE:
					return Pose.stride(_phase, 1.0, 0.65)
			if _is_kick():
				return Pose.make({"lean": -0.5, "head": 0.3, "leg_f": 1.62, "knee_f": 0.0, "leg_b": -0.12, "knee_b": 0.15, "arm_f": -0.5, "elbow_f": 1.0, "arm_b": 0.9, "elbow_b": 1.0})
			return Pose.make({"lean": 0.35, "arm_f": 1.6, "elbow_f": 0.0, "weapon": 0.1, "leg_f": 0.85, "knee_f": 0.7, "leg_b": -0.75, "knee_b": 0.1, "arm_b": -0.5})
		Enemy.State.RECOVER:
			return Pose.make({"lean": 0.5, "head": 0.25, "arm_f": 0.25, "elbow_f": 0.3, "arm_b": 0.1, "elbow_b": 0.4, "drop": 16.0, "leg_f": 0.7, "knee_f": 0.8, "weapon": 1.2})
		Enemy.State.BLOCK:
			return Pose.make({"lean": -0.1, "arm_f": 1.5, "elbow_f": 1.4, "arm_b": 1.6, "elbow_b": 1.3, "drop": 14.0, "leg_f": 0.55, "knee_f": 0.6, "weapon": -1.4})
		Enemy.State.STAGGER:
			return Pose.make({"lean": -0.45, "head": -0.4, "arm_f": -0.4, "elbow_f": 0.4, "arm_b": -0.7, "elbow_b": 0.3, "leg_f": 0.5, "knee_f": 0.5, "weapon": 1.8})
		Enemy.State.DODGE:
			return Pose.make({"lean": -0.6, "drop": 26.0, "leg_f": 1.0, "knee_f": 0.6, "leg_b": -0.2, "knee_b": 1.2, "arm_f": 1.0})
		Enemy.State.SCRIPTED:
			return Pose.make({"lean": -0.12, "head": -0.15, "arm_f": 2.7, "elbow_f": 0.3, "arm_b": 2.5, "elbow_b": 0.4, "leg_f": 0.45, "leg_b": -0.45, "weapon": -1.5})
		Enemy.State.KNOCKDOWN, Enemy.State.DEAD:
			if enemy.state == Enemy.State.DEAD and enemy.data.is_boss and enemy.height <= 0.0 and enemy.time < 0.75:
				return Pose.make({"drop": 50.0, "leg_f": 1.5, "knee_f": 2.0, "leg_b": 0.2, "knee_b": 1.9, "lean": 0.4, "head": 0.5, "arm_f": 0.2, "elbow_f": 0.1, "weapon": 1.4})
			return Pose.make({"root": -PI * 0.5, "root_y": -18.0, "arm_f": 0.9, "elbow_f": 0.2, "arm_b": -0.6, "leg_f": 0.5, "knee_f": 0.7, "leg_b": 0.0, "drop": 0.0, "weapon": 0.6})
	if enemy.velocity.length() > 40.0:
		var fast: bool = enemy.velocity.length() > enemy.data.walk_speed * 1.2
		return Pose.stride(_phase, 0.85 if fast else 0.45, 0.25 if fast else 0.06)
	if enemy.data.size > 1.2:
		# The heavy ones stand wide with their arms out.
		return Pose.make({"drop": 14.0 + sin(_clock * 2.0) * 2.5, "lean": 0.14, "arm_f": 0.5 + sin(_clock * 2.0) * 0.06, "elbow_f": 0.8, "arm_b": -0.15, "elbow_b": 0.9, "leg_f": 0.5, "knee_f": 0.4, "leg_b": -0.45})
	if enemy.data.id in [&"assassin", &"duelist", &"razor"]:
		return Pose.make({"drop": 24.0 + sin(_clock * 4.0) * 2.0, "lean": 0.38, "head": -0.25, "arm_f": 1.1, "elbow_f": 0.8, "arm_b": -0.7, "elbow_b": 0.5, "leg_f": 0.95, "knee_f": 1.2, "leg_b": -0.55, "knee_b": 0.6, "weapon": -0.3})
	return Pose.make({"drop": 6.0 + sin(_clock * 3.0) * 2.0, "arm_f": 0.75 + sin(_clock * 3.0) * 0.05, "elbow_f": 1.5, "arm_b": 0.6, "elbow_b": 1.6})


## Blows that knock down are kicks, unless a heavy weapon does the work.
func _is_kick() -> bool:
	var move: EnemyMove = enemy.attack.move
	return move.kind == EnemyMove.Kind.MELEE and move.attack.knocks_down and not _weapon in [&"hook", &"cleaver", &"chain"] and enemy.data.size <= 1.25


func _get_windup() -> PackedFloat32Array:
	var tremble: float = sin(_clock * 40.0) * 0.03
	match enemy.attack.move.kind:
		EnemyMove.Kind.LOB:
			return Pose.make({"lean": -0.35, "arm_f": -2.4 + tremble, "elbow_f": 0.8, "arm_b": 1.4, "elbow_b": 0.2, "leg_f": 0.5, "leg_b": -0.6, "knee_b": 0.5})
		EnemyMove.Kind.SHOT:
			return Pose.make({"arm_f": 1.57 + tremble * 0.4, "elbow_f": 0.0, "weapon": 0.0, "arm_b": 1.1, "elbow_b": 0.7, "leg_f": 0.4, "leg_b": -0.4})
		EnemyMove.Kind.SLAM:
			return Pose.make({"lean": -0.3, "arm_f": 2.9 + tremble, "elbow_f": 0.4, "arm_b": 2.8, "elbow_b": 0.5, "leg_f": 0.5, "leg_b": -0.5, "weapon": -1.7})
		EnemyMove.Kind.CHARGE:
			return Pose.make({"lean": 0.6 + tremble, "drop": 30.0, "leg_f": 0.95, "knee_f": 1.4, "leg_b": -0.7, "knee_b": 0.5, "arm_f": -0.5, "arm_b": -0.7, "weapon": 1.5})
	if _is_kick():
		return Pose.make({"lean": -0.12 + tremble, "leg_f": 1.5, "knee_f": 2.0, "leg_b": -0.1, "knee_b": 0.3, "arm_f": 0.9, "elbow_f": 1.4, "arm_b": 0.7, "elbow_b": 1.4})
	return Pose.make({"lean": -0.25, "arm_f": -1.1 + tremble, "elbow_f": 1.3, "arm_b": 0.9, "leg_f": 0.45, "leg_b": -0.55, "knee_b": 0.5, "weapon": -2.2})


func _draw() -> void:
	ink.keeps_text_on_top = true
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var size: float = enemy.data.size
	ink.draw_set_transform_matrix(Transform2D(0.0, Vector2(1.0, 0.3), 0.0, Vector2.ZERO))
	ink.draw_circle(Vector2.ZERO, 50.0 * size, Color(0, 0, 0, 0.42))
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)
	var warning: bool = enemy.state == Enemy.State.WINDUP
	if warning:
		_draw_ground_warning()
	if enemy is Boss and enemy.phase_index > 0:
		InkArt.glow(ink, Vector2(0, -130), 190.0 + sin(_clock * 8.0) * 14.0, Color(1.0, 0.25, 0.1, 0.4))
	var alpha: float = clampf((Enemy.DEAD_TIME - enemy.time) * 2.5, 0.0, 1.0) if enemy.state == Enemy.State.DEAD else 1.0
	self_modulate.a = alpha
	var jolt: Vector2 = Vector2(randf_range(-6, 6) * _flinch, -enemy.height)
	var base: Transform2D = Transform2D(0.0, Vector2(enemy.facing * size, size), 0.0, jolt)
	var pulse: float = 0.18 + 0.18 * sin(_clock * 22.0) if warning else 0.0
	var mood: StringName = &"shocked" if enemy.state in [Enemy.State.STAGGER, Enemy.State.KNOCKDOWN] else &"angry"
	if enemy is Boss:
		if enemy.get_phase().has_ghosts and enemy.state in [Enemy.State.STRIKE, Enemy.State.WINDUP]:
			_draw_ghosts()
	FigureArt.draw(ink, base, _look, _pose, _weapon, maxf(_flinch * 0.75, pulse), mood)
	if enemy.health.armour > 0.0:
		ink.draw_set_transform_matrix(base * Transform2D(_pose[Pose.LEAN], Vector2(0, -FigureArt.HIP_HEIGHT + _pose[Pose.HIP_DROP])))
		InkArt.shape(ink, PackedVector2Array([Vector2(-26, -70), Vector2(30, -72), Vector2(26, -20), Vector2(4, -6), Vector2(-20, -20)]), Color(0.72, 0.78, 0.88), 4.0)
		ink.draw_line(Vector2(4, -70), Vector2(4, -10), InkArt.INK, 3.0)
	if enemy.shield_left > 0.0:
		_draw_shield(base)
	if enemy is Boss and enemy.get_phase().holds_cover and absf(enemy.position.x - enemy.cover_spot.x) < Boss.COVER_DISTANCE:
		PropArt.paint(ink, Transform2D(0.0, Vector2(enemy.facing * 90.0, 14.0)), "barricade", false)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)
	_draw_overhead(size)


## Echoes behind a move that copies Ghost Fury.
func _draw_ghosts() -> void:
	for i: int in 3:
		ink.draw_set_transform_matrix(Transform2D(0.0, Vector2(sin(_clock * 21.0 + i * 2.1) * 120.0, 0.0)))
		ink.draw_colored_polygon(PackedVector2Array([
			Vector2(-22, 0), Vector2(-30, -150), Vector2(-14, -212), Vector2(16, -212), Vector2(32, -150), Vector2(22, 0),
		]), Color(1.0, 0.3, 0.35, 0.26))
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_shield(base: Transform2D) -> void:
	var open: bool = enemy.is_attacking() or enemy.state == Enemy.State.STAGGER
	ink.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(-52 if open else 50, -96)))
	var damage: float = 1.0 - enemy.shield_left / maxf(enemy.shield_full, 1.0)
	InkArt.shape(ink, PackedVector2Array([
		Vector2(-9, -88), Vector2(14, -78), Vector2(20, 0), Vector2(14, 72), Vector2(-9, 84), Vector2(-3, 0),
	]), Color(0.5, 0.6, 0.72).lerp(Color(0.7, 0.4, 0.35), damage), 4.5)
	ink.draw_line(Vector2(5, -70), Vector2(8, 66), Color(1, 1, 1, 0.35), 4.0)
	if damage > 0.0:
		ink.draw_polyline(PackedVector2Array([Vector2(16, -50), Vector2(4, -22), Vector2(14, 4), Vector2(2, 34)]), InkArt.INK, 3.5)


func _get_warning_color() -> Color:
	return PARRY_COLOR if enemy.attack.move.can_parry else DANGER_COLOR


## Marks the area about to be hit, filling up as the blow approaches.
func _draw_ground_warning() -> void:
	var move: EnemyMove = enemy.attack.move
	var progress: float = enemy.attack.get_warning_progress()
	var color: Color = _get_warning_color()
	if move.kind == EnemyMove.Kind.LOB:
		return
	if move.kind == EnemyMove.Kind.SHOT:
		ink.draw_line(Vector2.ZERO, enemy.attack.direction * 800.0, Color(color, 0.25 + 0.5 * progress), 7.0)
		return
	var depth: float = move.attack.depth_reach
	var length: float = move.reach
	if move.kind == EnemyMove.Kind.CHARGE:
		length += move.attack.lunge * move.attack.active
	var left: float = -length if move.attack.both_sides or enemy.facing < 0 else 0.0
	var right: float = length if move.attack.both_sides or enemy.facing > 0 else 0.0
	ink.draw_rect(Rect2(left, -depth, right - left, depth * 2.0), Color(color, 0.16))
	ink.draw_rect(Rect2(left * progress, -depth, (right - left) * progress, depth * 2.0), Color(color, 0.28))
	ink.draw_rect(Rect2(left, -depth, right - left, depth * 2.0), Color(color, 0.7), false, 3.0)


func _draw_overhead(size: float) -> void:
	var top: float = -240.0 * size - enemy.height
	if enemy.state == Enemy.State.WINDUP:
		# Shape as well as colour tells the two warnings apart.
		var at: Vector2 = Vector2(0, top - 34)
		if enemy.attack.move.can_parry:
			ink.draw_circle(at, 26.0, InkArt.INK)
			ink.draw_circle(at, 22.0, PARRY_COLOR)
		else:
			InkArt.shape(ink, PackedVector2Array([at + Vector2(0, -34), at + Vector2(34, 24), at + Vector2(-34, 24)]), DANGER_COLOR, 5.0)
		ink.draw_string(ThemeDB.fallback_font, at + Vector2(-20, 14), "!", HORIZONTAL_ALIGNMENT_CENTER, 40, 38, Color.BLACK)
	elif enemy.state == Enemy.State.ALERT:
		InkArt.text(ink, Vector2(0, top - 12), "!", 48, Color.WHITE, 10, 60.0)
	if enemy.data.shows_boss_bar or enemy.health.is_dead():
		return
	ink.draw_rect(Rect2(-49, top - 3, 98, 14), InkArt.INK)
	ink.draw_rect(Rect2(-46, top, 92 * enemy.health.current / enemy.health.maximum, 8), Color(0.95, 0.28, 0.22))

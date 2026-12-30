class_name HazardZone
extends Node2D
## A marked area that turns dangerous in a fixed rhythm: rest, warning, danger. On Easy only Mabullet is hurt by it. From
## Medium on it hurts everyone in a fight, so it can be used against them.

signal struck

enum Phase { REST, WARNING, DANGER }

## Damage repeats this often while someone stays inside.
const REPEAT: float = 0.8
## What it does to the others, before their toughness is added.
const CROWD_DAMAGE: float = 15.0
const CROWD_STAGGER: float = 70.0
const EDGE: Color = Color(1.0, 0.75, 0.2)

var ink: InkBatch = InkBatch.new()

@export_enum("steam", "laser", "current", "fire", "bullets", "press") var kind: String = "steam"
## Half the width of the area, and half the height of its marking on the floor.
@export var half: Vector2 = Vector2(70, 60)
@export var rest_time: float = 1.8
@export var warning_time: float = 0.9
@export var danger_time: float = 1.0
## Shifts the rhythm, so neighbours take turns.
@export var offset: float = 0.0
@export var damage: float = 9.0
## Jumping higher than this clears it.
@export var clear_height: float = 400.0
@export var is_enabled: bool = true:
	set(value):
		is_enabled = value
		queue_redraw()

var player: Player
var phase: Phase = Phase.REST

var _age: float = 0.0
var _wait: float = 0.0
var _share: float = 0.0
var _drawn_phase: Phase = Phase.REST
var _crowd_wait: float = 0.0


func _ready() -> void:
	add_to_group(&"hazards")
	_age = offset


func _physics_process(delta: float) -> void:
	if not is_enabled:
		phase = Phase.REST
		return
	_age += delta
	_wait = maxf(_wait - delta, 0.0)
	var time: float = fmod(_age, rest_time + warning_time + danger_time)
	var before: Phase = phase
	if time < rest_time:
		phase = Phase.REST
		_share = 0.0
	elif time < rest_time + warning_time:
		phase = Phase.WARNING
		_share = (time - rest_time) / warning_time
	else:
		phase = Phase.DANGER
		_share = 1.0
	if phase == Phase.DANGER and before != Phase.DANGER and _is_near():
		AudioManager.play_at({"steam": &"steam", "laser": &"zap", "current": &"zap", "fire": &"steam", "bullets": &"rifle", "press": &"slam"}[kind], global_position, -5.0)
	if phase == Phase.DANGER and _wait <= 0.0 and holds(player.global_position) and player.height < clear_height:
		_wait = REPEAT
		_strike()
	_crowd_wait = maxf(_crowd_wait - delta, 0.0)
	if phase == Phase.DANGER and _crowd_wait <= 0.0 and GameSession.difficulty.level > 0:
		_strike_others()
	# At rest it looks the same in every frame, once it has been drawn at rest.
	if (phase != Phase.REST or _drawn_phase != Phase.REST or kind == "press") and InkBatch.is_near_view(self, half.x + 200.0):
		_drawn_phase = phase
		queue_redraw()


## Everyone walks on one line, so only the distance along it counts.
func holds(point: Vector2, margin: float = 0.0) -> bool:
	return absf(point.x - global_position.x) <= half.x + margin


## True when entering now would be a mistake.
func is_threatening() -> bool:
	return is_enabled and phase != Phase.REST


## Seconds of rest left before the next warning.
func get_safe_time() -> float:
	return maxf(rest_time - fmod(_age, rest_time + warning_time + danger_time), 0.0)


func _is_near() -> bool:
	return absf(player.global_position.x - global_position.x) < 1100.0 + half.x


func _strike() -> void:
	var hit: HitData = HitData.new()
	hit.damage = damage * GameSession.difficulty.enemy_damage
	hit.kind = HitData.Kind.HEAVY
	# Pushed back out the nearer way, never through to the next danger.
	var side: float = 1.0 if player.global_position.x >= global_position.x else -1.0
	hit.knockback = Vector2(side * 420.0, 0.0) if half.x < 400.0 else Vector2.ZERO
	hit.swing_id = HitData.next_swing_id()
	hit.source = self
	if player.combat.hurtbox.receive(hit) == Hurtbox.Result.HIT:
		struck.emit()



## Guards who have not noticed him know their way round. In a fight nobody looks where he steps.
func _strike_others() -> void:
	_crowd_wait = REPEAT
	for box: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		var enemy: Enemy = box.get_parent() as Enemy
		if enemy == null or not enemy.is_aware or enemy.data.is_boss or enemy.health.is_dead() or enemy.height >= clear_height or not holds(enemy.global_position):
			continue
		var is_his_work: bool = enemy.state in [Enemy.State.KNOCKDOWN, Enemy.State.LAUNCHED, Enemy.State.STAGGER]
		var hit: HitData = HitData.new()
		hit.damage = CROWD_DAMAGE
		hit.stagger = CROWD_STAGGER
		hit.kind = HitData.Kind.HEAVY
		hit.hits_downed = true
		hit.move = &"environment"
		hit.swing_id = HitData.next_swing_id()
		hit.source = self
		if box.receive(hit) == Hurtbox.Result.HIT and is_his_work:
			player.combat.credit_environment(box, hit, "TRAP")


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var area: Rect2 = Rect2(-half, half * 2.0)
	if not is_enabled:
		return
	ink.draw_rect(area, Color(EDGE, 0.1))
	ink.draw_rect(area, Color(EDGE, 0.55), false, 3.0)
	if phase == Phase.WARNING:
		ink.draw_rect(Rect2(area.position, Vector2(area.size.x * _share, area.size.y)), Color(EnemyVisual.DANGER_COLOR, 0.3))
		InkArt.text(ink, Vector2(0, -half.y - 96), "!", 62, EnemyVisual.DANGER_COLOR, 12, 80.0)
	if phase == Phase.DANGER:
		ink.draw_rect(area, Color(EnemyVisual.DANGER_COLOR, 0.34))
	match kind:
		"steam":
			_draw_steam()
		"laser":
			_draw_laser()
		"current":
			_draw_current()
		"fire":
			_draw_fire()
		"press":
			_draw_press()
		"bullets":
			if phase == Phase.DANGER:
				for i: int in 9:
					var x: float = -half.x + fmod(i * 397.0 + _age * 3600.0, half.x * 2.0)
					var y: float = sin(i * 12.9) * half.y * 0.8 - 110.0
					ink.draw_line(Vector2(x, y), Vector2(x + 130, y), Color(1.0, 0.85, 0.4), 7.0)


func _draw_steam() -> void:
	InkArt.box(ink, Rect2(-half.x, -8, half.x * 2.0, 16), Color(0.3, 0.32, 0.38), 4.0)
	if phase != Phase.DANGER:
		return
	for i: int in 9:
		var rise: float = fmod(_age * 1.5 + i / 9.0, 1.0)
		ink.draw_circle(Vector2(sin(i * 5.1 + _age * 4.0) * half.x * 0.7, -rise * 330.0), 26.0 + rise * 46.0, Color(0.92, 0.95, 1.0, 0.42 * (1.0 - rise)))


func _draw_laser() -> void:
	for side: float in [-1.0, 1.0]:
		InkArt.box(ink, Rect2(-13, side * half.y - (270 if side < 0.0 else 250), 26, 254), Color(0.3, 0.34, 0.38), 4.0)
	if phase == Phase.REST:
		return
	for i: int in 5:
		var y: float = -30.0 - i * 48.0
		var color: Color = Color(1.0, 0.2, 0.2, 0.3 if phase == Phase.WARNING else 0.95)
		ink.draw_line(Vector2(0, -half.y + y), Vector2(0, half.y + y), color, 3.0 if phase == Phase.WARNING else 9.0)
		ink.draw_line(Vector2(0, -half.y + y), Vector2(0, half.y + y), Color(1, 1, 1, color.a * 0.7), 2.0)


func _draw_current() -> void:
	for i: int in 5:
		ink.draw_line(Vector2(-half.x + (i + 0.5) * half.x * 0.4, -half.y), Vector2(-half.x + (i + 0.5) * half.x * 0.4, half.y), Color(0.55, 0.58, 0.66, 0.8), 6.0)
	if phase != Phase.DANGER:
		return
	for i: int in 4:
		var points: PackedVector2Array = []
		for k: int in 9:
			points.append(Vector2(lerpf(-half.x, half.x, k / 8.0), lerpf(-half.y, half.y, (i + 0.5) / 4.0) - 14.0 + randf_range(-20, 20)))
		ink.draw_polyline(points, Color(0.6, 0.9, 1.0), 6.0)
		ink.draw_polyline(points, Color.WHITE, 2.0)


func _draw_fire() -> void:
	if phase == Phase.REST:
		return
	var strength: float = 0.35 if phase == Phase.WARNING else 1.0
	var count: int = maxi(int(half.x / 26.0), 2)
	for i: int in count:
		var x: float = lerpf(-half.x * 0.85, half.x * 0.85, i / float(count - 1))
		var height: float = (120.0 + 50.0 * sin(_age * 11.0 + i * 2.3)) * strength
		for step: Array in [[1.0, Color(0.95, 0.3, 0.08, 0.85)], [0.55, Color(1.0, 0.8, 0.3, 0.9)]]:
			ink.draw_colored_polygon(PackedVector2Array([
				Vector2(x - 27 * step[0], 10), Vector2(x - 20 * step[0], -height * 0.4 * step[0]), Vector2(x + sin(_age * 9.0 + i) * 9.0, -height * step[0]),
				Vector2(x + 22 * step[0], -height * 0.35 * step[0]), Vector2(x + 27 * step[0], 10),
			]), step[1])


## A stamp on two rails. It trembles, comes down, and takes its time going up again.
func _draw_press() -> void:
	var total: float = rest_time + warning_time + danger_time
	var time: float = fmod(_age, total)
	var up: float = 330.0
	if phase == Phase.DANGER:
		up = maxf(330.0 * (1.0 - (time - rest_time - warning_time) / 0.09), 0.0)
	elif phase == Phase.WARNING:
		up = 330.0 + sin(_age * 70.0) * 5.0
	elif time < 0.8 and _age > total:
		up = 330.0 * time / 0.8
	for side: float in [-1.0, 1.0]:
		InkArt.box(ink, Rect2(side * (half.x + 14.0) - 11.0, -640, 22, 646), Color(0.32, 0.34, 0.4), 5.0)
	ink.draw_line(Vector2(0, -1300), Vector2(0, -up - 150), InkArt.INK, 44.0)
	ink.draw_line(Vector2(0, -1300), Vector2(0, -up - 150), Color(0.6, 0.63, 0.7), 28.0)
	InkArt.box(ink, Rect2(-half.x, -up - 160, half.x * 2.0, 160), Color(0.5, 0.36, 0.26), 8.0)
	for i: int in int(half.x / 20.0):
		ink.draw_colored_polygon(PackedVector2Array([Vector2(-half.x + i * 40 + 6, -up - 28), Vector2(-half.x + i * 40 + 24, -up - 28), Vector2(-half.x + i * 40 + 14, -up - 6), Vector2(-half.x + i * 40 - 4, -up - 6)]), Color(0.95, 0.76, 0.2))

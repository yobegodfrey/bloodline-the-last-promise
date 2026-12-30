class_name RollingHazard
extends Node2D
## Something heavy crossing the path: a drum, swinging cargo or a car. The ground ahead of it is marked.
## All but a train can be jumped, and all of them watched from something high enough. From Medium on they run over the others as well.

signal struck

## Half width, half the height of the marking, height that must be cleared, damage and length of the marking.
const KINDS: Dictionary = {
	"drum": [40.0, 14.0, 58.0, 7.0, 620.0],
	"container": [105.0, 16.0, 96.0, 8.0, 1500.0],
	"car": [140.0, 16.0, 96.0, 12.0, 1900.0],
	# Far too long to jump. Get up on something.
	"train": [900.0, 18.0, 116.0, 14.0, 3200.0],
}

## What it does to the others.
const CROWD_DAMAGE: Dictionary = {"drum": 22.0, "container": 48.0, "car": 62.0, "train": 90.0}

var ink: InkBatch = InkBatch.new()

var kind: String = "drum"
## Positive rolls left, toward someone walking right.
var speed: float = 240.0
var lifetime: float = 5.0
var player: Player

var _age: float = 0.0
var _has_hit: bool = false
## The others it has run over.
var _struck: Array[Hurtbox] = []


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
	if GameSession.difficulty.level > 0:
		_run_over_others()
	queue_redraw()


## In a fight nobody else looks round either.
func _run_over_others() -> void:
	for box: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		var enemy: Enemy = box.get_parent() as Enemy
		if enemy == null or box in _struck or not enemy.is_aware or enemy.data is BossData or enemy.health.is_dead() or enemy.height >= KINDS[kind][2] \
				or absf(box.global_position.x - global_position.x) > KINDS[kind][0] + 20.0:
			continue
		_struck.append(box)
		var hit: HitData = HitData.new()
		hit.damage = CROWD_DAMAGE[kind]
		hit.kind = HitData.Kind.HEAVY
		hit.stagger = 160.0
		hit.knocks_down = true
		hit.knockback = Vector2(-480.0 * signf(speed), 0.0)
		hit.move = &"environment"
		hit.swing_id = HitData.next_swing_id()
		hit.source = self
		box.receive(hit)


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
		"train":
			_draw_train()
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


## Three cars with their windows lit, close enough to touch.
func _draw_train() -> void:
	var way: float = 1.0 if speed < 0.0 else -1.0
	ink.draw_set_transform_matrix(Transform2D(0.0, Vector2(way, 1), 0.0, Vector2.ZERO))
	for i: int in 3:
		var x: float = -900.0 + i * 600.0
		InkArt.box(ink, Rect2(x, -300, 588, 276), Color(0.46, 0.5, 0.56), 8.0)
		ink.draw_rect(Rect2(x + 6, -120, 576, 26), Color(0.78, 0.24, 0.2))
		for k: int in 5:
			InkArt.box(ink, Rect2(x + 34 + k * 110, -262, 78, 92), Color(1.0, 0.86, 0.5), 5.0)
		for k: int in 4:
			ink.draw_circle(Vector2(x + 80 + k * 140, -18), 25.0, InkArt.INK)
			ink.draw_circle(Vector2(x + 80 + k * 140, -18), 13.0, Color(0.5, 0.52, 0.58))
	ink.draw_circle(Vector2(884, -90), 20.0, Color(1.0, 0.95, 0.7))
	ink.draw_colored_polygon(PackedVector2Array([Vector2(890, -106), Vector2(1700, -260), Vector2(1700, 60), Vector2(890, -74)]), Color(1.0, 0.95, 0.7, 0.12))

class_name PointStrike
extends Node2D
## Something that comes down on one marked spot: masonry, a sniper's bullet, a bolt of current, a crane hook. The mark closes
## first, so there is always time to leave, and it hurts whoever is still there. That includes the others.

const GROUP: StringName = &"point_strikes"
## Half the width of the mark, seconds of warning, damage to Mabullet and to the others, what it knocks down, and its sound.
const KINDS: Dictionary = {
	&"rubble": {"radius": 105.0, "warning": 1.05, "damage": 9.0, "crowd": 42.0, "falls": true, "sound": &"rubble_hit"},
	&"sniper": {"radius": 58.0, "warning": 1.5, "damage": 11.0, "crowd": 60.0, "falls": false, "sound": &"sniper"},
	&"spark": {"radius": 120.0, "warning": 0.95, "damage": 8.0, "crowd": 34.0, "falls": false, "sound": &"zap"},
	&"hook": {"radius": 130.0, "warning": 1.15, "damage": 12.0, "crowd": 70.0, "falls": true, "sound": &"slam"},
	&"glass": {"radius": 135.0, "warning": 1.0, "damage": 8.0, "crowd": 36.0, "falls": false, "sound": &"glass_break"},
}
## A sniper follows his target until this share of the warning is over. After that he has made up his mind.
const LOCK: float = 0.62
const FOLLOW_SPEED: float = 520.0
const FALL_TIME: float = 0.2
const REST_TIME: float = 0.55

var ink: InkBatch = InkBatch.new()

var kind: StringName = &"rubble"
var player: Player
## Read by whoever wants to get out of the way.
var radius: float = 100.0

var _age: float = 0.0
var _has_struck: bool = false


static func drop(parent: Node, new_kind: StringName, x: float, new_player: Player) -> PointStrike:
	var strike: PointStrike = PointStrike.new()
	strike.kind = new_kind
	strike.player = new_player
	strike.position = Vector2(x, Ledge.PLANE_Y)
	parent.add_child(strike)
	return strike


func _ready() -> void:
	add_to_group(GROUP)
	radius = KINDS[kind].radius
	if kind == &"sniper":
		AudioManager.play_at(&"aim_raise", global_position)


func is_threatening() -> bool:
	return not _has_struck


func _physics_process(delta: float) -> void:
	_age += delta
	var warning: float = KINDS[kind].warning
	if kind == &"sniper" and _age < warning * LOCK:
		position.x = move_toward(position.x, player.position.x, FOLLOW_SPEED * delta)
	if not _has_struck and _age >= warning:
		_has_struck = true
		_strike()
	if _age >= warning + REST_TIME:
		queue_free()
	queue_redraw()


func _strike() -> void:
	AudioManager.play_at(KINDS[kind].sound, global_position)
	if kind in [&"rubble", &"hook"]:
		ImpactEffect.spawn(get_parent(), global_position, ImpactEffect.Style.DUST, Color(0.75, 0.7, 0.66), 90.0)
	var swing: int = HitData.next_swing_id()
	for box: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		if box.team == Hurtbox.Team.NEUTRAL or absf(box.global_position.x - global_position.x) > radius:
			continue
		var is_his: bool = box.team == Hurtbox.Team.PLAYER
		var enemy: Enemy = box.get_parent() as Enemy
		if enemy != null and (enemy.data is BossData or not enemy.is_aware):
			continue
		var hit: HitData = HitData.new()
		hit.kind = HitData.Kind.HEAVY
		hit.damage = KINDS[kind].damage * GameSession.difficulty.enemy_damage if is_his else KINDS[kind].crowd
		hit.stagger = 110.0
		hit.knocks_down = KINDS[kind].falls
		hit.knockback = Vector2(260.0 * (1.0 if box.global_position.x >= global_position.x else -1.0), 0.0)
		hit.swing_id = swing
		hit.move = &"environment"
		hit.source = self
		box.receive(hit)


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var warning: float = KINDS[kind].warning
	var share: float = clampf(_age / warning, 0.0, 1.0)
	var red: Color = EnemyVisual.DANGER_COLOR
	if not _has_struck:
		var ring: PackedVector2Array = FigureArt._oval(Vector2.ZERO, Vector2(radius, 24.0))
		ink.draw_colored_polygon(ring, Color(red, 0.12 + share * 0.2))
		ink.draw_colored_polygon(FigureArt._oval(Vector2.ZERO, Vector2(radius, 24.0) * share), Color(red, 0.35))
		ring.append(ring[0])
		ink.draw_polyline(ring, Color(red, 0.9), 5.0)
		if kind != &"sniper":
			InkArt.text(ink, Vector2(0, -250), "!", 62, red, 12, 80.0)
	match kind:
		&"sniper":
			_paint_sight(share)
		&"spark":
			if _has_struck and _age < warning + 0.25:
				_paint_bolt()
		_:
			_paint_fall(warning)


func _paint_fall(warning: float) -> void:
	var fall: float = clampf((_age - warning + FALL_TIME) / FALL_TIME, 0.0, 1.0)
	if fall <= 0.0:
		return
	var y: float = lerpf(-1100.0, 0.0, fall * fall)
	var fade: float = 1.0 - clampf((_age - warning) / REST_TIME, 0.0, 1.0)
	if kind == &"hook":
		var lift: float = maxf(_age - warning, 0.0) * 900.0
		ink.draw_line(Vector2(0, -1500), Vector2(0, y - 110 - lift), InkArt.INK, 11.0)
		InkArt.box(ink, Rect2(-46, y - 120 - lift, 92, 70), Color(0.92, 0.68, 0.2), 7.0)
		ink.draw_arc(Vector2(0, y - 26 - lift), 28.0, -0.4, PI + 0.4, 14, InkArt.INK, 20.0)
		return
	for i: int in 7:
		var spread: float = (fmod(i * 0.618, 1.0) - 0.5) * radius * 1.5
		var jump: float = maxf(_age - warning, 0.0)
		var at: Vector2 = Vector2(spread * (1.0 + jump * 1.4), minf(y - (i % 3) * 46.0 - jump * 260.0 + jump * jump * 1100.0, -6.0))
		var size: float = 15.0 + (i * 7) % 18
		ink.draw_set_transform_matrix(Transform2D(float(i) + _age * 5.0 * float(not _has_struck), at))
		if kind == &"glass":
			InkArt.shape(ink, PackedVector2Array([Vector2(-size, size * 0.6), Vector2(size * 0.2, -size * 1.5), Vector2(size * 0.8, size)]), Color(0.7, 0.9, 0.98, 0.85 * fade), 3.0)
		else:
			InkArt.shape(ink, PackedVector2Array([Vector2(-size, -size * 0.6), Vector2(size * 0.5, -size), Vector2(size, size * 0.4), Vector2(-size * 0.3, size * 0.9)]), Color(0.52 + (i % 3) * 0.05, 0.47, 0.44, fade), 3.5)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


## A thin line from somewhere high up, and a sight on his chest.
func _paint_sight(share: float) -> void:
	var is_locked: bool = share >= LOCK
	var color: Color = EnemyVisual.DANGER_COLOR if is_locked else Color(1.0, 0.55, 0.3)
	if _has_struck:
		if _age < KINDS[kind].warning + 0.1:
			ink.draw_line(Vector2(620, -1250), Vector2(0, -110), Color(1.0, 0.95, 0.7), 12.0)
		return
	ink.draw_line(Vector2(620, -1250), Vector2(0, -110), Color(color, 0.35 if not is_locked else 0.8), 3.0 if not is_locked else 5.0)
	var size: float = lerpf(74.0, 34.0, share)
	for layer: Array in [[12.0, InkArt.INK], [6.0, color]]:
		ink.draw_arc(Vector2(0, -110), size, 0.0, TAU, 26, layer[1], layer[0])
		for i: int in 4:
			var way: Vector2 = Vector2.from_angle(i * PI * 0.5)
			ink.draw_line(Vector2(0, -110) + way * (size - 14.0), Vector2(0, -110) + way * (size + 14.0), layer[1], layer[0])


func _paint_bolt() -> void:
	for layer: Array in [[Color(0.5, 0.85, 1.0), 16.0], [Color.WHITE, 6.0]]:
		var points: PackedVector2Array = []
		for k: int in 11:
			points.append(Vector2(randf_range(-34, 34) if k < 10 else 0.0, -1000.0 + k * 100.0))
		ink.draw_polyline(points, layer[0], layer[1])

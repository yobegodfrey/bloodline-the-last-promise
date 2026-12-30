class_name MachineTrap
extends Node2D
## A steam valve, a fuse box or a hydrant. A heavy blow or a shot sends its power away from Mabullet: steam throws people into
## the air, current holds them still, water washes
## them down the street. Then it needs time to build up again.

const GROUP: StringName = &"machines"
## Nearest and furthest distance from the machine that is hit.
const REACH: Vector2 = Vector2(10.0, 400.0)
const WARNING: float = 0.3
const LASTS: float = 0.75
const RECHARGE: float = 9.0
const STEAM_DAMAGE: float = 24.0
const STEAM_LAUNCH: float = 1000.0
const SPARK_DAMAGE: float = 20.0
const STUN: float = 1.9
const WATER_DAMAGE: float = 14.0
const WATER_PUSH: float = 980.0
const NOTICE_RANGE: float = 380.0

@export_enum("steam", "spark", "hydrant") var kind: String = "steam"

var ink: InkBatch = InkBatch.new()

var _box: Hurtbox = Hurtbox.new()
var _health: Health = Health.new()
var _combat: PlayerCombat
var _side: float = 1.0
## Seconds since it was struck, or -1 when it is ready.
var _age: float = -1.0
var _has_struck: bool = false
var _time: float = 0.0
var _was_near: bool = true


func _ready() -> void:
	add_to_group(GROUP)
	position.y = Ledge.PLANE_Y - 1.0
	_health.maximum = 1.0
	add_child(_health)
	_box.team = Hurtbox.Team.NEUTRAL
	_box.health = _health
	_box.half_width = 30.0
	_box.body_height = 130.0
	_box.interceptor = _intercept
	add_child(_box)


func is_ready_to_use() -> bool:
	return _age < 0.0


func _physics_process(delta: float) -> void:
	_time += delta
	if not is_instance_valid(_combat):
		_combat = get_tree().get_first_node_in_group(&"player_combat")
		return
	if _age >= 0.0:
		_age += delta
		if not _has_struck and _age >= WARNING:
			_has_struck = true
			_strike()
		if _age >= RECHARGE:
			_age = -1.0
	var is_near: bool = _age >= 0.0 or absf(_combat.player.position.x - position.x) < NOTICE_RANGE
	if is_near or _was_near:
		queue_redraw()
	_was_near = is_near


func _intercept(hit: HitData) -> Hurtbox.Result:
	if _age >= 0.0 or not hit.source is Player or not hit.kind in [HitData.Kind.HEAVY, HitData.Kind.RANGED]:
		return Hurtbox.Result.IGNORED
	_side = 1.0 if position.x >= hit.source.global_position.x else -1.0
	_age = 0.0
	_has_struck = false
	AudioManager.play_at(&"unlock", global_position)
	return Hurtbox.Result.BLOCKED


func _strike() -> void:
	AudioManager.play_at({"steam": &"steam", "spark": &"zap", "hydrant": &"water_burst"}[kind], global_position)
	var swing: int = HitData.next_swing_id()
	for target: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		var along: float = (target.global_position.x - position.x) * _side
		if target.team != Hurtbox.Team.ENEMY or along < REACH.x or along > REACH.y or target.elevation > 200.0:
			continue
		var hit: HitData = HitData.new()
		hit.kind = HitData.Kind.HEAVY
		hit.damage = {"steam": STEAM_DAMAGE, "spark": SPARK_DAMAGE, "hydrant": WATER_DAMAGE}[kind]
		hit.stagger = 130.0
		hit.armour_damage = 60.0
		hit.launch = STEAM_LAUNCH if kind == "steam" else 0.0
		hit.knockback = Vector2((WATER_PUSH if kind == "hydrant" else 60.0) * _side, 0.0)
		hit.knocks_down = kind == "hydrant"
		hit.move = &"environment"
		hit.swing_id = swing
		hit.source = _combat.player
		if target.receive(hit) != Hurtbox.Result.HIT:
			continue
		_combat.credit_environment(target, hit, {"steam": "STEAM", "spark": "SHOCK", "hydrant": "WASHED"}[kind])
		var enemy: Enemy = target.get_parent() as Enemy
		if kind == "spark" and enemy != null and enemy.can_fight() and not enemy.data.is_boss and enemy.is_grounded() and not enemy.is_down():
			enemy.stagger(STUN)


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var is_used: bool = _age >= 0.0
	if kind == "hydrant":
		PropArt.paint(ink, Transform2D(0.0, Vector2(1.35, 1.35), 0.0, Vector2.ZERO), "hydrant", false)
	elif kind == "steam":
		PropArt.paint(ink, Transform2D.IDENTITY, "valve", is_used)
	else:
		_paint_fuse_box(is_used)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)
	var is_near: bool = _combat != null and absf(_combat.player.position.x - position.x) < NOTICE_RANGE
	if not is_used:
		if is_near:
			ObjectArt.paint_mark(ink, Vector2(0, -164), _time)
			_paint_area(1.0 if position.x >= _combat.player.position.x else -1.0, ObjectArt.EDGE, 0.1)
		return
	if _age < WARNING:
		_paint_area(_side, EnemyVisual.DANGER_COLOR, 0.35)
	elif _age < WARNING + LASTS:
		var share: float = (_age - WARNING) / LASTS
		if kind == "hydrant":
			_paint_water(share)
		elif kind == "steam":
			_paint_steam(share)
		else:
			_paint_sparks(share)
	else:
		# Fills up again.
		ink.draw_rect(Rect2(-28, -150, 56, 10), InkArt.INK)
		ink.draw_rect(Rect2(-26, -148, 52 * _age / RECHARGE, 6), ObjectArt.EDGE)


func _paint_area(side: float, color: Color, strength: float) -> void:
	var area: Rect2 = Rect2(minf(REACH.x * side, REACH.y * side), -9.0, REACH.y - REACH.x, 18.0)
	ink.draw_rect(area, Color(color, strength))
	ink.draw_rect(area, Color(color, strength * 2.5), false, 3.0)


func _paint_fuse_box(is_used: bool) -> void:
	InkArt.box(ink, Rect2(-34, -138, 68, 104), Color(0.42, 0.46, 0.5), 5.0)
	InkArt.box(ink, Rect2(-7, -36, 14, 40), Color(0.3, 0.32, 0.36), 4.0)
	ink.draw_rect(Rect2(-31, -135, 14, 98), Color(0.24, 0.25, 0.34))
	var bolt: PackedVector2Array = [Vector2(8, -122), Vector2(-10, -84), Vector2(4, -84), Vector2(-4, -50), Vector2(20, -94), Vector2(6, -94)]
	ink.draw_colored_polygon(bolt, Color(0.35, 0.35, 0.38) if is_used else Color(1.0, 0.85, 0.25))


func _paint_steam(share: float) -> void:
	for i: int in 16:
		var along: float = lerpf(REACH.x + 20.0, REACH.y, fmod(i * 0.618 + share * 0.5, 1.0))
		var rise: float = fmod(share * 1.7 + i / 16.0, 1.0)
		ink.draw_circle(Vector2(along * _side, -rise * 300.0), 24.0 + rise * 44.0, Color(0.92, 0.95, 1.0, 0.5 * (1.0 - rise) * (1.0 - share * 0.6)))


func _paint_water(share: float) -> void:
	for i: int in 26:
		var along: float = fmod(i * 0.618 + share * 3.2, 1.0)
		var at: Vector2 = Vector2(lerpf(REACH.x + 20.0, REACH.y, along) * _side, -56.0 + sin(i * 5.1) * 24.0 + along * along * 40.0)
		ink.draw_circle(at, 9.0 + along * 21.0, Color(0.72, 0.88, 1.0, 0.62 * (1.0 - share * 0.7)))
	for i: int in 3:
		ink.draw_line(Vector2(30.0 * _side, -62.0 + i * 11.0), Vector2(REACH.y * 0.9 * _side, -52.0 + i * 22.0), Color(1, 1, 1, 0.55 * (1.0 - share)), 7.0)


func _paint_sparks(share: float) -> void:
	for i: int in 3:
		var points: PackedVector2Array = []
		for k: int in 10:
			points.append(Vector2(lerpf(0.0, REACH.y * _side, k / 9.0), -70.0 - i * 40.0 + randf_range(-32, 32)))
		ink.draw_polyline(points, Color(0.55, 0.85, 1.0, 1.0 - share), 8.0)
		ink.draw_polyline(points, Color(1, 1, 1, 1.0 - share), 3.0)

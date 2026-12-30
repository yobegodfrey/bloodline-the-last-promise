class_name HangingObject
extends Node2D
## Something heavy on a chain. A jumping blow, a shot aimed upward or a thrown thing brings it down on whoever
## stands below. Mabullet is hurt less than the others.

const GROUP: StringName = &"hanging"
const HANGS_AT: float = 330.0
const SIZE: Vector2 = Vector2(86.0, 100.0)
const WARNING: float = 0.14
const GRAVITY: float = 3400.0
const RADIUS: float = 165.0
const DAMAGE: float = 78.0
const PLAYER_DAMAGE: float = 14.0
const NOTICE_RANGE: float = 420.0
const REST_TIME: float = 0.9

@export_enum("lamp", "engine", "sign") var kind: String = "engine"
## Seconds until it hangs again. 0 means never.
@export var respawn_time: float = 0.0

var ink: InkBatch = InkBatch.new()
var altitude: float = HANGS_AT
var credits_player: bool = true

var _box: Hurtbox = Hurtbox.new()
var _health: Health = Health.new()
var _combat: PlayerCombat
var _speed: float = 0.0
var _wait: float = -1.0
var _down: float = -1.0
var _time: float = 0.0
var _was_near: bool = true


func _ready() -> void:
	add_to_group(GROUP)
	position.y = Ledge.PLANE_Y - 1.0
	_health.maximum = 1.0
	add_child(_health)
	_box.team = Hurtbox.Team.NEUTRAL
	_box.health = _health
	_box.half_width = SIZE.x
	_box.body_height = SIZE.y
	_box.elevation = altitude
	_box.interceptor = _intercept
	add_child(_box)


func _physics_process(delta: float) -> void:
	_time += delta
	if not is_instance_valid(_combat):
		_combat = get_tree().get_first_node_in_group(&"player_combat")
		return
	if _wait > 0.0:
		_wait -= delta
	elif _wait > -1.0 and altitude > 0.0:
		_speed += GRAVITY * delta
		altitude = maxf(altitude - _speed * delta, 0.0)
		if altitude <= 0.0:
			_land()
	elif _down >= 0.0:
		_down += delta
		if respawn_time <= 0.0 and _down > REST_TIME:
			queue_free()
		elif respawn_time > 0.0 and _down > respawn_time:
			_hang_again()
	var is_near: bool = not is_hanging() or absf(_combat.player.position.x - position.x) < NOTICE_RANGE
	if is_near or _was_near:
		queue_redraw()
	_was_near = is_near


func is_hanging() -> bool:
	return _wait <= -1.0 and _down < 0.0


## Brings it down.
func release() -> void:
	if not is_hanging():
		return
	_wait = WARNING
	_speed = 0.0
	AudioManager.play_at(&"rope_snap", global_position)


func _intercept(hit: HitData) -> Hurtbox.Result:
	if not is_hanging() or hit.source == null:
		return Hurtbox.Result.IGNORED
	credits_player = hit.source is Player or hit.source.get(&"credits_player") == true
	if not credits_player:
		return Hurtbox.Result.IGNORED
	release()
	return Hurtbox.Result.BLOCKED


func _land() -> void:
	_wait = -1.0
	_down = 0.0
	_box.remove_from_group(Hurtbox.GROUP)
	AudioManager.play_at(&"crash", global_position, -2.0)
	get_tree().call_group(&"blast_effects", &"slam", global_position)
	var swing: int = HitData.next_swing_id()
	for target: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		if target.team == Hurtbox.Team.NEUTRAL or absf(target.global_position.x - position.x) > RADIUS or target.elevation > 150.0:
			continue
		var is_enemy: bool = target.team == Hurtbox.Team.ENEMY
		var hit: HitData = HitData.new()
		hit.kind = HitData.Kind.EXPLOSIVE
		hit.damage = DAMAGE if is_enemy else PLAYER_DAMAGE * GameSession.difficulty.enemy_damage
		hit.stagger = 300.0
		hit.armour_damage = 120.0
		hit.knocks_down = true
		hit.knockback = Vector2(260.0 * (1.0 if target.global_position.x >= position.x else -1.0), 0.0)
		hit.move = &"environment"
		hit.swing_id = swing
		hit.source = self
		if target.receive(hit) == Hurtbox.Result.HIT and is_enemy and credits_player:
			_combat.credit_environment(target, hit, "DROP")


func _hang_again() -> void:
	_down = -1.0
	altitude = HANGS_AT
	_box.add_to_group(Hurtbox.GROUP)


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	if _down > REST_TIME:
		return
	var is_falling: bool = not is_hanging()
	var is_near: bool = _combat != null and absf(_combat.player.position.x - position.x) < NOTICE_RANGE
	# Where it will land.
	if _down < 0.0 and (is_near or is_falling):
		var color: Color = EnemyVisual.DANGER_COLOR if is_falling else ObjectArt.EDGE
		var ring: PackedVector2Array = FigureArt._oval(Vector2.ZERO, Vector2(RADIUS, 20.0))
		ink.draw_colored_polygon(ring, Color(color, 0.22 if is_falling else 0.08))
		ring.append(ring[0])
		ink.draw_polyline(ring, Color(color, 0.7 if is_falling else 0.35), 4.0)
	var y: float = -altitude
	if _down < 0.0:
		var top: float = y - SIZE.y
		var shift: float = 0.0 if is_falling else sin(_time * 1.3) * 3.0
		if not is_falling:
			ink.draw_line(Vector2(0, -1500), Vector2(shift, top), InkArt.INK, 11.0)
			ink.draw_line(Vector2(0, -1500), Vector2(shift, top), ObjectArt.EDGE if is_near else Color(0.55, 0.56, 0.62), 4.0)
		ObjectArt.paint(ink, Transform2D(0.0, Vector2(shift, y)), StringName(kind))
		if is_near and not is_falling:
			ObjectArt.paint_mark(ink, Vector2(shift, y + 34.0), _time, true)
	else:
		ink.draw_set_transform_matrix(Transform2D.IDENTITY)
		ObjectArt.paint(ink, Transform2D(0.16, Vector2(0, 6)), StringName(kind))

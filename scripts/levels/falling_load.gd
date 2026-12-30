class_name FallingLoad
extends Node2D
## A load hanging from a crane. Striking or shooting its lever drops it on the marked spot, on anyone there.
## The load is winched up again later.

signal dropped(enemies_hit: int)

const WARNING: float = 0.55
const DAMAGE: float = 110.0
const HANG_HEIGHT: float = 560.0
const FALL_TIME: float = 0.16

var ink: InkBatch = InkBatch.new()

## Half the width of the marked spot, and half the height of its ring.
@export var radii: Vector2 = Vector2(230, 34)
@export var lever_offset: Vector2 = Vector2(-430, 0)
@export var reset_time: float = 11.0

var _left: float = -1.0
var _reset: float = 0.0
var _height: float = HANG_HEIGHT
var _was_moving: bool = true
var _credits_player: bool = false
var _health: Health = Health.new()
var _lever: PropArt = PropArt.new()


func _ready() -> void:
	add_to_group(&"loads")
	_lever.kind = "lever"
	_lever.position = lever_offset
	_health.maximum = 1.0
	_lever.add_child(_health)
	var box: Hurtbox = Hurtbox.new()
	box.team = Hurtbox.Team.NEUTRAL
	box.health = _health
	box.half_width = 40.0
	box.half_depth = 26.0
	box.body_height = 150.0
	_lever.add_child(box)
	# The lever is sorted with the actors, not with the marking on the floor.
	_lever.position += position
	get_parent().add_child.call_deferred(_lever)
	_health.died.connect(func(hit: HitData) -> void:
		_credits_player = hit.source is Player or hit.source.get(&"credits_player") == true
		pull())


func is_ready_to_drop() -> bool:
	return _left < 0.0 and _reset <= 0.0


func get_lever_position() -> Vector2:
	return _lever.global_position


func pull() -> void:
	if not is_ready_to_drop():
		return
	_lever.open = true
	_left = WARNING
	AudioManager.play_at(&"unlock", global_position)


func _physics_process(delta: float) -> void:
	# A load that hangs still needs no redrawing.
	if not is_ready_to_drop() or _was_moving:
		queue_redraw()
	_was_moving = not is_ready_to_drop()
	if _left > 0.0:
		_left -= delta
		_height = HANG_HEIGHT * clampf(_left / FALL_TIME, 0.0, 1.0)
		if _left <= 0.0:
			_left = -1.0
			_reset = reset_time
			_land()
	elif _reset > 0.0:
		_reset -= delta
		_height = HANG_HEIGHT * clampf(1.0 - _reset / reset_time, 0.0, 1.0)
		if _reset <= 0.0:
			_health.refill()
			_lever.open = false


func _land() -> void:
	AudioManager.play_at(&"crash", global_position)
	get_tree().call_group(&"blast_effects", &"explode", global_position + Vector2(0, -50))
	var swing: int = HitData.next_swing_id()
	var enemies: int = 0
	for target: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		if target.team == Hurtbox.Team.NEUTRAL or absf(target.global_position.x - global_position.x) > radii.x:
			continue
		var hit: HitData = HitData.new()
		hit.kind = HitData.Kind.EXPLOSIVE
		hit.damage = DAMAGE if target.team == Hurtbox.Team.ENEMY else 25.0 * GameSession.difficulty.enemy_damage
		hit.stagger = 400.0
		hit.armour_damage = 1000.0
		hit.knocks_down = true
		hit.knockback = Vector2(300.0 * (1.0 if target.global_position.x >= global_position.x else -1.0), 0.0)
		hit.swing_id = swing
		hit.source = self
		hit.move = &"environment"
		if target.receive(hit) == Hurtbox.Result.HIT and target.team == Hurtbox.Team.ENEMY:
			enemies += 1
			if _credits_player:
				get_tree().call_group(&"player_combat", &"credit_environment", target, hit, "DROP")
	dropped.emit(enemies)


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var danger: bool = _left > 0.0
	var color: Color = EnemyVisual.DANGER_COLOR if danger else Color(1.0, 0.8, 0.25)
	var ring: PackedVector2Array = FigureArt._oval(Vector2.ZERO, radii)
	ink.draw_colored_polygon(ring, Color(color, 0.3 if danger else 0.08))
	ring.append(ring[0])
	ink.draw_polyline(ring, Color(color, 0.8 if is_ready_to_drop() or danger else 0.25), 5.0)
	var y: float = -_height
	ink.draw_line(Vector2(0, -1500), Vector2(0, y - 150), InkArt.INK, 8.0)
	InkArt.box(ink, Rect2(-120, y - 150, 240, 140), Color(0.5, 0.42, 0.36), 7.0)
	for x: float in [-60.0, 0.0, 60.0]:
		ink.draw_line(Vector2(x, y - 146), Vector2(x, y - 14), Color(InkArt.INK, 0.5), 7.0)
	ink.draw_line(Vector2(-110, y - 160), Vector2(0, y - 220), InkArt.INK, 6.0)
	ink.draw_line(Vector2(110, y - 160), Vector2(0, y - 220), InkArt.INK, 6.0)

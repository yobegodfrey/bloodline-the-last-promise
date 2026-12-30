class_name Breakable
extends Node2D
## Something that stands on the street and can be smashed: by Mabullet's blows, by a blast, or by somebody who is thrown
## into it. Splinters hurt whoever stands behind it, and some of them give something back.

const GROUP: StringName = &"breakables"
## size, blows it takes (a heavy one counts for two), what it drops, its sound and the colour of its pieces.
const KINDS: Dictionary = {
	&"booth": {"size": Vector2(104, 246), "blows": 3, "drop": "", "sound": &"glass_break", "color": Color(0.55, 0.78, 0.86)},
	&"vending": {"size": Vector2(108, 206), "blows": 4, "drop": "health", "sound": &"metal_break", "color": Color(0.74, 0.26, 0.22)},
	&"stack": {"size": Vector2(150, 156), "blows": 3, "drop": "ammo", "sound": &"wood_break", "color": Color(0.62, 0.44, 0.28)},
	&"shelf": {"size": Vector2(150, 190), "blows": 2, "drop": "ammo", "sound": &"wood_break", "color": Color(0.56, 0.38, 0.24)},
	&"statue": {"size": Vector2(96, 236), "blows": 4, "drop": "health", "sound": &"stone_break", "color": Color(0.76, 0.73, 0.68)},
	&"tank": {"size": Vector2(130, 210), "blows": 2, "drop": "", "sound": &"glass_break", "color": Color(0.45, 0.8, 0.85)},
}
const SPLINTER_RANGE: float = 190.0
const SPLINTER_DAMAGE: float = 16.0
## Somebody thrown into it breaks it, and himself.
const CRASH_SPEED: float = 230.0
const CRASH_DAMAGE: float = 26.0
const FALLEN_TIME: float = 0.9
const NOTICE_RANGE: float = 330.0
const PICKUP_SHARE: float = 0.18

@export var kind: StringName = &"stack"

var ink: InkBatch = InkBatch.new()
var is_broken: bool = false

var _left: float = 1.0
var _age: float = 0.0
var _shake: float = 0.0
var _side: float = 1.0
var _last_swing: int = -1
var _box: Hurtbox = Hurtbox.new()
var _health: Health = Health.new()
var _combat: PlayerCombat


func _ready() -> void:
	add_to_group(GROUP)
	position.y = Ledge.PLANE_Y - 3.0
	_left = KINDS[kind].blows
	_health.maximum = 1.0
	add_child(_health)
	_box.team = Hurtbox.Team.NEUTRAL
	_box.health = _health
	_box.half_width = KINDS[kind].size.x * 0.5
	_box.body_height = KINDS[kind].size.y
	_box.interceptor = _intercept
	add_child(_box)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_combat):
		_combat = get_tree().get_first_node_in_group(&"player_combat")
		return
	if is_broken:
		_age += delta
		queue_redraw()
		if _age >= FALLEN_TIME:
			queue_free()
		return
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 4.0, 0.0)
		queue_redraw()
	_check_crash()


## Only Mabullet's own blows and blasts count, so a fight around it does not waste it.
func _intercept(hit: HitData) -> Hurtbox.Result:
	var is_his: bool = hit.source is Player or hit.source != null and hit.source.get(&"credits_player") == true
	if is_broken or not is_his or hit.swing_id == _last_swing:
		return Hurtbox.Result.IGNORED
	_last_swing = hit.swing_id
	_side = signf(position.x - hit.source.global_position.x)
	_left -= 9.0 if hit.kind == HitData.Kind.EXPLOSIVE or hit.move == &"environment" else (2.0 if hit.kind == HitData.Kind.HEAVY else 1.0)
	_shake = 1.0
	if _left > 0.0:
		AudioManager.play(KINDS[kind].sound, -9.0)
	else:
		_break.call_deferred()
	return Hurtbox.Result.BLOCKED


func _check_crash() -> void:
	for box: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		var enemy: Enemy = box.get_parent() as Enemy
		if enemy == null or not enemy.state in [Enemy.State.KNOCKDOWN, Enemy.State.LAUNCHED] or absf(enemy.velocity.x) < CRASH_SPEED:
			continue
		if absf(enemy.position.x - position.x) > KINDS[kind].size.x * 0.5 + 24.0 or enemy.height > KINDS[kind].size.y:
			continue
		_side = signf(enemy.velocity.x)
		_hurt(box, CRASH_DAMAGE, "CRASH")
		enemy.velocity.x *= 0.35
		_break(box)
		return


func _break(first: Hurtbox = null) -> void:
	if is_broken:
		return
	is_broken = true
	_age = 0.0
	_box.remove_from_group(Hurtbox.GROUP)
	AudioManager.play(KINDS[kind].sound)
	ImpactEffect.spawn(get_parent(), global_position + Vector2(0, -90.0), ImpactEffect.Style.CHOP, KINDS[kind].color, 96.0)
	for target: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		var along: float = (target.global_position.x - position.x) * _side
		if target != first and target.team == Hurtbox.Team.ENEMY and not target.health.is_dead() and along > -50.0 and along < SPLINTER_RANGE and target.elevation < KINDS[kind].size.y:
			_hurt(target, SPLINTER_DAMAGE, "SMASH")
	_give()


func _hurt(target: Hurtbox, damage: float, label: String) -> void:
	var hit: HitData = HitData.new()
	hit.damage = damage
	hit.stagger = 70.0
	hit.kind = HitData.Kind.HEAVY
	hit.move = &"environment"
	hit.hits_downed = true
	hit.knockback = Vector2(240.0 * _side, 0.0)
	hit.swing_id = HitData.next_swing_id()
	hit.source = _combat.player
	if target.receive(hit) == Hurtbox.Result.HIT:
		_combat.credit_environment(target, hit, label)


func _give() -> void:
	var what: String = KINDS[kind].drop
	if what.is_empty():
		return
	var gift: Pickup = Pickup.new()
	gift.kind = Pickup.Kind.HEALTH if what == "health" else Pickup.Kind.AMMO
	gift.share = PICKUP_SHARE
	gift.player = _combat.player
	gift.position = Vector2(position.x + 30.0 * _side, Ledge.PLANE_Y + 24.0)
	get_parent().add_child(gift)


func _draw() -> void:
	ink.begin(self)
	if is_broken:
		_paint_pieces(_age / FALLEN_TIME)
	else:
		var jolt: float = sin(_shake * 40.0) * 7.0 * _shake
		BreakableArt.paint(ink, Vector2(jolt, 0.0), kind, 1.0 - _left / float(KINDS[kind].blows))
	ink.flush()


func _paint_pieces(share: float) -> void:
	var size: Vector2 = KINDS[kind].size
	for i: int in 22:
		var start: Vector2 = Vector2((fmod(i * 0.618, 1.0) - 0.5) * size.x, -fmod(i * 0.377 + 0.1, 1.0) * size.y)
		var speed: Vector2 = Vector2(_side * (90.0 + fmod(i * 47.0, 260.0)), -120.0 - fmod(i * 71.0, 210.0))
		var at: Vector2 = start + speed * share * 0.9 + Vector2(0, 640.0 * share * share)
		var lies: bool = at.y > -4.0
		at.y = minf(at.y, -4.0)
		ink.draw_set_transform_matrix(Transform2D(float(i) if lies else share * 10.0 + i, at))
		InkArt.shape(ink, PackedVector2Array([Vector2(-14, -5), Vector2(9, -9), Vector2(15, 5), Vector2(-7, 8)]), Color(KINDS[kind].color.darkened((i % 3) * 0.13), 1.0 - share * share), 2.5)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)

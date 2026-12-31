class_name Breakable
extends Node2D
## Something that stands on the street and can be smashed: by Mabullet's blows, by a blast, or by somebody who is thrown
## into it. Splinters hurt whoever stands behind it, and some of them give something back.

signal broken(thing: Breakable)

const GROUP: StringName = &"breakables"
## size, blows it takes (a heavy one counts for two), what it drops, its sound and the colour of its pieces.
const KINDS: Dictionary = {
	&"booth": {"size": Vector2(104, 246), "blows": 3, "drop": "", "sound": &"glass_break", "color": Color(0.55, 0.78, 0.86)},
	&"vending": {"size": Vector2(108, 206), "blows": 4, "drop": "health", "sound": &"metal_break", "color": Color(0.74, 0.26, 0.22)},
	&"stack": {"size": Vector2(150, 156), "blows": 3, "drop": "ammo", "sound": &"wood_break", "color": Color(0.62, 0.44, 0.28)},
	&"shelf": {"size": Vector2(150, 190), "blows": 2, "drop": "ammo", "sound": &"wood_break", "color": Color(0.56, 0.38, 0.24)},
	&"statue": {"size": Vector2(96, 236), "blows": 4, "drop": "health", "sound": &"stone_break", "color": Color(0.76, 0.73, 0.68)},
	&"tank": {"size": Vector2(130, 210), "blows": 2, "drop": "", "sound": &"glass_break", "color": Color(0.45, 0.8, 0.85)},
	&"window": {"size": Vector2(190, 260), "blows": 1, "drop": "", "sound": &"glass_break", "color": Color(0.66, 0.86, 0.94)},
	&"slots": {"size": Vector2(108, 200), "blows": 3, "drop": "ammo", "sound": &"metal_break", "color": Color(0.86, 0.66, 0.26)},
	&"arcade": {"size": Vector2(104, 210), "blows": 3, "drop": "", "sound": &"glass_break", "color": Color(0.5, 0.36, 0.8)},
	&"machine": {"size": Vector2(170, 190), "blows": 5, "drop": "", "sound": &"metal_break", "color": Color(0.5, 0.54, 0.58)},
	&"dryer": {"size": Vector2(130, 160), "blows": 3, "drop": "", "sound": &"metal_break", "color": Color(0.84, 0.86, 0.88)},
	&"servers": {"size": Vector2(120, 230), "blows": 3, "drop": "", "sound": &"metal_break", "color": Color(0.3, 0.4, 0.5)},
	&"medicine": {"size": Vector2(120, 200), "blows": 2, "drop": "health", "sound": &"glass_break", "color": Color(0.8, 0.92, 0.9)},
	&"keg": {"size": Vector2(120, 130), "blows": 2, "drop": "health", "sound": &"wood_break", "color": Color(0.6, 0.38, 0.2)},
	&"pew": {"size": Vector2(200, 100), "blows": 2, "drop": "", "sound": &"wood_break", "color": Color(0.46, 0.3, 0.2)},
	# The Covenant's own goods.
	&"cargo": {"size": Vector2(170, 170), "blows": 3, "drop": "ammo", "sound": &"wood_break", "color": Color(0.42, 0.2, 0.24)},
	# These go up in flames once they give way.
	&"generator": {"size": Vector2(170, 140), "blows": 4, "drop": "", "sound": &"metal_break", "color": Color(0.86, 0.68, 0.24), "blast": 270.0},
	&"parked_car": {"size": Vector2(430, 160), "blows": 9, "drop": "", "sound": &"metal_break", "color": Color(0.5, 0.56, 0.62), "blast": 340.0},
	# Hollow brickwork with something behind it.
	&"hollow": {"size": Vector2(180, 300), "blows": 3, "drop": "", "sound": &"stone_break", "color": Color(0.6, 0.42, 0.36)},
	# Across the way. Nobody passes until they are down.
	&"barricade": {"size": Vector2(120, 300), "blows": 4, "drop": "", "sound": &"wood_break", "color": Color(0.58, 0.42, 0.28), "solid": true},
	&"grille": {"size": Vector2(90, 320), "blows": 5, "drop": "", "sound": &"metal_break", "color": Color(0.56, 0.58, 0.64), "solid": true},
}
const SPLINTER_RANGE: float = 190.0
## Whoever wants to pass a solid one has to break it: nobody jumps this high.
const WALL_HEIGHT: float = 560.0
const BLAST_DAMAGE: float = 70.0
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
## Set by a stage for the things that have to be wrecked: a mark hangs over them.
var is_target: bool = false

var _left: float = 1.0
var _age: float = 0.0
var _shake: float = 0.0
var _side: float = 1.0
var _last_swing: int = -1
var _box: Hurtbox = Hurtbox.new()
var _health: Health = Health.new()
var _combat: PlayerCombat
var _wall: Ledge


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
	if KINDS[kind].get("solid", false):
		_wall = Ledge.new()
		_wall.kind = &"barricade"
		_wall.width = KINDS[kind].size.x - 30.0
		_wall.height = WALL_HEIGHT
		_wall.position.x = position.x
		_wall.hide()
		get_parent().add_child.call_deferred(_wall)


func _exit_tree() -> void:
	if is_instance_valid(_wall):
		_wall.queue_free()


func is_solid() -> bool:
	return _wall != null and not is_broken


## Gives way at once, whatever it would still have taken.
func smash(side: float) -> void:
	_side = side
	_break.call_deferred()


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
	if is_target:
		_age += delta
		queue_redraw()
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
		AudioManager.play_at(KINDS[kind].sound, global_position, -9.0)
	else:
		_break.call_deferred()
	return Hurtbox.Result.BLOCKED


func _check_crash() -> void:
	for box: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		if box.team != Hurtbox.Team.ENEMY:
			continue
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
	# It can go to pieces before its first tick, right beside a blast.
	if not is_instance_valid(_combat):
		_combat = get_tree().get_first_node_in_group(&"player_combat")
	if _combat == null:
		return
	is_broken = true
	_age = 0.0
	_box.remove_from_group(Hurtbox.GROUP)
	if is_instance_valid(_wall):
		_wall.queue_free()
	broken.emit(self)
	AudioManager.play_at(KINDS[kind].sound, global_position)
	ImpactEffect.spawn(get_parent(), global_position + Vector2(0, -90.0), ImpactEffect.Style.CHOP, KINDS[kind].color, 96.0)
	for target: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		var along: float = (target.global_position.x - position.x) * _side
		if target != first and target.team == Hurtbox.Team.ENEMY and not target.health.is_dead() and along > -50.0 and along < maxf(SPLINTER_RANGE, KINDS[kind].size.x * 0.5 + 120.0) and target.elevation < KINDS[kind].size.y:
			_hurt(target, SPLINTER_DAMAGE, "SMASH")
	if KINDS[kind].has("blast"):
		get_tree().call_group(&"blast_effects", &"explode", global_position + Vector2(0, -70))
		AudioManager.play_at(&"explosion", global_position)
		Blast.detonate(self, KINDS[kind].blast, BLAST_DAMAGE, 0.15, "BLAST")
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
		if is_target:
			ObjectArt.paint_mark(ink, Vector2(0, -KINDS[kind].size.y - 40.0), _age)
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

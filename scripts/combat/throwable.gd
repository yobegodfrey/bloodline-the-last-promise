class_name Throwable
extends Node2D
## Something loose that can be picked up and thrown, or sent flying with a heavy blow. Wood breaks over the first
## head it meets, metal goes on through a whole row, and gas goes up in flames.

enum State { REST, HELD, FLYING, ROLLING, BROKEN }

const GROUP: StringName = &"throwables"
## size, damage, stagger, how many people it can hit in one throw, and how many throws it survives.
const KINDS: Dictionary = {
	&"box": {"size": Vector2(66, 62), "damage": 34.0, "stagger": 90.0, "hits": 1, "throws": 1},
	&"chair": {"size": Vector2(64, 96), "damage": 30.0, "stagger": 90.0, "hits": 1, "throws": 1},
	&"drum": {"size": Vector2(66, 90), "damage": 40.0, "stagger": 120.0, "hits": 4, "throws": 3, "rolls": true},
	&"gas": {"size": Vector2(46, 118), "damage": 18.0, "stagger": 70.0, "hits": 1, "throws": 1},
	&"bottle": {"size": Vector2(30, 52), "damage": 20.0, "stagger": 110.0, "hits": 1, "throws": 1, "stun": 1.1},
	&"bin": {"size": Vector2(62, 84), "damage": 24.0, "stagger": 120.0, "hits": 2, "throws": 2, "stun": 1.5, "rolls": true},
	&"tyre": {"size": Vector2(72, 72), "damage": 20.0, "stagger": 90.0, "hits": 6, "throws": 4, "rolls": true},
	## Too heavy to lift. A heavy blow sends it down the street.
	&"trolley": {"size": Vector2(116, 104), "damage": 30.0, "stagger": 120.0, "hits": 6, "throws": 3, "rolls": true, "fixed": true},
}
const SPEED: float = 1250.0
## Things further away than this need not ask whether he may lift them. His reach is much shorter.
const LIFT_RANGE: float = 520.0
const GRAVITY: float = 1700.0
const KNOCKBACK: float = 460.0
## Wood throws splinters, gas a fireball.
const SPLINTER_RADIUS: float = 125.0
const SPLINTER_DAMAGE: float = 14.0
const BLAST_RADIUS: float = 250.0
const BLAST_DAMAGE: float = 55.0
const PLAYER_SHARE: float = 0.2
const FRICTION: float = 620.0
## Slower than this a rolling drum is harmless.
const HARMLESS: float = 220.0
const FALLEN_TIME: float = 0.7
## With somebody this close, the button strikes instead of lifting.
const FIGHTING_RANGE: float = 190.0
const NOTICE_RANGE: float = 330.0
const INTERACTABLE: PackedScene = preload("res://scenes/gameplay/interactable.tscn")

@export var kind: StringName = &"box"
## Seconds until a new one stands here. 0 means never.
@export var respawn_time: float = 0.0

var ink: InkBatch = InkBatch.new()
var state: State = State.REST
## Height of its foot above the ground.
var altitude: float = 0.0
var velocity: Vector2 = Vector2.ZERO
## Whoever is hurt by it was hurt by Mabullet.
var credits_player: bool = true

var _combat: PlayerCombat
var _box: Hurtbox = Hurtbox.new()
var _health: Health = Health.new()
var _handle: Interactable
var _time: float = 0.0
var _spin: float = 0.0
var _throws: int = 0
var _swing_id: int = 0
var _struck: Array[Hurtbox] = []
var _home: float = 0.0
var _was_near: bool = true


func _ready() -> void:
	add_to_group(GROUP)
	position.y = Ledge.PLANE_Y
	_home = position.x
	altitude = Ledge.find_floor(position.x, 0.0)
	_health.maximum = 1.0
	add_child(_health)
	_box.team = Hurtbox.Team.NEUTRAL
	_box.health = _health
	_box.half_width = KINDS[kind].size.x * 0.5
	_box.body_height = KINDS[kind].size.y
	_box.interceptor = _intercept
	add_child(_box)
	_handle = INTERACTABLE.instantiate()
	_handle.verb = "Pick up"
	_handle.is_small = true
	_handle.monitorable = false
	add_child(_handle)
	_handle.interacted.connect(_on_lifted)


func _physics_process(delta: float) -> void:
	_time += delta
	if not is_instance_valid(_combat):
		_combat = get_tree().get_first_node_in_group(&"player_combat")
		return
	match state:
		State.REST:
			_rest()
		State.HELD:
			position.x = _combat.player.position.x + _combat.player.facing * 6.0
		State.FLYING, State.ROLLING:
			_move(delta)
		State.BROKEN:
			_fall_apart()
	_box.elevation = altitude
	# Lying still and far from him, it looks the same in every frame.
	var is_near: bool = state != State.REST or absf(_combat.player.position.x - position.x) < NOTICE_RANGE
	if is_near or _was_near:
		queue_redraw()
	_was_near = is_near


func get_hold_height() -> float:
	return 196.0


## Carried by the state that holds it.
func follow(height: float) -> void:
	altitude = height


## Leaves his hands. With somebody ahead it is aimed at the chest.
func throw(from_height: float, facing: int, target: Hurtbox) -> void:
	altitude = from_height
	var rise: float = 150.0
	if target != null:
		var time: float = maxf(absf(target.global_position.x - position.x) / SPEED, 0.12)
		rise = clampf((target.elevation + 70.0 - altitude + 0.5 * GRAVITY * time * time) / time, -620.0, 900.0)
	_launch(Vector2(SPEED * facing, rise))
	AudioManager.play(&"throw")


## Put down, or knocked out of his hands.
func drop() -> void:
	_launch(Vector2(0.0, 0.0))
	_throws -= 1


func is_free() -> bool:
	return state == State.REST


## Metal and rubber roll on. Everything else breaks.
func _can_roll() -> bool:
	return KINDS[kind].get("rolls", false)


func _get_sound() -> StringName:
	match kind:
		&"bottle":
			return &"glass_break"
		&"tyre":
			return &"tyre_bounce"
	return &"drum_hit" if _can_roll() else &"wood_break"


func _rest() -> void:
	var player: Player = _combat.player
	if absf(player.position.x - position.x) > LIFT_RANGE:
		# Far out of his reach. Looking for enemies around him would be for nothing.
		if _handle.monitorable:
			_handle.monitorable = false
		return
	var is_wanted: bool = _combat.is_armed and not KINDS[kind].get("fixed", false) and absf(player.height - altitude) < 60.0 and not _is_fight_near(player)
	if _handle.monitorable != is_wanted:
		_handle.monitorable = is_wanted


## The same button lifts and strikes, so in a brawl it strikes.
func _is_fight_near(player: Player) -> bool:
	return get_tree().get_nodes_in_group(Hurtbox.GROUP).any(func(box: Hurtbox) -> bool:
		return box.team == Hurtbox.Team.ENEMY and not box.health.is_dead() and absf(box.global_position.x - player.position.x) < FIGHTING_RANGE)


func _on_lifted() -> void:
	if state != State.REST or not _combat.player.state_machine.current.name in [&"Ground", &"Land"]:
		return
	_handle.monitorable = false
	state = State.HELD
	_combat.carried = self
	_combat.player.state_machine.change_to(&"Carry")


## Only blows of his that mean it: a heavy one sends it flying, and fire or bullets set off gas.
func _intercept(hit: HitData) -> Hurtbox.Result:
	if state != State.REST or hit.source == self:
		return Hurtbox.Result.IGNORED
	credits_player = hit.source is Player or hit.source.get(&"credits_player") == true
	# Nothing an enemy does sets it off, so it can only ever work for Mabullet.
	if not credits_player:
		return Hurtbox.Result.IGNORED
	if hit.kind == HitData.Kind.EXPLOSIVE or hit.kind == HitData.Kind.RANGED and kind == &"gas":
		_break.call_deferred()
		return Hurtbox.Result.HIT
	if hit.kind == HitData.Kind.HEAVY:
		var side: float = signf(hit.knockback.x) if hit.knockback.x != 0.0 else signf(position.x - hit.source.global_position.x)
		altitude += 24.0
		_launch(Vector2(SPEED * 0.85 * side, 330.0))
		return Hurtbox.Result.BLOCKED
	return Hurtbox.Result.IGNORED


func _launch(speed: Vector2) -> void:
	state = State.FLYING
	velocity = speed
	_throws += 1
	_swing_id = HitData.next_swing_id()
	_struck.clear()
	_handle.monitorable = false


func _move(delta: float) -> void:
	var before: float = position.x
	position.x += velocity.x * delta
	_spin += velocity.x * delta / 40.0
	if state == State.FLYING:
		velocity.y -= GRAVITY * delta
		altitude += velocity.y * delta
	if absf(velocity.x) > HARMLESS or kind == &"gas" and velocity != Vector2.ZERO:
		_strike(minf(before, position.x), maxf(before, position.x))
		if state == State.BROKEN:
			return
	if Ledge.find_wall(position.x, altitude) != null:
		position.x = before
		if not _can_roll():
			_break()
			return
		AudioManager.play_at(_get_sound(), global_position)
		velocity.x *= -0.35
	var ground: float = Ledge.find_floor(position.x, altitude + 30.0)
	if state == State.FLYING and altitude <= ground and velocity.y <= 0.0:
		altitude = ground
		_touch_down()
	elif state == State.ROLLING:
		if altitude > ground:
			state = State.FLYING
			velocity.y = 0.0
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
		if velocity.x == 0.0:
			_settle()
	if absf(position.x - _home) > 6000.0:
		queue_free()


func _touch_down() -> void:
	# Set down gently, it stays whole.
	if absf(velocity.x) < 60.0:
		_settle()
	elif _can_roll():
		AudioManager.play_at(_get_sound(), global_position, -4.0)
		state = State.ROLLING
		velocity = Vector2(velocity.x * 0.8, 0.0)
	else:
		_break()


func _settle() -> void:
	velocity = Vector2.ZERO
	_spin = 0.0
	if _throws >= KINDS[kind].throws:
		_break()
	else:
		state = State.REST


func _strike(from: float, to: float) -> void:
	var size: Vector2 = KINDS[kind].size
	for target: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		if target == _box or target.team == Hurtbox.Team.PLAYER or target in _struck or target.health.is_dead():
			continue
		var x: float = target.global_position.x
		var reach: float = target.half_width + size.x * 0.4
		if x < from - reach or x > to + reach or altitude > target.elevation + target.body_height or altitude + size.y < target.elevation:
			continue
		_struck.append(target)
		var hit: HitData = HitData.new()
		hit.damage = KINDS[kind].damage
		hit.stagger = KINDS[kind].stagger
		hit.armour_damage = 30.0
		hit.kind = HitData.Kind.HEAVY
		hit.knocks_down = not KINDS[kind].has("stun")
		hit.knockback = Vector2(signf(velocity.x) * KNOCKBACK, 0.0)
		hit.move = &"environment"
		hit.swing_id = _swing_id
		hit.source = _combat.player if credits_player else self
		var result: Hurtbox.Result = target.receive(hit)
		if result == Hurtbox.Result.IGNORED or result == Hurtbox.Result.DODGED:
			continue
		if result == Hurtbox.Result.HIT and target.team == Hurtbox.Team.ENEMY:
			_combat.credit_environment(target, hit, "THROW")
			_stun(target)
		if not _can_roll():
			_break(target)
			return
		AudioManager.play_at(_get_sound(), global_position)
		velocity.x *= 0.82
		if _struck.size() >= KINDS[kind].hits:
			_break()
			return



## Over the head with it: he needs a moment to find out where he is.
func _stun(target: Hurtbox) -> void:
	var enemy: Enemy = target.get_parent() as Enemy
	var seconds: float = KINDS[kind].get("stun", 0.0)
	if seconds > 0.0 and enemy != null and enemy.can_fight() and not enemy.data.is_boss and enemy.is_grounded() and not enemy.is_down():
		enemy.stagger(seconds)


## `first` has already been hit by the thing itself.
func _break(first: Hurtbox = null) -> void:
	if state == State.BROKEN:
		return
	state = State.BROKEN
	_time = 0.0
	velocity = Vector2.ZERO
	_handle.monitorable = false
	_box.remove_from_group(Hurtbox.GROUP)
	if kind == &"gas":
		var label: String = "BLAST" if credits_player else ""
		get_tree().call_group(&"blast_effects", &"explode", global_position + Vector2(0, -altitude - 50.0))
		AudioManager.play_at(&"explosion", global_position)
		Blast.detonate(self, BLAST_RADIUS, BLAST_DAMAGE, PLAYER_SHARE, label)
		return
	AudioManager.play_at(_get_sound(), global_position)
	ImpactEffect.spawn(get_parent(), global_position + Vector2(0, -altitude - 30.0), ImpactEffect.Style.CHOP, Color(0.85, 0.6, 0.35), 58.0)
	if kind in [&"box", &"chair"] and credits_player:
		_splinter(first)


func _splinter(first: Hurtbox) -> void:
	for target: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		if target == first or target.team != Hurtbox.Team.ENEMY or target.health.is_dead() \
				or absf(target.global_position.x - position.x) > SPLINTER_RADIUS or absf(target.elevation - altitude) > 160.0:
			continue
		var hit: HitData = HitData.new()
		hit.damage = SPLINTER_DAMAGE
		hit.stagger = 40.0
		hit.move = &"environment"
		hit.knockback = Vector2(180.0 * signf(target.global_position.x - position.x), 0.0)
		hit.swing_id = _swing_id
		hit.source = _combat.player
		if target.receive(hit) == Hurtbox.Result.HIT:
			_combat.credit_environment(target, hit, "THROW")


func _fall_apart() -> void:
	if _time < FALLEN_TIME:
		return
	if respawn_time <= 0.0:
		queue_free()
	elif _time > respawn_time:
		position.x = _home
		altitude = Ledge.find_floor(_home, 0.0)
		_throws = 0
		_spin = 0.0
		_box.add_to_group(Hurtbox.GROUP)
		state = State.REST


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	if state == State.BROKEN:
		if _time < FALLEN_TIME and kind != &"gas":
			_paint_pieces(_time / FALLEN_TIME)
		return
	var size: Vector2 = KINDS[kind].size
	var ground: float = Ledge.find_floor(position.x, altitude + 30.0)
	ink.draw_colored_polygon(FigureArt._oval(Vector2(0, -ground), Vector2(size.x * 0.6, size.x * 0.14)), Color(0, 0, 0, 0.38))
	var middle: Vector2 = Vector2(0, -altitude - size.y * 0.5)
	ObjectArt.paint(ink, Transform2D(_spin, middle) * Transform2D(0.0, Vector2(0, size.y * 0.5)), kind)
	if state == State.REST and _combat != null and absf(_combat.player.position.x - position.x) < NOTICE_RANGE:
		ObjectArt.paint_mark(ink, Vector2(0, -altitude - size.y - 26.0), _time)


func _paint_pieces(share: float) -> void:
	for i: int in 9:
		var way: Vector2 = Vector2.from_angle(TAU * fmod(i * 0.618, 1.0))
		var at: Vector2 = Vector2(0, -altitude - 30.0) + way * (30.0 + share * 150.0) + Vector2(0, share * share * 170.0)
		at.y = minf(at.y, -4.0)
		ink.draw_set_transform_matrix(Transform2D(share * 9.0 + i, at))
		InkArt.box(ink, Rect2(-13, -4, 26, 8), Color(ObjectArt.COLORS[kind], 1.0 - share), 2.5)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)

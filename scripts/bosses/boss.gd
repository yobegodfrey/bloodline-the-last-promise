class_name Boss
extends Enemy
## Shared boss behaviour: an introduction, phases that cannot be skipped, and a defeat.
## What makes each boss different lives in its BossData and BossPhases.

signal introduced(boss: Boss)
signal phase_started(boss: Boss, phase: BossPhase)

const INTRO_TIME: float = 2.2
const PHASE_TIME: float = 1.6
const COVER_DISTANCE: float = 60.0
const COUNTER_RANGE: float = 330.0
## Swings further apart than this do not count as one string.
const SWING_MEMORY: float = 1.6
const COUNTER_HURRY: float = 0.7
const COUNTER_PAUSE: float = 3.0
## Blows he remembers, and how often he must have seen one before it hurts him less.
const MEMORY: int = 8
const SEEN_BEFORE: int = 3
## Shakes off someone who has just had his way with him.
const BREAK_FREE_RANGE: float = 230.0
const BREAK_FREE_PAUSE: float = 7.0

## Blows in one chain at most, for captains and for bosses, on Medium and on Hard. A boss adds one in his later
## phases on Hard.
const CHAIN_LENGTH: Array = [[3, 3], [4, 4]]
const CHAIN_CHANCE: Array = [[0.2, 0.25], [0.45, 0.6]]
## A blow that went past him makes a boss go after him.
const MISSED_CHANCE: float = 0.12

var phase_index: int = 0
## Where he takes cover during a phase that uses it.
var cover_spot: Vector2 = Vector2.ZERO

var _summon_wait: float = 0.0
var _armour_wait: float = 0.0
var _swings: int = 0
var _swing_time: float = 0.0
var _counter_wait: float = 0.0
var _free_wait: float = 0.0
var _phases: Array[BossPhase] = []
var _seen: Array[StringName] = []
var _seen_swing: int = -1
var _seen_scale: float = 1.0
var _shove: EnemyMove
## Blows of the present chain.
var _chain: Array[EnemyMove] = []
var _has_improvised: bool = false
var _needs_rest: bool = false


func _ready() -> void:
	_phases = data.phases.filter(func(phase: BossPhase) -> bool: return phase.lowest_level <= GameSession.difficulty.level)
	super()
	_set_phase(0)
	health.armour_broken.connect(func() -> void: _armour_wait = data.armour_return)
	player.combat.swing_started.connect(_on_player_swing)
	change_state(State.SCRIPTED)
	_announce.call_deferred()


func _physics_process(delta: float) -> void:
	super(delta)
	if state in [State.SCRIPTED, State.DEAD]:
		return
	_swing_time += delta
	_counter_wait = maxf(_counter_wait - delta, 0.0)
	_free_wait = maxf(_free_wait - delta, 0.0)
	_update_helpers(delta)
	if _armour_wait > 0.0:
		_armour_wait -= delta
		if _armour_wait <= 0.0:
			health.armour = health.maximum_armour
			sounded.emit(&"block")


func get_phase() -> BossPhase:
	return _phases[phase_index]


## Every phase of this fight, on this difficulty.
func get_phases() -> Array[BossPhase]:
	return _phases


func get_moves() -> Array[EnemyMove]:
	return get_phase().moves


func get_speed_scale() -> float:
	return get_phase().speed_scale * super()


func get_cooldown() -> float:
	return super() * get_phase().cooldown_scale


func get_stagger_guard() -> float:
	return super() * GameSession.difficulty.boss_guard


func is_in_cover() -> bool:
	return get_phase().holds_cover and absf(position.x - cover_spot.x) < COVER_DISTANCE and not is_attacking()


func _announce() -> void:
	introduced.emit(self)
	# Everyone has an entrance of their own.
	sounded.emit(StringName("sign_%s" % data.id))


func _update_helpers(delta: float) -> void:
	var phase: BossPhase = get_phase()
	if phase.summon == null:
		return
	_summon_wait -= delta
	if _summon_wait > 0.0 or director.enemies.size() > phase.most_helpers:
		return
	_summon_wait = phase.summon_interval
	director.summon(phase.summon)
	shield_left = phase.shield
	sounded.emit(&"alert")


func _update_state(delta: float) -> void:
	if state != State.SCRIPTED:
		if state == State.STAGGER and time >= _stagger_time and _break_free():
			return
		super(delta)
		return
	face_player()
	if time >= (INTRO_TIME if phase_index == 0 else PHASE_TIME):
		change_state(State.ENGAGE)


func _intercept(hit: HitData) -> Hurtbox.Result:
	if data.heavy_armour and hit.kind in [HitData.Kind.LIGHT, HitData.Kind.RANGED]:
		hit.armour_damage = 0.0
	if state != State.SCRIPTED and is_in_cover() and not hit.is_fury and hit.kind != HitData.Kind.EXPLOSIVE:
		sounded.emit(&"block")
		return Hurtbox.Result.BLOCKED
	hit.damage *= _get_surprise(hit)
	return super(hit)


## What he has seen again and again hurts him less, so no single string beats him. Easy turns this off.
func _get_surprise(hit: HitData) -> float:
	if hit.move == &"" or hit.is_fury or GameSession.difficulty.boss_repeat_damage >= 1.0:
		return 1.0
	if hit.swing_id != _seen_swing:
		_seen_swing = hit.swing_id
		_seen_scale = GameSession.difficulty.boss_repeat_damage if _seen.count(hit.move) >= SEEN_BEFORE else 1.0
		_seen.append(hit.move)
		if _seen.size() > MEMORY:
			_seen.pop_front()
	return _seen_scale


## Back in his senses with Mabullet still upon him, he throws him off. It is announced and can be parried like any blow.
func _break_free() -> bool:
	if not GameSession.difficulty.boss_breaks_free or _free_wait > 0.0 or get_phase().holds_cover or absf(player.position.x - position.x) > BREAK_FREE_RANGE:
		return false
	_free_wait = BREAK_FREE_PAUSE
	if _shove == null:
		_shove = _make_shove()
	if not self in director.attackers:
		director.attackers.append(self)
	attack.start(_shove)
	return true


## The next blow of a chain that nobody planned, or null when he has had enough. It depends on where Mabullet is now, so a
## boss flows from one attack into another instead of standing still between them. On Easy he never does this.
func improvise(strikes: int, has_hit: bool) -> EnemyMove:
	var kind: BossData = data as BossData
	var level: int = GameSession.difficulty.level
	if kind.chain == 0 or level == 0 or _needs_rest or get_phase().holds_cover or player.combat.health.is_dead():
		return null
	var is_late: bool = phase_index > 0
	var most: int = CHAIN_LENGTH[kind.chain - 1][level - 1] + int(is_late and level == 2 and kind.chain == 2)
	var chance: float = CHAIN_CHANCE[kind.chain - 1][level - 1] + (0.0 if has_hit or kind.chain == 1 else MISSED_CHANCE)
	if strikes >= most or randf() >= chance:
		return null
	var gap: float = absf(player.global_position.x - global_position.x)
	var options: Array[EnemyMove] = []
	for move: EnemyMove in get_moves():
		var is_near: bool = gap >= move.distance.x and gap <= move.distance.y + move.attack.lunge * move.attack.active + 40.0
		# No gun in the middle of a brawl, nothing twice in a row, and never two shocks of the ground in one chain.
		if move.kind in [EnemyMove.Kind.SHOT, EnemyMove.Kind.LOB] or not is_near or move == attack.move or move in _chain and move.kind == EnemyMove.Kind.SLAM:
			continue
		# After a blow that cannot be parried comes one that can, except on Hard.
		if level < 2 and not move.can_parry and not attack.move.can_parry:
			continue
		options.append(move)
	if options.is_empty():
		return null
	var chosen: EnemyMove = options[0]
	if kind.chain == 1:
		# A captain goes through what he knows in order.
		for move: EnemyMove in options:
			if get_moves().find(move) > get_moves().find(attack.move):
				chosen = move
				break
	else:
		var fresh: Array[EnemyMove] = options.filter(func(move: EnemyMove) -> bool: return not move in _chain)
		chosen = (fresh if not fresh.is_empty() else options).pick_random()
	_has_improvised = true
	return chosen


## Called for every blow, so that a chain does not repeat itself.
func note_blow(move: EnemyMove, strikes: int) -> void:
	if strikes <= 1:
		_chain.clear()
		# Whoever has just given everything keeps to what he had planned the next time.
		_needs_rest = _has_improvised
		_has_improvised = false
	_chain.append(move)
	if strikes > 1:
		sounded.emit(StringName("chain_%s" % ["low", "mid", "high"][mini(strikes - 2, 2)]))


static func _make_shove() -> EnemyMove:
	var blow: AttackData = AttackData.new()
	blow.startup = 0.55
	blow.active = 0.1
	blow.recovery = 0.6
	blow.knockback = 640.0
	blow.lunge = 0.0
	var move: EnemyMove = EnemyMove.new()
	move.attack = blow
	move.damage = 6.0
	move.reach = 200.0
	move.style = &"shield_bash"
	return move


func _on_player_swing(_attack: AttackData) -> void:
	var phase: BossPhase = get_phase()
	if phase.counter == null or not is_instance_valid(player):
		return
	var offset: Vector2 = player.global_position - global_position
	if offset.length() > COUNTER_RANGE:
		return
	_swings = _swings + 1 if _swing_time < SWING_MEMORY else 1
	_swing_time = 0.0
	if _swings >= phase.counter_after and _counter_wait <= 0.0 and state in [State.ENGAGE, State.BLOCK, State.DODGE, State.STAGGER]:
		_swings = 0
		_counter_wait = COUNTER_PAUSE
		_guard_left = get_stagger_guard()
		if not self in director.attackers:
			director.attackers.append(self)
		attack.start(phase.counter, COUNTER_HURRY)


func _on_damaged(hit: HitData, amount: float) -> void:
	super(hit, amount)
	if health.lower_limit > 0.0 and health.current <= health.lower_limit:
		attack.cancel()
		_set_phase(phase_index + 1)
		change_state(State.SCRIPTED)
		phase_started.emit(self, get_phase())
		sounded.emit(&"roar")


func _set_phase(index: int) -> void:
	phase_index = index
	var phase: BossPhase = get_phase()
	var is_last: bool = index + 1 >= _phases.size()
	health.lower_limit = 0.0 if is_last else _phases[index + 1].starts_at * health.maximum
	health.maximum_armour = maxf(phase.armour, data.armour if index == 0 else 0.0)
	health.armour = health.maximum_armour
	shield_full = phase.shield
	shield_left = phase.shield
	_armour_wait = 0.0
	_summon_wait = 1.0
	if phase.holds_cover:
		# The far end of the arena, so the player has to cross it or shoot.
		var bounds: Rect2 = director.bounds
		var is_right: bool = player.position.x < bounds.get_center().x
		cover_spot = Vector2(bounds.end.x - 260.0 if is_right else bounds.position.x + 260.0, Ledge.PLANE_Y)

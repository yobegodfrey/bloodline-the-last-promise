class_name Enemy
extends CharacterBody2D
## An enemy's body: health, reactions and movement. EnemyBrain decides and EnemyAttack strikes.

signal state_changed(state: State)
signal defeated(enemy: Enemy)
signal sounded(sound: StringName)
## A short word for everyone to read. True when it means danger.
signal called_out(word: String, is_threat: bool)
## The blow that killed him took something off. See Dismemberment.
signal severed(cut: StringName, hit: HitData)

enum State {
	PATROL, ALERT, ENGAGE, WINDUP, STRIKE, RECOVER, BLOCK, DODGE, STAGGER, KNOCKDOWN, GETUP, DEAD, SCRIPTED,
	## Thrown into the air, where he can be hit again.
	LAUNCHED,
	## Held by a finisher.
	EXECUTED,
	## Calls the others on.
	RALLY,
}

const GRAVITY: float = 3000.0
const LAUNCH: float = 460.0
const FRICTION: float = 1700.0
const AIR_FRICTION: float = 250.0
const ACCELERATION: float = 2600.0
const ALERT_TIME: float = 0.45
const BLOCK_TIME: float = 0.7
const DODGE_TIME: float = 0.3
const DODGE_SPEED: float = 760.0
const STAGGER_TIME: float = 0.5
const DOWN_TIME: float = 1.05
const GETUP_TIME: float = 0.35
const DEAD_TIME: float = 1.9
## Added when he was cut, so there is time to fall apart.
const CUT_TIME: float = 1.0
## Launched bodies fall slowly, but not for ever: after this time nothing holds them up.
const LAUNCH_GRAVITY: float = 0.52
const LONGEST_JUGGLE: float = 2.6
const JUGGLE_LIFT: float = 330.0
const SLAM_SPEED: float = 1900.0
const SLAM_DAMAGE: float = 14.0
const SLAM_RADIUS: float = 190.0
## A finisher that never ends lets go by itself.
const LONGEST_EXECUTION: float = 2.6
## Health shares at which someone can be finished: lying down, and off balance.
const FINISH_DOWN: float = 0.45
const FINISH_STAGGERED: float = 0.25
## The first light blow below this share leaves him reeling, which is the opening for a finisher.
const REEL_SHARE: float = 0.22
const REEL_TIME: float = 1.4
## Someone hit by several quick blows in a row stops flinching for a moment. Heavy blows and launchers still move him,
## so mashing one button is never enough. How many it takes is set by the difficulty.
const FLINCH_MEMORY: float = 1.1
const SHRUG_TIME: float = 1.5
## Bonus for the first blow on someone who has not noticed him.
const SURPRISE_DAMAGE: float = 3.0
const RALLY_TIME: float = 1.0
const RALLY_EFFECT: float = 5.0
## Height of a jump over somebody.
const VAULT_HEIGHT: float = 270.0
## Share of his health below which his temper shows.
const TEMPER_SHARE: float = 0.38
## Nobody takes less than this from a swing, however many it hits.
const LEAST_SHARE: float = 0.45
const ATTACK_STATES: Array[State] = [State.WINDUP, State.STRIKE, State.RECOVER]

@export var data: EnemyData

var player: Player
var director: EncounterDirector
var state: State = State.PATROL
## Seconds spent in the current state.
var time: float = 0.0
var facing: int = -1
## False until he has noticed Mabullet.
var is_aware: bool = false
var height: float = 0.0
var floor_height: float = 0.0
## Something solid that stopped him in the last tick.
var wall: Ledge
## Set while a finisher holds him. The picture asks it for a pose.
var executioner: PlayerExecuteState
## The blow that felled him, which decides how he falls.
var last_hit: HitData
## What it took off, or empty.
var cut: StringName = &""
## Whether he was lying down when it came.
var died_lying: bool = false
var shield_left: float = 0.0
var shield_full: float = 0.0
## Clothing from Cast.OUTFITS, set by the encounter.
var outfit: StringName = &""
## Side of the player (x) and extra distance (y) where it waits. Set by the director.
var station: Vector2 = Vector2(1.0, 0.0)
## Turning over in the air on the way to the other side.
var is_vaulting: bool = false
## A roll along the ground. Only for those whose data says so.
var roll: EnemyRoll = EnemyRoll.new(self)
## Mabullet has rolled through to his other side during the last attack.
var was_passed: bool = false
## Seconds spent outside the arena. The director lets him in.
var lost_time: float = 0.0

var _vertical_speed: float = 0.0
var _poise_left: float = 0.0
var _guard_left: float = 0.0
var _stagger_time: float = STAGGER_TIME
var _wanted: Vector2 = Vector2.ZERO
var _juggle: int = 0
var _juggle_time: float = 0.0
var _fall_guard: float = 0.0
var _is_slammed: bool = false
var _bounced: bool = false
var _downed_hits: int = 0
var _has_reeled: bool = false
var _flinches: int = 0
var _flinch_time: float = 0.0
var _shrug_left: float = 0.0
var _falls: int = 0
var _has_temper: bool = false
var _side: float = 0.0
var _full_height: float = 0.0

## `data` with the difficulty applied.
var _poise: float = 0.0
var _fall_guard_time: float = 0.0
var _juggle_limit: int = 0

@onready var health: Health = $Health
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var brain: EnemyBrain = $Brain
@onready var attack: EnemyAttack = $Attack


func _ready() -> void:
	var difficulty: DifficultyData = GameSession.difficulty
	health.maximum = data.health * get_toughness(data, difficulty)
	health.maximum_armour = data.armour
	health.refill()
	shield_full = data.shield
	shield_left = shield_full
	_poise = data.poise * (1.0 if data.is_boss else difficulty.enemy_poise)
	_fall_guard_time = data.fall_guard * difficulty.fall_guard
	_juggle_limit = ceili(data.juggle_limit * difficulty.juggle)
	_poise_left = _poise
	hurtbox.body_height *= data.size
	hurtbox.half_width *= data.size
	_full_height = hurtbox.body_height
	hurtbox.is_boss = data.is_boss
	hurtbox.fury_damage_scale = data.fury_damage_scale
	hurtbox.interceptor = _intercept
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	player.combat.swing_started.connect(brain.on_player_swing)
	player.combat.left_open.connect(brain.on_opening)


## How much more somebody withstands on this difficulty. People with guns gain only half as much: they hurt from afar, so
## reaching one of them has to pay.
static func get_toughness(kind: EnemyData, difficulty: DifficultyData) -> float:
	if kind.is_boss:
		return difficulty.boss_health
	return lerpf(1.0, difficulty.enemy_health, 0.5) if kind.slot == EnemyData.Slot.RANGED else difficulty.enemy_health


func _physics_process(delta: float) -> void:
	time += delta
	if state != State.STAGGER and state != State.KNOCKDOWN:
		_guard_left = maxf(_guard_left - delta, 0.0)
	_poise_left = minf(_poise_left + _poise * 0.3 * delta, _poise)
	_shrug_left = maxf(_shrug_left - delta, 0.0)
	_flinch_time = maxf(_flinch_time - delta, 0.0)
	if _flinch_time <= 0.0:
		_flinches = 0
	if not state in [State.KNOCKDOWN, State.LAUNCHED, State.GETUP]:
		_fall_guard = maxf(_fall_guard - delta, 0.0)
	_apply_gravity(delta)
	_wanted = Vector2.ZERO
	_watch_player()
	_update_state(delta)
	var rate: float = FRICTION if _wanted.is_zero_approx() else ACCELERATION
	if not is_grounded():
		rate = AIR_FRICTION
	velocity = velocity.move_toward(_wanted, rate * delta)
	velocity.y = 0.0
	var before: float = position.x
	move_and_slide()
	position.y = Ledge.PLANE_Y
	wall = Ledge.push_out(self, height, before)
	hurtbox.elevation = height
	if data.rolls:
		var turn: float = get_roll().x
		hurtbox.body_height = _full_height * (EnemyRoll.CURLED if turn > 0.0 and turn < 1.0 else 1.0)


## Asks to move this way during the current tick.
func steer(direction: Vector2, speed: float) -> void:
	if is_grounded():
		_wanted = Vector2(clampf(direction.x, -1.0, 1.0) * speed, 0.0)


## How much of a jump over somebody is done, from 0 to 1.
func get_vault_share() -> float:
	var speed: float = sqrt(2.0 * GRAVITY * VAULT_HEIGHT)
	return clampf((speed - _vertical_speed) / (2.0 * speed), 0.0, 1.0)


func is_grounded() -> bool:
	return height <= floor_height and _vertical_speed <= 0.0


## Lying on the ground, where low attacks and finishers reach him.
func is_down() -> bool:
	return state == State.KNOCKDOWN and is_grounded()


func is_finishable() -> bool:
	if data.is_boss or health.is_dead() or health.armour > 0.0 or not is_grounded():
		return false
	var share: float = health.current / health.maximum
	var scale: float = GameSession.difficulty.finish_share
	return is_down() and share <= FINISH_DOWN * scale or state == State.STAGGER and share <= FINISH_STAGGERED * scale


## A jump onto or over something, always high enough.
func leap(to_x: float, to_height: float) -> void:
	var rise: float = maxf(to_height - height, 0.0) + 70.0
	_vertical_speed = sqrt(2.0 * GRAVITY * rise)
	var time_up: float = _vertical_speed / GRAVITY + sqrt(2.0 * maxf(height + rise - to_height, 1.0) / GRAVITY)
	velocity = Vector2(clampf((to_x - position.x) / time_up, -900.0, 900.0), 0.0)



## Over somebody's head, turning once in the air.
func vault(to_x: float) -> void:
	_vertical_speed = sqrt(2.0 * GRAVITY * VAULT_HEIGHT)
	velocity = Vector2((to_x - position.x) / (2.0 * _vertical_speed / GRAVITY), 0.0)
	is_vaulting = true
	sounded.emit(&"evade")


## Along the ground to `to_x`, facing the way he goes.
func roll_to(to_x: float) -> void:
	change_state(State.DODGE)
	roll.start(to_x)
	sounded.emit(&"roll")


## How much of a roll is done (x) and how far he has got up after it (y), both from 0 to 1. x is negative when he is not
## rolling. A roll is either a dodge or a blow with the style "roll".
func get_roll() -> Vector2:
	if state == State.DODGE and roll.is_active:
		return Vector2(roll.turn, roll.get_rise())
	if attack.move != null and attack.move.style == &"roll":
		if state == State.STRIKE:
			return Vector2(clampf(time / attack.move.attack.active, 0.0, 1.0), 0.0)
		if state == State.RECOVER and time < EnemyRoll.RISE_TIME:
			return Vector2(1.0, time / EnemyRoll.RISE_TIME)
	return Vector2(-1.0, 0.0)


## Seconds the body stays.
func get_dead_time() -> float:
	return DEAD_TIME + (CUT_TIME if cut != &"" else 0.0)


## Taken hold of by a finisher.
func hold_for(state_node: PlayerExecuteState) -> void:
	attack.cancel()
	executioner = state_node
	velocity = Vector2.ZERO
	change_state(State.EXECUTED)


## Let go before the end, because the finisher was interrupted.
func release() -> void:
	if state == State.EXECUTED:
		executioner = null
		stagger()


## Runs away, for example when the boss has fallen.
func give_up() -> void:
	attack.cancel()
	hurtbox.remove_from_group(Hurtbox.GROUP)
	change_state(State.DEAD)


func change_state(next: State) -> void:
	is_aware = is_aware or not next in [State.PATROL, State.DEAD]
	state = next
	time = 0.0
	roll.is_active = false
	state_changed.emit(next)


func is_attacking() -> bool:
	return state in ATTACK_STATES


func can_fight() -> bool:
	return state != State.DEAD and state != State.SCRIPTED


func face_player() -> void:
	var offset: float = player.global_position.x - global_position.x
	if absf(offset) > 4.0:
		facing = 1 if offset > 0.0 else -1


func wake_up() -> void:
	if state == State.PATROL:
		face_player()
		sounded.emit(&"alert")
		change_state(State.ALERT)


func stagger(seconds: float = STAGGER_TIME) -> void:
	attack.cancel()
	_stagger_time = seconds
	_poise_left = _poise
	_guard_left = get_stagger_guard()
	change_state(State.STAGGER)


func has_hit_wall() -> bool:
	return wall != null or is_on_wall() and absf(get_wall_normal().x) > 0.7


## Called when the player guards one of this enemy's blows.
func on_parried() -> void:
	velocity = Vector2(-facing * 240.0, 0.0)
	stagger(0.9)


## Bosses override these three to change with their phase.
func get_moves() -> Array[EnemyMove]:
	return data.moves


func get_stagger_guard() -> float:
	return data.stagger_guard


func get_speed_scale() -> float:
	return director.speed_scale * (1.15 if get_temper() in [&"desperate", &"rage"] else 1.0)


func get_cooldown() -> float:
	return data.cooldown * GameSession.difficulty.cooldown_scale * (0.6 if get_temper() == &"desperate" else 1.0)


## Chance that he sees through what Mabullet is doing.
func get_reading() -> float:
	return data.wits * GameSession.difficulty.read_chance


## The way he fights once he is badly hurt, or empty.
func get_temper() -> StringName:
	return data.temper if _has_temper else &""


func get_swing_sound() -> StringName:
	return EnemySounds.get_swing(self)


## Notices when Mabullet passes through to the other side during an attack.
func _watch_player() -> void:
	var side: float = signf(player.global_position.x - global_position.x)
	if is_attacking() and _side != 0.0 and side != _side and not player.is_airborne():
		was_passed = true
	elif state == State.ENGAGE and time > 0.2:
		was_passed = false
	_side = side


func _update_state(delta: float) -> void:
	match state:
		State.PATROL, State.ENGAGE:
			if is_grounded():
				brain.update(delta)
		State.ALERT:
			face_player()
			if time >= ALERT_TIME:
				change_state(State.ENGAGE)
		State.WINDUP, State.STRIKE, State.RECOVER:
			attack.update(delta)
		State.BLOCK:
			face_player()
			_end_after(BLOCK_TIME, State.ENGAGE)
		State.DODGE:
			if roll.is_active:
				velocity.x = roll.update(delta)
				_wanted = Vector2(velocity.x, 0.0)
				_end_after(EnemyRoll.TIME, State.ENGAGE)
			else:
				_end_after(DODGE_TIME, State.ENGAGE)
		State.STAGGER:
			_end_after(_stagger_time, State.ENGAGE)
		State.LAUNCHED:
			_juggle_time += delta
			if is_grounded():
				_touch_down()
		State.KNOCKDOWN:
			if not is_grounded():
				time = 0.0
			if time >= DOWN_TIME:
				_fall_guard = _fall_guard_time
				change_state(State.GETUP)
		State.GETUP:
			if time >= GETUP_TIME:
				brain.rest()
				change_state(State.ENGAGE)
		State.RALLY:
			face_player()
			if time >= RALLY_TIME:
				director.rally(self, RALLY_EFFECT)
				change_state(State.ENGAGE)
		State.EXECUTED:
			if time >= LONGEST_EXECUTION:
				release()
		State.DEAD:
			if time >= get_dead_time():
				queue_free()


func _end_after(seconds: float, next: State) -> void:
	if time >= seconds:
		change_state(next)


func _apply_gravity(delta: float) -> void:
	if state == State.EXECUTED:
		return
	floor_height = Ledge.find_floor(position.x, height)
	if is_grounded():
		height = floor_height
		is_vaulting = false
		return
	var floats: bool = state == State.LAUNCHED and not _is_slammed and _can_juggle()
	_vertical_speed -= GRAVITY * (LAUNCH_GRAVITY if floats else 1.0) * delta
	height += _vertical_speed * delta
	if height <= floor_height and _vertical_speed <= 0.0:
		height = floor_height
		_vertical_speed = 0.0
		is_vaulting = false


func _can_juggle() -> bool:
	return _juggle < _juggle_limit and _juggle_time < LONGEST_JUGGLE


## Back on the ground after a flight. A slam shakes everyone nearby and throws him up once more.
func _touch_down() -> void:
	velocity.x *= 0.45
	if _is_slammed and not _bounced:
		_bounced = true
		_vertical_speed = 420.0
		sounded.emit(&"slam_body")
		get_tree().call_group(&"blast_effects", &"slam", global_position + Vector2(0.0, -height))
		_shake_neighbours()
		var hit: HitData = HitData.new()
		hit.damage = SLAM_DAMAGE
		hit.source = player
		hit.hits_downed = true
		hit.weapon = last_hit.weapon if last_hit != null else &""
		health.apply(hit)
		return
	# He comes down hard, thrown through the air or only off his feet.
	sounded.emit(&"body")
	if state == State.LAUNCHED:
		change_state(State.KNOCKDOWN)


func _shake_neighbours() -> void:
	for other: Enemy in director.enemies:
		if other != self and other.is_grounded() and absf(other.position.x - position.x) < SLAM_RADIUS and other.can_fight() and not other.data.is_boss and other.data.size <= 1.25:
			other.velocity = Vector2(260.0 * (1.0 if other.position.x >= position.x else -1.0), 0.0)
			other.stagger()


func _intercept(hit: HitData) -> Hurtbox.Result:
	if hit.is_execution:
		return Hurtbox.Result.HIT
	# Things keep their worth, however much more people withstand.
	if hit.move == &"environment" and not data.is_boss:
		hit.damage *= get_toughness(data, GameSession.difficulty)
	if state in [State.SCRIPTED, State.GETUP, State.EXECUTED]:
		return Hurtbox.Result.IGNORED
	if is_down() and time > 0.1:
		# Only blows aimed at the ground reach him, and only a few of them.
		if hit.kind != HitData.Kind.EXPLOSIVE and (not hit.hits_downed or _downed_hits >= 2):
			return Hurtbox.Result.IGNORED
		_downed_hits += 1
	if state == State.DODGE and (not roll.is_active or roll.is_safe()):
		return Hurtbox.Result.DODGED
	if state == State.PATROL and hit.source is Player:
		# A quiet takedown works the same on every difficulty.
		hit.damage *= SURPRISE_DAMAGE * get_toughness(data, GameSession.difficulty)
	_weaken(hit)
	if hit.is_fury or hit.kind == HitData.Kind.EXPLOSIVE or not _guards_against(hit):
		return Hurtbox.Result.HIT
	if hit.kind != HitData.Kind.HEAVY:
		sounded.emit(EnemySounds.get_block(self))
		if hit.kind == HitData.Kind.LIGHT:
			brain.on_blocked()
		return Hurtbox.Result.BLOCKED
	# Heavy attacks smash through a raised guard at once, and wear a shield down.
	if state != State.BLOCK:
		sounded.emit(EnemySounds.get_block(self))
		shield_left -= hit.stagger
		if shield_left > 0.0:
			velocity = hit.knockback * 0.5
			return Hurtbox.Result.BLOCKED
	sounded.emit(&"guard_break")
	called_out.emit("GUARD BROKEN", false)
	stagger(1.1)
	return Hurtbox.Result.HIT



## A swing through a crowd spends itself, and a move used too often is expected. Easy turns both off.
func _weaken(hit: HitData) -> void:
	if data.is_boss or hit.is_fury or not hit.source is Player or hit.kind not in [HitData.Kind.LIGHT, HitData.Kind.HEAVY]:
		return
	var difficulty: DifficultyData = GameSession.difficulty
	if hit.order >= 2:
		hit.damage *= maxf(1.0 - difficulty.crowd_loss * (hit.order - 1), LEAST_SHARE)
	if difficulty.stale_damage < 1.0 and hit.move != &"" and player.combat.memory.note(hit):
		hit.damage *= difficulty.stale_damage
		if hit.order == 0:
			player.combat.combo.stale.emit()


## A shield covers the front except while attacking or off balance, which is the player's opening.
func _guards_against(hit: HitData) -> bool:
	var shielded: bool = shield_left > 0.0 and state in [State.PATROL, State.ALERT, State.ENGAGE]
	if not shielded and state != State.BLOCK:
		return false
	return (hit.source.global_position.x - global_position.x) * facing >= 0.0


func _on_damaged(hit: HitData, _amount: float) -> void:
	last_hit = hit
	if randf() < 0.45:
		sounded.emit(EnemySounds.get_voice(self, &"grunt"))
	if state == State.PATROL:
		wake_up()
	director.alert_all()
	_check_temper()
	if state in [State.SCRIPTED, State.EXECUTED] or is_down():
		return
	# Armour keeps him standing until it breaks.
	if health.armour > 0.0:
		return
	if state == State.LAUNCHED:
		_take_air_hit(hit)
		return
	if hit.launch > 0.0 and _can_be_launched(hit):
		_launch(hit)
		return
	if _guard_left > 0.0 and state != State.STAGGER:
		return
	if _shrugs_off(hit):
		return
	_poise_left -= hit.stagger
	if hit.knocks_down and hit.stagger >= _poise * 0.5 and _fall_guard <= 0.0:
		_fall(hit)
	elif not _has_reeled and not data.is_boss and health.current <= health.maximum * REEL_SHARE and state != State.KNOCKDOWN:
		_has_reeled = true
		velocity = hit.knockback * 0.6
		stagger(REEL_TIME)
	elif _poise_left <= 0.0 and state != State.KNOCKDOWN:
		velocity = hit.knockback
		# Being hit must not cut short, or endlessly renew, a longer opening such as a broken guard.
		if state != State.STAGGER or _stagger_time - time < STAGGER_TIME:
			stagger()
	else:
		velocity += hit.knockback * 0.3



func _check_temper() -> void:
	if _has_temper or data.temper == &"" or not GameSession.difficulty.has_tempers or health.current > health.maximum * TEMPER_SHARE:
		return
	_has_temper = true
	called_out.emit("RAGE!" if data.temper == &"rage" else ("DESPERATE" if data.temper == &"desperate" else "FALLS BACK"), true)
	sounded.emit(EnemySounds.get_shout(self))
	if data.temper == &"rage":
		# He stops feeling the small ones.
		_poise *= 1.6
		_poise_left = _poise
		_shrug_left = SHRUG_TIME
	elif data.temper == &"desperate":
		brain.hurry()


func _shrugs_off(hit: HitData) -> bool:
	if hit.kind != HitData.Kind.LIGHT or health.current <= health.maximum * REEL_SHARE:
		return false
	if _shrug_left > 0.0:
		return true
	_flinches += 1
	_flinch_time = FLINCH_MEMORY
	if _flinches <= GameSession.difficulty.flinches:
		return false
	_flinches = 0
	_shrug_left = SHRUG_TIME
	if state == State.STAGGER:
		brain.hurry()
		change_state(State.ENGAGE)
	return true


## Light people always fly. Heavy ones only when already off balance, bosses and shields never.
func _can_be_launched(hit: HitData) -> bool:
	if data.is_boss or _juggle_limit <= 0 or shield_left > 0.0:
		return false
	return hit.stagger >= _poise * 0.8 or state in [State.STAGGER, State.RECOVER]


func _launch(hit: HitData) -> void:
	attack.cancel()
	_reset_fall()
	velocity = Vector2(hit.knockback.x * 0.25, 0.0)
	_vertical_speed = hit.launch
	change_state(State.LAUNCHED)
	sounded.emit(&"launch")


## Every hit holds him up a little less. When the limit is reached he simply falls.
func _take_air_hit(hit: HitData) -> void:
	if hit.slams:
		_is_slammed = true
		_bounced = false
		_vertical_speed = -SLAM_SPEED
		velocity = Vector2(hit.knockback.x * 0.3, 0.0)
		return
	_juggle += 1
	if _can_juggle():
		_vertical_speed = JUGGLE_LIFT * lerpf(1.0, 0.45, _juggle / float(_juggle_limit))
		velocity.x = signf(hit.knockback.x) * 90.0
	else:
		velocity.x = hit.knockback.x * 0.5


func _reset_fall() -> void:
	_juggle = 0
	_juggle_time = 0.0
	_is_slammed = false
	_bounced = false
	_downed_hits = 0
	_guard_left = get_stagger_guard()


## Harder blows throw him higher and further.
func _fall(hit: HitData) -> void:
	_falls += 1
	_fall_guard_time = data.fall_guard * GameSession.difficulty.fall_guard * (1.0 + GameSession.difficulty.fall_growth * _falls)
	attack.cancel()
	_reset_fall()
	var force: float = clampf(absf(hit.knockback.x) / 520.0, 0.6, 1.5)
	velocity = hit.knockback
	_vertical_speed = LAUNCH * force
	change_state(State.KNOCKDOWN)


func _on_died(hit: HitData) -> void:
	last_hit = hit
	sounded.emit(&"boss_fall" if self is Boss else EnemySounds.get_voice(self, &"fall"))
	attack.cancel()
	executioner = null
	var was_down: bool = is_down()
	died_lying = was_down
	cut = Dismemberment.choose(self, hit)
	velocity = hit.knockback
	_vertical_speed = 0.0 if was_down or hit.is_execution and absf(hit.knockback.x) < 200.0 else LAUNCH * (1.35 if hit.weapon in [&"axe", &"shotgun"] or hit.kind == HitData.Kind.EXPLOSIVE else 0.6)
	if cut != &"" and not was_down:
		_yield_to_cut(hit)
	change_state(State.DEAD)
	if cut != &"":
		severed.emit(cut, hit)
	defeated.emit(self)


## A clean cut hardly moves him. The axe drags him along, and off his feet if it was only an arm that gave way.
func _yield_to_cut(hit: HitData) -> void:
	if hit.weapon == &"katana":
		velocity *= 0.15
		_vertical_speed = 0.0
	elif cut in [&"arm", &"forearm"] and not hit.is_execution:
		velocity *= 0.8
		_vertical_speed = LAUNCH * 0.75
	else:
		velocity *= 0.4
		_vertical_speed = 0.0

class_name EncounterDirector
extends Node
## Spawns waves and decides whose turn it is to attack, so the player always faces a readable threat.

signal wave_started(number: int, total: int)
signal enemy_spawned(enemy: Enemy)
signal enemy_defeated(enemy: Enemy)
## Somebody drives the others on.
signal rallied(caller: Enemy)
signal finished
signal sounded(sound: StringName, at: Vector2)

const ENEMY_SCENE: PackedScene = preload("res://scenes/enemies/enemy.tscn")
## Guards further away than this do not hear a fight.
const HEARING_RANGE: float = 1250.0
const WAVE_PAUSE: float = 1.2
## How far outside the view enemies appear.
const SPAWN_MARGIN: float = 150.0
const SPAWN_SPREAD: float = 90.0
## Bosses start in view, so their introduction can be seen.
const BOSS_DISTANCE: float = 620.0
## Height from which enemies drop in when they cannot walk in.
const DROP_HEIGHT: float = 760.0
## Extra distance for each further pair of enemies, so those who wait stand in a row.
const STATION_STEP: float = 105.0
## A wave no larger than this arrives together. The rest follow one by one as the street has room.
const FIRST_GROUP: int = 5
const FOLLOW_PAUSE: float = 0.7
## Nobody ever appears closer to him than this.
const CLEAR_SPACE: float = 420.0
## Seconds nobody new begins an attack after a long run of blows.
const BREATH: float = 1.3
## Blows are forgotten at this rate per second.
const CALMING: float = 0.55
## Somebody who cannot get into the arena for this long is let in at its edge.
const LOST_TIME: float = 5.0

@export var player: Player
@export var actors: Node2D
## Area enemies may use, in world pixels.
@export var bounds: Rect2 = Rect2(60, 660, 3680, 340)

## Left and right limit for enemies walking in. Zero means the bounds.
var spawn_limits: Vector2 = Vector2.ZERO
## True where nobody can walk in from the side, such as on a moving lorry.
var drops_in: bool = false
## Pace of every enemy. The casino wheel changes it.
var speed_scale: float = 1.0
## Seconds left in a fight that must be survived.
var time_left: float = 0.0
var enemies: Array[Enemy] = []
## People on their way in a van. The fight is not over before they are.
var expected: int = 0
## Set while somebody else than an encounter sends them in, as when a place has to be held.
var is_pressing: bool = false
## Fighters currently allowed to attack.
var attackers: Array[Enemy] = []

var _encounter: EncounterData
var _wave: int = 0
var _pause_left: float = 0.0
var _gap_left: float = 0.0
var _spawned: int = 0
## Those who still wait outside: [enemy data, outfit].
var _waiting: Array[Array] = []
var _follow_wait: float = 0.0
## Blows of the last seconds. Too many in a row, and everybody draws breath.
var _pressure: float = 0.0
var _breath_left: float = 0.0
var _rally_left: float = 0.0


func _physics_process(delta: float) -> void:
	time_left = maxf(time_left - delta, 0.0)
	_gap_left = maxf(_gap_left - delta, 0.0)
	_pressure = maxf(_pressure - delta * CALMING, 0.0)
	_breath_left = maxf(_breath_left - delta, 0.0)
	_rally_left = maxf(_rally_left - delta, 0.0)
	_send_next(delta)
	_find_lost(delta)
	if _pause_left > 0.0:
		_pause_left -= delta
		if _pause_left <= 0.0:
			_start_wave()


func start(encounter: EncounterData) -> void:
	clear()
	_encounter = encounter
	_wave = 0
	time_left = encounter.survive_seconds
	_start_wave()


## Everybody left gives up, and the fight is over.
func end() -> void:
	for enemy: Enemy in enemies:
		enemy.give_up()
	enemies.clear()
	attackers.clear()
	_waiting.clear()
	_pause_left = 0.0
	if _encounter != null:
		_encounter = null
		finished.emit()


## Removes every enemy and bullet at once.
func clear() -> void:
	_encounter = null
	_pause_left = 0.0
	_gap_left = 0.0
	_spawned = 0
	_pressure = 0.0
	_breath_left = 0.0
	_rally_left = 0.0
	_waiting.clear()
	time_left = 0.0
	for child: Node in actors.get_children():
		if child is Enemy or child is EnemyProjectile or child is EnemyGrenade:
			child.queue_free()
	enemies.clear()
	attackers.clear()


func is_running() -> bool:
	return _encounter != null


func spawn(data: EnemyData, at: Vector2, outfit: StringName = &"") -> Enemy:
	var scene: PackedScene = data.scene if data.scene != null else ENEMY_SCENE
	var enemy: Enemy = scene.instantiate()
	enemy.data = data
	enemy.player = player
	enemy.director = self
	enemy.position = Vector2(at.x, Ledge.PLANE_Y)
	enemy.outfit = outfit
	enemy.station = Vector2(1.0 if _spawned % 2 == 0 else -1.0, STATION_STEP * (int(_spawned / 2.0) % 4))
	_spawned += 1
	enemies.append(enemy)
	enemy.defeated.connect(_on_defeated)
	enemy.sounded.connect(func(sound: StringName) -> void:
		# Those with a voice of their own do not borrow the common one: see CombatVoices.
		if not (sound in CombatVoices.REPLACED and VoiceBank.can_fight(data.id)):
			sounded.emit(sound, enemy.global_position))
	actors.add_child(enemy)
	enemy_spawned.emit(enemy)
	return enemy


## Grants a turn to attack, or returns false. Turns are limited by number and spaced in time.
func request_slot(enemy: Enemy) -> bool:
	if enemy in attackers:
		return true
	if _gap_left > 0.0 or _breath_left > 0.0 and not enemy is Boss:
		return false
	var ranged: bool = enemy.data.slot == EnemyData.Slot.RANGED
	var limit: int = GameSession.difficulty.ranged_slots if ranged else GameSession.difficulty.melee_slots + int(_rally_left > 0.0)
	var used: int = attackers.filter(func(other: Enemy) -> bool: return other.data.slot == enemy.data.slot).size()
	if used >= limit:
		return false
	if not ranged and GameSession.difficulty.pincers and _is_same_side(enemy):
		return false
	attackers.append(enemy)
	_gap_left = GameSession.difficulty.attack_gap
	return true


## With one of them already striking, the turn goes to somebody on his other side, if anyone is ready there.
func _is_same_side(enemy: Enemy) -> bool:
	var x: float = player.global_position.x
	var side: float = signf(enemy.global_position.x - x)
	if not attackers.any(func(other: Enemy) -> bool: return other.data.slot == enemy.data.slot and signf(other.global_position.x - x) == side):
		return false
	return enemies.any(func(other: Enemy) -> bool:
		return other.data.slot == enemy.data.slot and other.state == Enemy.State.ENGAGE and signf(other.global_position.x - x) == -side and not other in attackers)



## A turn without asking, for answers that cannot wait.
func take_slot(enemy: Enemy) -> void:
	if not enemy in attackers:
		attackers.append(enemy)


## Every blow counts toward the moment in which all of them have to draw breath. That moment belongs to the player.
func note_strike(_enemy: Enemy) -> void:
	var limit: int = GameSession.difficulty.breath_after
	if limit <= 0:
		return
	_pressure += 1.0
	if _pressure >= limit:
		_pressure = 0.0
		_breath_left = BREATH


## Somebody has finished his string. On higher difficulties the next one is already on his way.
func pass_turn(enemy: Enemy) -> void:
	if _breath_left > 0.0 or randf() >= GameSession.difficulty.relay_chance:
		return
	var x: float = player.global_position.x
	var best: Enemy = null
	for other: Enemy in enemies:
		if other == enemy or other.state != Enemy.State.ENGAGE or other.data.slot != EnemyData.Slot.MELEE or other in attackers or other is Boss:
			continue
		# Preferably from the other side.
		var rank: float = absf(other.global_position.x - x) + (400.0 if signf(other.global_position.x - x) == signf(enemy.global_position.x - x) else 0.0)
		if best == null or rank < absf(best.global_position.x - x) + (400.0 if signf(best.global_position.x - x) == signf(enemy.global_position.x - x) else 0.0):
			best = other
	if best != null:
		best.brain.hurry()


## One of them has called the others on.
func rally(caller: Enemy, seconds: float) -> void:
	_rally_left = seconds
	for other: Enemy in enemies:
		if other != caller:
			other.brain.hurry()
	rallied.emit(caller)


func release_slot(enemy: Enemy) -> void:
	attackers.erase(enemy)


## Where an enemy waits for its turn: spread around the player, on both sides.
func get_station(enemy: Enemy) -> Vector2:
	if enemy is Boss and enemy.get_phase().holds_cover:
		return enemy.cover_spot
	var distance: float = enemy.data.waiting_distance + enemy.station.y
	var goal: Vector2 = player.global_position + Vector2(enemy.station.x * distance, 0.0)
	if goal.x < bounds.position.x or goal.x > bounds.end.x:
		goal.x = player.global_position.x - enemy.station.x * distance
	return goal


func alert_all() -> void:
	for enemy: Enemy in enemies:
		if absf(enemy.position.x - player.position.x) < HEARING_RANGE:
			enemy.wake_up()


func _start_wave() -> void:
	wave_started.emit(_wave + 1, _encounter.waves.size())
	summon(_encounter.waves[_wave % _encounter.waves.size()], _encounter.outfit)


## Sends in a group at once, also in the middle of a fight.
func summon(wave: EncounterWave, outfit: StringName = &"") -> void:
	var level: int = GameSession.difficulty.level
	if outfit == &"" and _encounter != null:
		outfit = _encounter.outfit
	var index: int = 0
	for entry: SpawnEntry in wave.entries:
		if level < entry.lowest_level or level > entry.highest_level:
			continue
		for i: int in entry.count:
			if index >= FIRST_GROUP or enemies.size() >= GameSession.difficulty.most_enemies:
				_waiting.append([entry.enemy, outfit])
			else:
				_bring_in(entry.enemy, outfit, index)
			index += 1
	_follow_wait = FOLLOW_PAUSE


func _bring_in(data: EnemyData, outfit: StringName, index: int) -> void:
	var is_boss: bool = data is BossData
	var enemy: Enemy = spawn(data, _get_spawn_point(index, is_boss or drops_in), &"" if is_boss else outfit)
	if drops_in and not is_boss:
		enemy.height = DROP_HEIGHT
	enemy.wake_up()


func _send_next(delta: float) -> void:
	if _waiting.is_empty():
		return
	_follow_wait -= delta
	if _follow_wait > 0.0 or enemies.size() >= GameSession.difficulty.most_enemies:
		return
	_follow_wait = FOLLOW_PAUSE
	var next: Array = _waiting.pop_front()
	_bring_in(next[0], next[1], _spawned % 2)


## The arena can end right behind something solid. Nobody may stay out there, or the fight would never end.
func _find_lost(delta: float) -> void:
	if _encounter == null and not is_pressing:
		return
	for enemy: Enemy in enemies:
		var x: float = clampf(enemy.position.x, bounds.position.x, bounds.end.x)
		enemy.lost_time = enemy.lost_time + delta if absf(x - enemy.position.x) > 90.0 and enemy.state == Enemy.State.ENGAGE else 0.0
		if enemy.lost_time > LOST_TIME:
			enemy.lost_time = 0.0
			enemy.position.x = x


## Everyone in this fight who has not fallen yet, also those outside.
func count_left() -> int:
	return enemies.size() + _waiting.size() + expected


func is_on_last_wave() -> bool:
	return _encounter != null and _encounter.survive_seconds <= 0.0 and _wave + 1 >= _encounter.waves.size() and _pause_left <= 0.0


## Alternates sides. If the street ends on one side, everyone comes from the other.
func _get_spawn_point(index: int, in_view: bool) -> Vector2:
	var limits: Vector2 = spawn_limits if spawn_limits != Vector2.ZERO else Vector2(bounds.position.x, bounds.end.x)
	var side: float = 1.0 if index % 2 == 0 else -1.0
	var centre: float = player.global_position.x
	var distance: float = BOSS_DISTANCE
	var view: Camera2D = get_viewport().get_camera_2d()
	if not in_view and view != null:
		centre = view.global_position.x
		distance = view.get_viewport_rect().size.x * 0.5 + SPAWN_MARGIN
	var x: float = centre + side * distance
	if x < limits.x or x > limits.y:
		side = -side
		x = centre + side * distance
	x += side * floorf(index / 2.0) * SPAWN_SPREAD
	x = clampf(x, limits.x, limits.y)
	if not in_view and absf(x - player.global_position.x) < CLEAR_SPACE:
		# The street ends right beside him, so they come from the far end.
		x = limits.x if player.global_position.x - limits.x > limits.y - player.global_position.x else limits.y
	return Vector2(x, Ledge.PLANE_Y)


func _on_defeated(enemy: Enemy) -> void:
	enemies.erase(enemy)
	attackers.erase(enemy)
	enemy_defeated.emit(enemy)
	# Without their boss, the others stop fighting.
	if enemy is Boss:
		for other: Enemy in enemies:
			other.give_up()
		enemies.clear()
		attackers.clear()
		_waiting.clear()
	if _encounter == null or count_left() > 0:
		return
	_wave += 1
	var goes_on: bool = time_left > 0.0 if _encounter.survive_seconds > 0.0 else _wave < _encounter.waves.size()
	if goes_on:
		_pause_left = WAVE_PAUSE
	else:
		_encounter = null
		finished.emit()

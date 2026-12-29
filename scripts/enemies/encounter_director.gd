class_name EncounterDirector
extends Node
## Spawns waves and decides whose turn it is to attack, so the player always faces a readable threat.

signal wave_started(number: int, total: int)
signal enemy_spawned(enemy: Enemy)
signal enemy_defeated(enemy: Enemy)
signal finished
signal sounded(sound: StringName)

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
const STATION_DEPTHS: Array[float] = [-70.0, 70.0, 0.0, -130.0, 130.0]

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
## Fighters currently allowed to attack.
var attackers: Array[Enemy] = []

var _encounter: EncounterData
var _wave: int = 0
var _pause_left: float = 0.0
var _gap_left: float = 0.0
var _spawned: int = 0


func _physics_process(delta: float) -> void:
	time_left = maxf(time_left - delta, 0.0)
	_gap_left = maxf(_gap_left - delta, 0.0)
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


## Removes every enemy and bullet at once.
func clear() -> void:
	_encounter = null
	_pause_left = 0.0
	_gap_left = 0.0
	_spawned = 0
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
	enemy.position = at
	enemy.outfit = outfit
	enemy.station = Vector2(1.0 if _spawned % 2 == 0 else -1.0, STATION_DEPTHS[_spawned % STATION_DEPTHS.size()])
	_spawned += 1
	enemies.append(enemy)
	enemy.defeated.connect(_on_defeated)
	enemy.sounded.connect(sounded.emit)
	actors.add_child(enemy)
	enemy_spawned.emit(enemy)
	return enemy


## Grants a turn to attack, or returns false. Turns are limited by number and spaced in time.
func request_slot(enemy: Enemy) -> bool:
	if enemy in attackers:
		return true
	if _gap_left > 0.0:
		return false
	var ranged: bool = enemy.data.slot == EnemyData.Slot.RANGED
	var limit: int = GameSession.difficulty.ranged_slots if ranged else GameSession.difficulty.melee_slots
	var used: int = attackers.filter(func(other: Enemy) -> bool: return other.data.slot == enemy.data.slot).size()
	if used >= limit:
		return false
	attackers.append(enemy)
	_gap_left = GameSession.difficulty.attack_gap
	return true


func release_slot(enemy: Enemy) -> void:
	attackers.erase(enemy)


## Where an enemy waits for its turn: spread around the player, on both sides.
func get_station(enemy: Enemy) -> Vector2:
	if enemy is Boss and enemy.get_phase().holds_cover:
		return enemy.cover_spot
	var goal: Vector2 = player.global_position + Vector2(enemy.station.x * enemy.data.waiting_distance, enemy.station.y)
	if goal.x < bounds.position.x or goal.x > bounds.end.x:
		goal.x = player.global_position.x - enemy.station.x * enemy.data.waiting_distance
	goal.y = clampf(goal.y, bounds.position.y, bounds.end.y)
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
			var is_boss: bool = entry.enemy is BossData
			var enemy: Enemy = spawn(entry.enemy, _get_spawn_point(index, is_boss or drops_in), &"" if is_boss else outfit)
			if drops_in and not is_boss:
				enemy.height = DROP_HEIGHT
			enemy.wake_up()
			index += 1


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
	var y: float = lerpf(bounds.position.y + 40.0, bounds.end.y - 40.0, fmod(0.5 + index * 0.37, 1.0))
	return Vector2(clampf(x, limits.x, limits.y), y)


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
	if _encounter == null or not enemies.is_empty():
		return
	_wave += 1
	var goes_on: bool = time_left > 0.0 if _encounter.survive_seconds > 0.0 else _wave < _encounter.waves.size()
	if goes_on:
		_pause_left = WAVE_PAUSE
	else:
		_encounter = null
		finished.emit()

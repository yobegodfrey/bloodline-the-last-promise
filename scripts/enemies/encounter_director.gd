class_name EncounterDirector
extends Node
## Spawns waves and decides whose turn it is to attack, so the player always faces a readable threat.

signal wave_started(number: int, total: int)
signal enemy_spawned(enemy: Enemy)
signal enemy_defeated(enemy: Enemy)
signal finished
signal sounded(sound: StringName)

const ENEMY_SCENE: PackedScene = preload("res://scenes/enemies/enemy.tscn")
const WAVE_PAUSE: float = 1.2
## How far outside the view enemies appear.
const SPAWN_MARGIN: float = 150.0
const SPAWN_SPREAD: float = 90.0
## Bosses start in view, so their introduction can be seen.
const BOSS_DISTANCE: float = 620.0
const STATION_DEPTHS: Array[float] = [-70.0, 70.0, 0.0, -130.0, 130.0]

@export var player: Player
@export var actors: Node2D
## Area enemies may use, in world pixels.
@export var bounds: Rect2 = Rect2(60, 660, 3680, 340)

## Left and right limit for enemies walking in. Zero means the bounds.
var spawn_limits: Vector2 = Vector2.ZERO
var enemies: Array[Enemy] = []
## Fighters currently allowed to attack.
var attackers: Array[Enemy] = []

var _encounter: EncounterData
var _wave: int = 0
var _pause_left: float = 0.0
var _gap_left: float = 0.0
var _spawned: int = 0


func _physics_process(delta: float) -> void:
	_gap_left = maxf(_gap_left - delta, 0.0)
	if _pause_left > 0.0:
		_pause_left -= delta
		if _pause_left <= 0.0:
			_start_wave()


func start(encounter: EncounterData) -> void:
	clear()
	_encounter = encounter
	_wave = 0
	_start_wave()


## Removes every enemy and bullet at once.
func clear() -> void:
	_encounter = null
	_pause_left = 0.0
	_gap_left = 0.0
	_spawned = 0
	for child: Node in actors.get_children():
		if child is Enemy or child is EnemyProjectile:
			child.queue_free()
	enemies.clear()
	attackers.clear()


func is_running() -> bool:
	return _encounter != null


func spawn(data: EnemyData, at: Vector2) -> Enemy:
	var scene: PackedScene = data.scene if data.scene != null else ENEMY_SCENE
	var enemy: Enemy = scene.instantiate()
	enemy.data = data
	enemy.player = player
	enemy.director = self
	enemy.position = at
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
	var goal: Vector2 = player.global_position + Vector2(enemy.station.x * enemy.data.waiting_distance, enemy.station.y)
	if goal.x < bounds.position.x or goal.x > bounds.end.x:
		goal.x = player.global_position.x - enemy.station.x * enemy.data.waiting_distance
	goal.y = clampf(goal.y, bounds.position.y, bounds.end.y)
	return goal


func alert_all() -> void:
	for enemy: Enemy in enemies:
		enemy.wake_up()


func _start_wave() -> void:
	var level: int = GameSession.difficulty.level
	wave_started.emit(_wave + 1, _encounter.waves.size())
	var index: int = 0
	for entry: SpawnEntry in _encounter.waves[_wave].entries:
		if level < entry.lowest_level or level > entry.highest_level:
			continue
		for i: int in entry.count:
			spawn(entry.enemy, _get_spawn_point(index, entry.enemy is BossData)).wake_up()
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
	if _encounter == null or not enemies.is_empty():
		return
	_wave += 1
	if _wave < _encounter.waves.size():
		_pause_left = WAVE_PAUSE
	else:
		_encounter = null
		finished.emit()

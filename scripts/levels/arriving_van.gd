class_name ArrivingVan
extends Node2D
## A Covenant van skids to a stop at the kerb behind the fight, and its doors open. It stays there.

const STOP_TIME: float = 0.9
const FROM: float = 1700.0
const STEP_OUT: float = 0.35

var ink: InkBatch = InkBatch.new()

var _level: Level
var _crew: EncounterWave
var _goal: float = 0.0
var _side: float = 1.0
var _age: float = 0.0
var _is_open: bool = false
var _inside: Array[EnemyData] = []
var _wait: float = 0.0


static func pull_up(level: Level, crew: EncounterWave) -> void:
	var van: ArrivingVan = ArrivingVan.new()
	van._level = level
	van._crew = crew
	level.actors.add_child(van)


func _ready() -> void:
	z_index = -2
	var area: Vector2 = _level.get_area()
	var x: float = _level.player.position.x
	# On the side with more room, so that nobody steps out on top of him.
	_side = 1.0 if area.y - x > x - area.x else -1.0
	_goal = clampf(x + _side * 700.0, area.x + 260.0, area.y - 260.0)
	position = Vector2(_goal + _side * FROM, SceneryBlock.KERB)
	for entry: SpawnEntry in _crew.entries:
		if GameSession.difficulty.level >= entry.lowest_level and GameSession.difficulty.level <= entry.highest_level:
			for i: int in entry.count:
				_inside.append(entry.enemy)
	# They count as part of the fight from the moment the van is heard.
	_level.director.expected += _inside.size()
	AudioManager.play_at(&"tyres", Vector2(_goal, Ledge.PLANE_Y))


func _exit_tree() -> void:
	if is_instance_valid(_level):
		_level.director.expected -= _inside.size()


func _physics_process(delta: float) -> void:
	_age += delta
	if _age < STOP_TIME:
		position.x = _goal + _side * FROM * pow(1.0 - _age / STOP_TIME, 2.0)
	elif not _is_open:
		_is_open = true
		position.x = _goal
		AudioManager.play_at(&"van_door", global_position)
		_level.camera.shake(0.25)
	elif not _inside.is_empty():
		_wait -= delta
		if _wait <= 0.0:
			_wait = STEP_OUT
			_level.director.expected -= 1
			var enemy: Enemy = _level.director.spawn(_inside.pop_front(), Vector2(_goal, 0.0), _level.district_outfit)
			enemy.wake_up()
	queue_redraw()
	if _is_open and _inside.is_empty() and _age > STOP_TIME + 6.0:
		set_physics_process(false)


func _draw() -> void:
	ink.begin(self)
	var tilt: float = 0.05 * _side * clampf(1.0 - absf(_age - STOP_TIME) * 4.0, 0.0, 1.0)
	VehicleArt.paint(ink, Transform2D(tilt, Vector2(-_side, 1.0), 0.0, Vector2.ZERO), "covenant_van", 9, {"number": 6 + int(_goal) % 5, "open": _is_open, "lights": true}, [])
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)
	if _age < STOP_TIME + 0.8:
		for i: int in 6:
			var puff: float = fmod(_age * 1.6 + i / 6.0, 1.0)
			ink.draw_circle(Vector2(_side * (150.0 + puff * 160.0), -14.0 - puff * 40.0), 14.0 + puff * 34.0, Color(0.7, 0.68, 0.7, 0.45 * (1.0 - puff)))
	ink.flush()

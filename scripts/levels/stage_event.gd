class_name StageEvent
extends Node
## Something a place does to a fight while it lasts: masonry falls, traffic crosses, a sniper takes part, the light goes out,
## or a van full of friends pulls up. Each entry of a fight's "events" becomes one of these. See documentation/level_design.md.

## Seconds between two of the same kind, and seconds of quiet at the start.
const DEFAULTS: Dictionary = {
	"rubble": [2.6, 3.0], "glass": [3.0, 3.0], "spark": [2.8, 3.0], "hook": [4.4, 4.0], "sniper": [4.6, 4.0], "drum": [6.0, 4.0], "car": [8.0, 5.0], "container": [8.5, 5.0], "train": [12.0, 6.0], "blackout": [12.0, 6.0],
}
const DARK_TIME: float = 5.0
## Nearest and furthest from him that something comes down.
const SPREAD: Vector2 = Vector2(0.0, 520.0)

var kind: String = ""
var level: Level
## For "van" and "crash": who gets out, and how many must be left when they arrive.
var wave: String = ""
var left: int = 2
var every: float = 0.0
var line: String = ""

var _wait: float = 0.0
var _dark: float = 0.0
var _has_come: bool = false
var _from_right: bool = true


static func create(data: Dictionary, new_level: Level) -> StageEvent:
	var event: StageEvent = StageEvent.new()
	event.kind = data.kind
	event.level = new_level
	event.wave = data.get("wave", "")
	event.left = data.get("left", 2)
	event.line = data.get("line", "")
	var times: Array = DEFAULTS.get(data.kind, [0.0, 0.0])
	event.every = data.get("every", times[0])
	event._wait = data.get("after", times[1])
	return event


func _exit_tree() -> void:
	if kind == "blackout" and is_instance_valid(level):
		level.darkness.is_dark = false


func _physics_process(delta: float) -> void:
	if level.player.combat.health.is_dead():
		return
	if kind in ["van", "crash"]:
		_look_for_help()
		return
	if _dark > 0.0:
		_dark -= delta
		if _dark <= 0.0:
			level.darkness.is_dark = false
			AudioManager.play(&"lights_on")
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = every * randf_range(0.85, 1.2)
	match kind:
		"blackout":
			_dark = DARK_TIME
			level.darkness.is_dark = true
			AudioManager.play(&"power_down")
		"drum", "car", "container", "train":
			var speeds: Dictionary = {"drum": 430.0, "car": 1050.0, "container": 780.0, "train": 1500.0}
			AudioManager.play({"drum": &"drum_hit", "car": &"tyres", "container": &"warning", "train": &"train_horn"}[kind])
			level.send_rolling(kind, _from_right, speeds[kind])
			_from_right = not _from_right
		"sniper":
			PointStrike.drop(level.actors, &"sniper", level.player.position.x + 300.0, level.player)
		_:
			_drop()


## Half of them come down on him, the others wherever somebody stands.
func _drop() -> void:
	var x: float = level.player.position.x + randf_range(-90.0, 90.0)
	if randf() < 0.5:
		x = level.player.position.x + randf_range(SPREAD.x + 160.0, SPREAD.y) * (1.0 if randf() < 0.5 else -1.0)
	PointStrike.drop(level.actors, StringName(kind), clampf(x, level.get_area().x + 80.0, level.get_area().y - 80.0), level.player)


## Help arrives while the last of the others still stand.
func _look_for_help() -> void:
	if _has_come or not level.director.is_on_last_wave() or level.director.count_left() > left or level.director.count_left() == 0:
		return
	_has_come = true
	level.titles.show_title("", line if line != "" else "Reinforcements!", 1.8)
	if kind == "van":
		ArrivingVan.pull_up(level, Waves.read_wave(wave))
	else:
		AudioManager.play(&"door_kick")
		level.camera.shake(0.4)
		level.director.summon(Waves.read_wave(wave), level.district_outfit)

class_name BloodLayer
extends Node2D
## Blood in the air and on the ground. Every weapon throws it differently, always away from the blow.
## Everything is drawn as two meshes, with fixed limits, so a crowd costs no more than one fight.

const GRAVITY: float = 2100.0
const MOST_DROPS: int = 150
const MOST_STAINS: int = 46
const SPLASH_TIME: float = 0.2
const DARK: Color = Color(0.42, 0.02, 0.04)
const BRIGHT: Color = Color(0.78, 0.05, 0.06)
## Drops, spread in radians, speed, drop size, size of the splash, and half its width in radians: a sword draws a line, an
## axe bursts.
const STYLES: Dictionary = {
	&"katana": [13, 0.3, 980.0, 5.0, 135.0, 0.3], &"axe": [20, 0.75, 720.0, 8.0, 130.0, 0.95], &"knives": [6, 0.5, 700.0, 4.0, 66.0, 0.62],
	&"pistol": [8, 0.22, 1050.0, 4.0, 74.0, 0.45], &"rifle": [6, 0.2, 1150.0, 4.0, 66.0, 0.45], &"shotgun": [24, 0.55, 960.0, 6.0, 170.0, 0.75],
	&"": [7, 0.7, 520.0, 5.0, 60.0, 0.62],
}

var _ink: InkBatch = InkBatch.new()
var _floor_ink: InkBatch = InkBatch.new()
var _floor: Node2D = Node2D.new()
## Each drop: [place, speed, size, ground].
var _drops: Array[Array] = []
## Each stain: [place, width, height, turn of the wheel].
var _stains: Array[Array] = []
## Each splash: [place, angle, size, age, half its width, its own shape].
var _splashes: Array[Array] = []
var _was_busy: bool = false


func _ready() -> void:
	add_to_group(&"blood")
	z_index = 40
	# Sorted before anybody, so people stand on it.
	_floor.position.y = 640.0
	_floor.draw.connect(_draw_floor)
	get_parent().add_child.call_deferred(_floor)


## `way` is the direction of the blow and `force` 1 for an ordinary one.
func spill(at: Vector2, way: Vector2, weapon: StringName, force: float = 1.0) -> void:
	if not SettingsManager.get_value(&"blood"):
		return
	var style: Array = STYLES.get(weapon, STYLES[&""])
	var angle: float = way.angle()
	var thrift: float = 0.4 if SettingsManager.get_value(&"performance_mode") or SettingsManager.get_value(&"reduced_effects") else 1.0
	_splashes.append([at, angle, style[4] * lerpf(0.75, 1.0, force * 0.5), 0.0, style[5], randf() * TAU])
	for i: int in int(style[0] * force * thrift):
		if _drops.size() >= MOST_DROPS:
			_drops.pop_front()
		var speed: float = style[2] * randf_range(0.35, 1.0)
		var path: Vector2 = Vector2.from_angle(angle + randf_range(-1.0, 1.0) * style[1]) * speed + Vector2(0.0, randf_range(-320.0, 40.0))
		var ground: float = Ledge.PLANE_Y - Ledge.find_floor(at.x + path.x * 0.25, Ledge.PLANE_Y - at.y) + randf_range(-10.0, 46.0)
		_drops.append([at, path, style[3] * randf_range(0.6, 1.3), maxf(ground, at.y + 4.0)])


## A single drop from something that bleeds or flies.
func drip(at: Vector2, speed: Vector2, size: float) -> void:
	if not SettingsManager.get_value(&"blood"):
		return
	if SettingsManager.get_value(&"reduced_effects") and randf() < 0.6:
		return
	if _drops.size() >= MOST_DROPS:
		_drops.pop_front()
	var ground: float = Ledge.PLANE_Y - Ledge.find_floor(at.x, maxf(Ledge.PLANE_Y - at.y, 0.0)) + randf_range(-4.0, 34.0)
	_drops.append([at, speed + Vector2(randf_range(-60.0, 60.0), randf_range(-60.0, 30.0)), size * randf_range(0.6, 1.2), maxf(ground, at.y + 4.0)])


## A pool under someone who stays down.
func pool(at: Vector2, size: float) -> void:
	if SettingsManager.get_value(&"blood"):
		_stain(at, size, size * 0.17)


func _process(delta: float) -> void:
	if _drops.is_empty() and _splashes.is_empty():
		if _was_busy:
			_was_busy = false
			queue_redraw()
		return
	_was_busy = true
	for splash: Array in _splashes:
		splash[3] += delta
	_splashes = _splashes.filter(func(splash: Array) -> bool: return splash[3] < SPLASH_TIME)
	var flying: Array[Array] = []
	for drop: Array in _drops:
		drop[1] += Vector2(0.0, GRAVITY * delta)
		drop[0] += drop[1] * delta
		if drop[0].y < drop[3]:
			flying.append(drop)
		elif randf() < 0.45:
			_stain(Vector2(drop[0].x, drop[3]), drop[2] * randf_range(1.8, 4.6), drop[2] * randf_range(0.5, 1.0))
	_drops = flying
	queue_redraw()


func _stain(at: Vector2, width: float, height: float) -> void:
	_stains.append([at, width, height, randi() % 100])
	if _stains.size() > MOST_STAINS:
		_stains.pop_front()
	_floor.queue_redraw()


func _draw() -> void:
	_ink.begin(self)
	for splash: Array in _splashes:
		_paint_splash(splash)
	for drop: Array in _drops:
		var tail: Vector2 = drop[1].normalized() * drop[2] * 2.6
		_ink.draw_line(drop[0] - tail, drop[0], DARK, drop[2] * 0.8)
		_ink.draw_circle(drop[0], drop[2] * 0.62, BRIGHT)
	_ink.flush()


## A torn fan of red, like a brush flicked over the page.
func _paint_splash(splash: Array) -> void:
	var share: float = splash[3] / SPLASH_TIME
	var size: float = splash[2] * (0.55 + 0.6 * share)
	for layer: Array in [[1.0, DARK], [0.72, BRIGHT]]:
		var shape: PackedVector2Array = [Vector2(-size * 0.12, 0.0)]
		for i: int in 9:
			var turn: float = lerpf(-splash[4], splash[4], i / 8.0)
			var reach: float = size * layer[0] * (1.0 if i % 2 == 0 else 0.5) * (0.75 + 0.25 * sin(i * 2.7 + splash[5]))
			shape.append(Vector2.from_angle(turn) * reach)
		_ink.draw_set_transform(splash[0], splash[1])
		_ink.draw_colored_polygon(shape, Color(layer[1], minf((1.0 - share) * 2.0, 1.0)))
	_ink.draw_set_transform(Vector2.ZERO)


func _draw_floor() -> void:
	_floor_ink.begin(_floor)
	for i: int in _stains.size():
		var stain: Array = _stains[i]
		# The oldest fade out as new ones arrive.
		var alpha: float = minf((i + 1 + MOST_STAINS - _stains.size()) / 10.0, 1.0) * 0.8
		var at: Vector2 = stain[0] - _floor.position
		_floor_ink.draw_colored_polygon(FigureArt._oval(at, Vector2(stain[1], maxf(stain[2], 1.5))), Color(DARK, alpha))
		if stain[1] > 14.0:
			_floor_ink.draw_colored_polygon(FigureArt._oval(at + Vector2(stain[1] * 0.1, -stain[2] * 0.2), Vector2(stain[1] * 0.6, maxf(stain[2] * 0.55, 1.0))), Color(BRIGHT, alpha * 0.55))
	_floor_ink.flush()

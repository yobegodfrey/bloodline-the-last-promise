class_name ShotEffect
extends Node2D
## Muzzle flash, bullet trails, smoke, sparks where a shot stops, and the spent case. Every gun has its own flash.
## Finished effects wait, hidden, to be used again.

const FLASH_TIME: float = 0.07
const LIFETIME: float = 0.45
## Length of the flash, its spread and its points.
const FLASHES: Dictionary = {
	&"pistol": [58.0, 0.75, 3], &"rifle": [80.0, 0.6, 4], &"shotgun": [124.0, 0.85, 5], &"revolver": [74.0, 0.95, 4], &"hand_cannon": [96.0, 1.0, 5],
	&"smg": [50.0, 0.7, 3], &"battle_rifle": [84.0, 0.7, 4], &"machine_gun": [100.0, 0.75, 5],
}
const BRASS: Color = Color(0.95, 0.75, 0.3)
## Seconds after the shot at which the pump throws the shell out.
const PUMP_WAIT: float = 0.26

var ink: InkBatch = InkBatch.new()

var muzzle: Vector2
var ends: PackedVector2Array
var weapon: StringName = &"pistol"
## Size of whoever fired, compared with Mabullet.
var size: float = 1.0
## Shots that end before this distance have struck something.
var reach: float = 0.0

var _time: float = 0.0
var _wait: float = 0.0
var _seed: int = 0

static var _idle: Array[ShotEffect] = []


static func spawn(parent: Node, from: Vector2, to: PackedVector2Array, new_weapon: StringName, new_reach: float = 0.0, new_size: float = 1.0) -> void:
	_idle = _idle.filter(func(item: Variant) -> bool: return is_instance_valid(item) and not item.is_queued_for_deletion())
	var effect: ShotEffect = null
	for i: int in _idle.size():
		if _idle[i].get_parent() == parent:
			effect = _idle.pop_at(i)
			break
	if effect == null:
		effect = ShotEffect.new()
		parent.add_child(effect)
	effect.muzzle = from
	effect.ends = to
	effect.weapon = new_weapon
	effect.reach = new_reach
	effect.size = new_size
	effect.z_index = 40
	effect._time = 0.0
	effect._wait = PUMP_WAIT if WeaponGrip.get_grip(new_weapon).has("slides") else 0.0
	effect._seed = randi() % 1000
	effect.show()
	effect.set_process(true)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time >= LIFETIME + _wait:
		hide()
		set_process(false)
		_idle.append(self)


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var start: Vector2 = to_local(muzzle)
	var way: Vector2 = (to_local(ends[0]) - start).normalized() if not ends.is_empty() else Vector2.RIGHT
	if _time < FLASH_TIME:
		_paint_flash(start, way)
	if _time < FLASH_TIME * 2.0 and reach > 0.0:
		for end: Vector2 in ends:
			if end.distance_to(muzzle) < reach:
				_paint_spark(to_local(end), way)
	var share: float = minf(_time / LIFETIME, 1.0)
	for i: int in 3:
		ink.draw_circle(start + way * (12.0 + i * 16.0) + Vector2(0, -50.0 * share), (7.0 + 20.0 * share + i * 3.0) * size, Color(0.85, 0.85, 0.9, 0.22 * (1.0 - share)))
	var grip: Dictionary = WeaponGrip.get_grip(weapon)
	if grip.has("eject") and _time > _wait:
		_paint_case(start, way, (grip.eject - grip.muzzle) * size, (_time - _wait) / LIFETIME)


func _paint_flash(start: Vector2, way: Vector2) -> void:
	for end: Vector2 in ends:
		var far: Vector2 = to_local(end)
		var side: Vector2 = (far - start).orthogonal().normalized() * 3.5
		ink.draw_colored_polygon(PackedVector2Array([start.lerp(far, 0.15), far + side, far - side]), Color(1.0, 0.92, 0.6, 0.75))
	var shape: Array = FLASHES.get(weapon, FLASHES[&"pistol"])
	# An ink edge around it, as every sound and blow in this comic has one.
	for step: Array in [[1.12, InkArt.INK], [1.0, Color(1.0, 0.55, 0.15)], [0.62, Color(1.0, 0.9, 0.5)], [0.3, Color.WHITE]]:
		var points: PackedVector2Array = [-way * 5.0 * step[0]]
		for i: int in shape[2] * 2 - 1:
			var turn: float = lerpf(-shape[1], shape[1], i / float(shape[2] * 2 - 2))
			points.append(way.rotated(turn) * shape[0] * size * step[0] * ((1.0 - absf(turn) * 0.62) if i % 2 == 0 else 0.42))
		ink.draw_set_transform(start)
		ink.draw_colored_polygon(points, step[1])
	ink.draw_set_transform(Vector2.ZERO)


## Four short lines that fly back from what was struck.
func _paint_spark(at: Vector2, way: Vector2) -> void:
	var share: float = _time / (FLASH_TIME * 2.0)
	for i: int in 4:
		var line: Vector2 = -way.rotated(sin(_seed + i * 2.4) * 1.2)
		var from: Vector2 = at + line * 26.0 * share
		var to: Vector2 = from + line * 20.0 * (1.0 - share)
		ink.draw_line(from, to, InkArt.INK, 6.0)
		ink.draw_line(from, to, Color(1.0, 0.86, 0.45), 2.8)


## The case leaves through the side of the gun, up and back.
func _paint_case(start: Vector2, way: Vector2, offset: Vector2, share: float) -> void:
	var side: float = -1.0 if way.x < 0.0 else 1.0
	var down: Vector2 = Vector2(-way.y, way.x) * side
	var at: Vector2 = start + way * offset.x + down * offset.y + Vector2(-side * 110.0 * share, -150.0 * share + 380.0 * share * share)
	var is_shell: bool = _wait > 0.0
	var long: float = (18.0 if is_shell else (13.0 if weapon in [&"rifle", &"battle_rifle", &"machine_gun"] else 9.0)) * size
	var thick: float = (9.0 if is_shell else 5.0) * size
	ink.draw_set_transform(at, side * share * 15.0)
	ink.draw_rect(Rect2(-long * 0.5 - 1.8, -thick * 0.5 - 1.8, long + 3.6, thick + 3.6), InkArt.INK)
	ink.draw_rect(Rect2(-long * 0.5, -thick * 0.5, long, thick), Color(0.85, 0.25, 0.2) if is_shell else BRASS)
	if is_shell:
		ink.draw_rect(Rect2(-long * 0.5, -thick * 0.5, long * 0.35, thick), BRASS)
	ink.draw_set_transform(Vector2.ZERO)

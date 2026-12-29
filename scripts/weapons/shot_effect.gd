class_name ShotEffect
extends Node2D
## Muzzle flash, bullet trails, smoke and the spent case. The flash depends on the gun.
## Finished effects wait, hidden, to be used again.

const FLASH_TIME: float = 0.07
const LIFETIME: float = 0.45
## Length, width and points of the flash of each gun.
const FLASHES: Dictionary = {&"pistol": [58.0, 20.0, 3], &"rifle": [78.0, 17.0, 4], &"shotgun": [120.0, 44.0, 5]}

var ink: InkBatch = InkBatch.new()

var muzzle: Vector2
var ends: PackedVector2Array
var weapon: StringName = &"pistol"

var _time: float = 0.0

static var _idle: Array[ShotEffect] = []


static func spawn(parent: Node, from: Vector2, to: PackedVector2Array, new_weapon: StringName) -> void:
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
	effect.z_index = 40
	effect._time = 0.0
	effect.show()
	effect.set_process(true)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _time >= LIFETIME:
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
		for end: Vector2 in ends:
			var far: Vector2 = to_local(end)
			var side: Vector2 = (far - start).orthogonal().normalized() * 3.5
			ink.draw_colored_polygon(PackedVector2Array([start.lerp(far, 0.15), far + side, far - side]), Color(1.0, 0.92, 0.6, 0.75))
		var shape: Array = FLASHES.get(weapon, FLASHES[&"pistol"])
		for step: Array in [[1.0, Color(1.0, 0.55, 0.15)], [0.62, Color(1.0, 0.9, 0.5)], [0.3, Color.WHITE]]:
			var points: PackedVector2Array = [-way * 6.0]
			for i: int in shape[2] * 2 - 1:
				var turn: float = lerpf(-0.75, 0.75, i / float(shape[2] * 2 - 2))
				points.append(way.rotated(turn) * shape[0] * step[0] * ((1.0 - absf(turn) * 0.7) if i % 2 == 0 else 0.42))
			ink.draw_set_transform(start)
			ink.draw_colored_polygon(points, step[1])
			ink.draw_set_transform(Vector2.ZERO)
	var share: float = _time / LIFETIME
	for i: int in 3:
		ink.draw_circle(start + way * (12.0 + i * 16.0) + Vector2(0, -50.0 * share), 7.0 + 20.0 * share + i * 3.0, Color(0.85, 0.85, 0.9, 0.22 * (1.0 - share)))
	# The case flies up and back.
	var case_at: Vector2 = start - way * 46.0 + Vector2(-signf(way.x) * 110.0 * share, -120.0 * share + 340.0 * share * share)
	ink.draw_set_transform(case_at, share * 14.0)
	ink.draw_rect(Rect2(-7, -3, 14, 6) if weapon != &"shotgun" else Rect2(-9, -5, 18, 10), Color(0.95, 0.75, 0.3) if weapon != &"shotgun" else Color(0.85, 0.25, 0.2))
	ink.draw_set_transform(Vector2.ZERO)

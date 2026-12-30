class_name CrumblingLedge
extends Ledge
## Rotten planks. They hold for a moment, long enough for somebody who keeps moving, then fall, and are back a little later.

const HOLDS: float = 0.75
const GONE: float = 3.2

var player: Player

var _age: float = -1.0
var _full_height: float = 0.0


func _init() -> void:
	kind = &"planks"
	is_solid = false


func _ready() -> void:
	super()
	add_to_group(&"crumbling")
	_full_height = height


func is_whole() -> bool:
	return _age < HOLDS


func _physics_process(delta: float) -> void:
	if _age < 0.0:
		if player != null and is_equal_approx(player.floor_height, _full_height) and not player.is_airborne() and covers(player.position.x, TOE):
			_age = 0.0
			AudioManager.play_at(&"planks_creak", global_position, -3.0)
		return
	var was_whole: bool = is_whole()
	_age += delta
	if was_whole and not is_whole():
		_all.erase(self)
		AudioManager.play_at(&"wood_break", global_position)
	elif _age >= HOLDS + GONE and not self in _all:
		_all.append(self)
		_age = -1.0
	queue_redraw()


func _draw() -> void:
	ink.begin(self)
	if is_whole():
		var shake: float = sin(_age * 90.0) * 5.0 * maxf(_age, 0.0) / HOLDS
		ink.draw_set_transform(Vector2(shake, absf(shake) * 0.5))
		LedgeArt.paint(ink, kind, width, _full_height)
	else:
		var fall: float = _age - HOLDS
		if fall < 0.7:
			for i: int in int(width / 60.0):
				ink.draw_set_transform(Vector2(-width * 0.5 + 30 + i * 60, -_full_height + fall * fall * 1500.0), fall * (3.0 if i % 2 == 0 else -4.0))
				InkArt.box(ink, Rect2(-28, -8, 56, 16), Color(0.5, 0.36, 0.24, 1.0 - fall / 0.7), 3.5)
	ink.draw_set_transform(Vector2.ZERO)
	ink.flush()

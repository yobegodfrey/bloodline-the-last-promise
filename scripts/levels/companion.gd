class_name Companion
extends NpcFigure
## Someone who walks with Mabullet. She keeps just behind him, and nothing in the level can touch her.

const DISTANCE: float = 105.0

var player: Player
var is_following: bool = false

var _phase: float = 0.0
var _speed: float = 0.0


func _ready() -> void:
	add_to_group(&"companions")


func _process(delta: float) -> void:
	super(delta)
	if not is_following:
		_speed = 0.0
		return
	var goal: Vector2 = player.position + Vector2(-player.facing * DISTANCE, -14.0 - player.floor_height)
	var before: Vector2 = position
	position = position.lerp(goal, 1.0 - exp(-6.0 * delta)) if position.distance_to(goal) > 26.0 else position
	_speed = before.distance_to(position) / maxf(delta, 0.001)
	_phase += delta * clampf(_speed / 24.0, 0.0, 19.0)
	if absf(position.x - before.x) > 0.5:
		facing = 1 if position.x > before.x else -1
	elif player.position.x != position.x:
		facing = 1 if player.position.x > position.x else -1


func _get_pose() -> PackedFloat32Array:
	return Pose.stride(_phase, 0.8, 0.15) if _speed > 40.0 else super()

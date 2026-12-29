class_name PlayerClimbState
extends PlayerState
## Pulls him onto something solid: up along its side, then over the edge. A press already made is used on top.

const DURATION: float = 0.24
## Higher edges have to be reached with a jump first.
const REACH: float = 150.0

var _elapsed: float = 0.0
var _from: Vector2
var _to: Vector2


## True when he pushes against something he could climb.
static func can_climb(player: Player) -> bool:
	var push: float = player.input.get_move().x
	if player.wall == null or absf(push) < 0.4 or signf(push) != signf(player.wall.position.x - player.position.x):
		return false
	return player.wall.height - player.height <= REACH and player.vertical_speed < 420.0


func enter() -> void:
	_elapsed = 0.0
	var side: float = signf(player.wall.position.x - player.position.x)
	_from = Vector2(player.position.x, player.height)
	_to = Vector2(player.wall.position.x - side * maxf(player.wall.width * 0.5 - 34.0, 0.0), player.wall.height)
	player.face_towards(side)
	player.velocity = Vector2.ZERO
	player.vertical_speed = 0.0
	player.is_climbing = true
	player.visual.play(&"climb", DURATION, true)
	AudioManager.play(&"step_wood", -4.0, 0.12)


func exit() -> void:
	player.is_climbing = false


func physics_update(delta: float) -> StringName:
	_elapsed += delta
	var share: float = clampf(_elapsed / DURATION, 0.0, 1.0)
	player.height = lerpf(_from.y, _to.y, minf(share * 1.5, 1.0))
	player.position.x = lerpf(_from.x, _to.x, maxf(share * 2.0 - 1.0, 0.0))
	if share < 1.0:
		return &""
	player.height = _to.y
	player.floor_height = _to.y
	return &"Ground"

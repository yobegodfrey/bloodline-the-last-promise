class_name Pickup
extends Node2D
## Collected by walking over it. Stays put if the player does not need it.

enum Kind { AMMO, HEALTH }

## Distance to each side, and difference in height, at which it is picked up.
const RANGE: Vector2 = Vector2(70.0, 90.0)

var ink: InkBatch = InkBatch.new()

@export var kind: Kind = Kind.AMMO
## Share of the full amount restored.
@export_range(0.0, 1.0) var share: float = 0.35
## Seconds until it returns. 0 removes it for good.
@export var respawn_time: float = 0.0
@export var player: Player
## Height of whatever it lies on.
@export var elevation: float = 0.0

var _respawn_left: float = 0.0


func _physics_process(delta: float) -> void:
	if not visible:
		_respawn_left -= delta
		visible = _respawn_left <= 0.0
		return
	var offset: Vector2 = Vector2(absf(player.global_position.x - global_position.x), absf(player.height - elevation))
	if offset.x <= RANGE.x and offset.y <= RANGE.y and _give():
		AudioManager.play(&"pickup")
		hide()
		_respawn_left = respawn_time
		if respawn_time <= 0.0:
			queue_free()


func _give() -> bool:
	var health: Health = player.combat.health
	var amount: float = share * GameSession.difficulty.pickup_scale
	if health.is_dead():
		return false
	if kind == Kind.AMMO:
		return player.combat.loadout.add_ammo(amount)
	if health.current >= health.maximum:
		return false
	health.heal(health.maximum * amount)
	return true


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	PropArt.paint(ink, Transform2D(0.0, Vector2(0.0, -elevation)), "ammo" if kind == Kind.AMMO else "medkit", false)

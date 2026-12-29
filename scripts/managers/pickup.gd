class_name Pickup
extends Node2D
## Collected by walking over it. Stays put if the player does not need it.

enum Kind { AMMO, HEALTH }

const RANGE: Vector2 = Vector2(70.0, 40.0)

@export var kind: Kind = Kind.AMMO
## Share of the full amount restored.
@export_range(0.0, 1.0) var share: float = 0.35
## Seconds until it returns. 0 removes it for good.
@export var respawn_time: float = 0.0
@export var player: Player

var _respawn_left: float = 0.0


func _physics_process(delta: float) -> void:
	if not visible:
		_respawn_left -= delta
		visible = _respawn_left <= 0.0
		return
	var offset: Vector2 = (player.global_position - global_position).abs()
	if offset.x <= RANGE.x and offset.y <= RANGE.y and _give():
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
	var color: Color = Color(0.85, 0.7, 0.25) if kind == Kind.AMMO else Color(0.3, 0.8, 0.4)
	draw_rect(Rect2(-34, -40, 68, 40), color)
	var text: String = "AMMO" if kind == Kind.AMMO else "HEALTH"
	draw_string(ThemeDB.fallback_font, Vector2(-60, -50), text, HORIZONTAL_ALIGNMENT_CENTER, 120, 22)

class_name CombatDebugDraw
extends Node2D
## Development overlay: hurt volumes in green, open attacks in red, player state above his head.

@export var player: Player


func _ready() -> void:
	z_index = 100
	hide()


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	for box: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		var base: Vector2 = box.global_position
		var color: Color = Color(0.3, 1.0, 0.4) if not box.health.is_dead() else Color(0.5, 0.5, 0.5)
		_draw_volume(base, -box.half_width, box.half_width, box.half_depth, box.elevation, box.elevation + box.body_height, color)
	for hitbox: Hitbox in get_tree().get_nodes_in_group(&"hitboxes"):
		if hitbox.is_open:
			var back: float = hitbox.reach if hitbox.attack.both_sides else Hitbox.BACK_REACH
			var left: float = -back if hitbox.facing > 0 else -hitbox.reach
			var right: float = hitbox.reach if hitbox.facing > 0 else back
			_draw_volume(
				hitbox.attacker.global_position, left, right, hitbox.attack.depth_reach,
				hitbox.elevation + hitbox.attack.low, hitbox.elevation + hitbox.attack.high, Color(1.0, 0.25, 0.2)
			)
	var text: String = "%s / %s" % [player.state_machine.current.name, player.visual.animation]
	draw_string(ThemeDB.fallback_font, player.global_position + Vector2(-150, -270 - player.height), text, HORIZONTAL_ALIGNMENT_CENTER, 300, 26)


func _draw_volume(
	base: Vector2, left: float, right: float, depth: float, low: float, high: float, color: Color
) -> void:
	draw_rect(Rect2(base.x + left, base.y - depth, right - left, depth * 2.0), Color(color, 0.25))
	draw_rect(Rect2(base.x + left, base.y - high, right - left, high - low), color, false, 3.0)

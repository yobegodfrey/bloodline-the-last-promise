class_name EnemyGrenade
extends Node2D
## A thrown charge. A closing ring shows where it lands and how large the blast is. It hurts everyone there.

var ink: InkBatch = InkBatch.new()

var from: Vector2
var radius: float = 190.0
var damage: float = 12.0
var flight_time: float = 1.0

var _age: float = 0.0


static func throw(thrower: Enemy, target: Vector2, move: EnemyMove) -> void:
	var grenade: EnemyGrenade = EnemyGrenade.new()
	grenade.from = thrower.position
	grenade.position = target
	grenade.radius = move.blast_radius
	grenade.damage = move.damage * GameSession.difficulty.enemy_damage
	grenade.flight_time = move.flight_time * GameSession.difficulty.warning_scale
	grenade.add_to_group(&"grenades")
	thrower.get_parent().add_child(grenade)


func _physics_process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age < flight_time:
		return
	Blast.detonate(self, radius, damage)
	get_tree().call_group(&"blast_effects", &"explode", global_position + Vector2(0, -40))
	AudioManager.play(&"explosion", -5.0)
	queue_free()


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var progress: float = clampf(_age / flight_time, 0.0, 1.0)
	# The blast test counts depth 1.6 times, so the marked area is an ellipse of the same shape.
	ink.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.625))
	ink.draw_circle(Vector2.ZERO, radius, Color(EnemyVisual.DANGER_COLOR, 0.14 + 0.16 * progress))
	ink.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(EnemyVisual.DANGER_COLOR, 0.8), 5.0)
	ink.draw_arc(Vector2.ZERO, radius * (1.0 - progress), 0.0, TAU, 32, Color.WHITE, 4.0)
	ink.draw_set_transform(Vector2.ZERO)
	var at: Vector2 = (from - position).lerp(Vector2.ZERO, progress) + Vector2(0, -120.0 * (1.0 - progress) - sin(progress * PI) * 260.0)
	ink.draw_circle(at, 17.0, InkArt.INK)
	ink.draw_circle(at, 13.0, Color(0.4, 0.46, 0.34))
	ink.draw_circle(at + Vector2(3, -3), 5.0, Color(1.0, 0.4, 0.2) if fmod(_age, 0.2) < 0.1 else Color(0.5, 0.2, 0.15))

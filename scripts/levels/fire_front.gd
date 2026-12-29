class_name FireFront
extends Node2D
## A wall of fire that follows Mabullet through a burning building. Being caught hurts, then it lets him go on.

signal touched

const DAMAGE: float = 8.0
const REPEAT: float = 0.7
## It hurries when far behind, so the danger always feels close.
const FAR: float = 1250.0

var ink: InkBatch = InkBatch.new()

@export var speed: float = 330.0

var player: Player
var is_running: bool = false

var _age: float = 0.0
var _wait: float = 0.0


func _ready() -> void:
	add_to_group(&"fire_fronts")
	z_index = 5
	hide()


func start(x: float) -> void:
	position = Vector2(x, 0.0)
	is_running = true
	show()


func stop() -> void:
	is_running = false


func _physics_process(delta: float) -> void:
	if not is_running:
		return
	_age += delta
	_wait = maxf(_wait - delta, 0.0)
	var gap: float = player.position.x - position.x
	position.x += (speed * 1.8 if gap > FAR else speed) * delta
	if gap < 40.0 and _wait <= 0.0:
		_wait = REPEAT
		var hit: HitData = HitData.new()
		hit.damage = DAMAGE * GameSession.difficulty.enemy_damage
		hit.knockback = Vector2(620.0, 0.0)
		hit.swing_id = HitData.next_swing_id()
		hit.source = self
		if player.combat.hurtbox.receive(hit) == Hurtbox.Result.HIT:
			touched.emit()
			position.x -= 160.0
	queue_redraw()


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	ink.draw_rect(Rect2(-2600, -400, 2380, 1900), Color(0.8, 0.2, 0.04, 0.55))
	for step: Array in [[1.0, Color(0.9, 0.26, 0.06, 0.9)], [0.6, Color(1.0, 0.6, 0.14, 0.95)], [0.28, Color(1.0, 0.84, 0.36)]]:
		var points: PackedVector2Array = [Vector2(-2600, 1400), Vector2(-2600, -400)]
		for i: int in 15:
			points.append(Vector2((-200.0 + absf(sin(i * 1.9 + _age * 6.0)) * 190.0) * step[0] - 330.0 * (1.0 - step[0]), -400 + i * 128))
		ink.draw_colored_polygon(points, step[1])

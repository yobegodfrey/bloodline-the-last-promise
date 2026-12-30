class_name ChallengePost
extends Node2D
## A bell on a post beside the way. Whoever rings it gets a fight with a rule of its own, and parts for winning it. Nobody
## has to, and whoever fails may try again.

## What each kind asks for. %d becomes the number from the stage file.
const RULES: Dictionary = {
	"time": "Beat them all within %d seconds", "clean": "Beat them all and take at most %d blows", "throw": "Finish %d of them with things that lie about", "finisher": "End %d of them with a finisher",
	"combo": "Reach a combo of %d before the last one falls", "parry": "Parry %d attacks before the last one falls",
}

signal rung

var ink: InkBatch = InkBatch.new()

var rule: String = "time"
var amount: int = 45
var is_won: bool = false
var is_open: bool = true:
	set(value):
		is_open = value
		_refresh()

var _item: Interactable
var _swing: float = 0.0


func _ready() -> void:
	add_to_group(&"challenges")
	position.y = Ledge.PLANE_Y - 5.0
	_item = Throwable.INTERACTABLE.instantiate()
	_item.verb = "Ring the bell"
	_item.interacted.connect(func() -> void:
		_swing = 1.0
		AudioManager.play_at(&"ring_bell", global_position)
		rung.emit())
	add_child(_item)
	_refresh()


func get_text() -> String:
	return RULES[rule] % amount


func _refresh() -> void:
	if _item != null:
		_item.set_deferred(&"monitorable", is_open and not is_won)
	queue_redraw()


func _process(delta: float) -> void:
	if _swing > 0.0:
		_swing = maxf(_swing - delta * 0.7, 0.0)
		queue_redraw()


func _draw() -> void:
	ink.begin(self)
	InkArt.box(ink, Rect2(-9, -250, 18, 252), Color(0.42, 0.28, 0.2), 5.0)
	InkArt.box(ink, Rect2(-9, -252, 92, 15), Color(0.42, 0.28, 0.2), 5.0)
	ink.draw_set_transform(Vector2(62, -236), sin(_swing * 26.0) * 0.5 * _swing)
	var metal: Color = Color(0.95, 0.76, 0.3) if not is_won else Color(0.5, 0.78, 0.5)
	InkArt.shape(ink, PackedVector2Array([Vector2(-10, 4), Vector2(10, 4), Vector2(22, 42), Vector2(32, 56), Vector2(-32, 56), Vector2(-22, 42)]), metal, 5.0)
	ink.draw_circle(Vector2(0, 62), 8.0, InkArt.INK)
	ink.draw_set_transform(Vector2.ZERO)
	InkArt.box(ink, Rect2(-62, -168, 106, 66), Color(0.95, 0.9, 0.76), 5.0)
	InkArt.text(ink, Vector2(-9, -122), "WON" if is_won else "DARE", 32, Color(0.72, 0.14, 0.14), 0, 100.0)
	ink.flush()

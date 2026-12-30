class_name HighItem
extends Node2D
## Something to use that may stand on a ledge: a lever, a valve, a console. It can only be reached from its own height.

signal used

## Difference in height at which hands still reach it.
const REACH: float = 70.0

var ink: InkBatch = InkBatch.new()

var elevation: float = 0.0
var player: Player
## A picture from PropArt, which has two states for each of them.
var look: String = "lever"
var verb: String = "Pull the lever"
var is_enabled: bool = true
var is_done: bool = false

var item: Interactable


func _ready() -> void:
	position.y = Ledge.PLANE_Y - 4.0
	item = Throwable.INTERACTABLE.instantiate()
	item.verb = verb
	item.monitorable = false
	item.interacted.connect(_on_used)
	add_child(item)


func _physics_process(_delta: float) -> void:
	var is_wanted: bool = is_enabled and not is_done and absf(player.height - elevation) < REACH
	if item.monitorable != is_wanted:
		item.monitorable = is_wanted


func _on_used() -> void:
	is_done = true
	queue_redraw()
	used.emit()


func _draw() -> void:
	ink.begin(self)
	PropArt.paint(ink, Transform2D(0.0, Vector2(0, -elevation)), look, is_done)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)
	if not is_done:
		ObjectArt.paint_mark(ink, Vector2(0, -elevation - 176.0), 0.0)
	ink.flush()

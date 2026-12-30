class_name LiftGate
extends Ledge
## A shutter across the way. It can be climbed like anything else, or raised with the handle beside it: then the way stays
## open for good, for him and for everyone who follows.

const OPEN_TIME: float = 0.8
const FRAME: float = 330.0
const HANDLE: float = 76.0

var is_open: bool = false

var _age: float = -1.0
var _handles: Array[Interactable] = []


func _init() -> void:
	kind = &"shutter"
	width = 44.0
	height = 190.0
	is_solid = true


func _ready() -> void:
	super()
	for side: float in [-HANDLE, HANDLE]:
		var handle: Interactable = Throwable.INTERACTABLE.instantiate()
		handle.verb = "Raise the shutter"
		handle.position.x = side
		handle.interacted.connect(raise)
		add_child(handle)
		_handles.append(handle)


func raise() -> void:
	if _age >= 0.0:
		return
	_age = 0.0
	for handle: Interactable in _handles:
		handle.monitorable = false
	AudioManager.play_at(&"shutter", global_position)


func _physics_process(delta: float) -> void:
	if is_open:
		return
	if _age < 0.0:
		_look_for_guards()
		return
	_age += delta
	if _age >= OPEN_TIME * 0.6 and is_solid:
		# High enough to walk under. Nobody can stand on it any more.
		is_solid = false
		_all.erase(self)
	is_open = _age >= OPEN_TIME
	queue_redraw()


## It is their shutter: whoever has to get through opens it.
func _look_for_guards() -> void:
	for box: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		var enemy: Enemy = box.get_parent() as Enemy
		if enemy != null and enemy.wall == self and enemy.is_aware and enemy.can_fight():
			raise()
			return


func _draw() -> void:
	ink.begin(self)
	var lifted: float = 0.0 if _age < 0.0 else smoothstep(0.0, 1.0, _age / OPEN_TIME)
	for x: float in [-38.0, 24.0]:
		InkArt.box(ink, Rect2(x, -FRAME, 14, FRAME + 4), Color(0.34, 0.36, 0.42), 4.5)
	for i: int in 6:
		ink.draw_rect(Rect2(-36, -20.0 - i * 26.0, 10, 13), Color(0.95, 0.76, 0.2))
	var foot: float = -lifted * (FRAME - 60.0)
	var tall: float = minf(height, FRAME - 40.0 + foot)
	if tall > 4.0:
		InkArt.box(ink, Rect2(-24, foot - tall, 48, tall), Color(0.5, 0.53, 0.58), 5.0)
		for i: int in int(tall / 16.0):
			ink.draw_line(Vector2(-22, foot - 12 - i * 16), Vector2(22, foot - 12 - i * 16), Color(InkArt.INK, 0.55), 4.0)
	if _age < 0.0:
		ink.draw_line(Vector2(-22, -height + 1), Vector2(22, -height + 1), LedgeArt.EDGE, 5.0)
	InkArt.box(ink, Rect2(-50, -FRAME - 26, 100, 44), Color(0.26, 0.28, 0.34), 5.5)
	ink.draw_arc(Vector2(0, -FRAME - 4), 13.0, 0.0, TAU, 14, Color(0.6, 0.62, 0.68), 5.0)
	# The handle and its chain.
	ink.draw_line(Vector2(34, -FRAME + 10), Vector2(46, -118 + lifted * 40.0), InkArt.INK, 5.0)
	ink.draw_circle(Vector2(46, -112 + lifted * 40.0), 13.0, InkArt.INK)
	ink.draw_circle(Vector2(46, -112 + lifted * 40.0), 8.0, Color(0.85, 0.25, 0.2))
	ink.flush()

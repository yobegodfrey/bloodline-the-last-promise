class_name SceneryBlock
extends Node2D
## One stretch of background and floor. It is drawn when the camera comes near and dropped again behind
## it, because a whole level of drawn scenery would fill the video memory of a phone.

const BACK_EDGE: float = 616.0
const BOTTOM: float = 1080.0
## Distance from the camera to the nearest edge at which a block is drawn, and at which it is dropped.
const DRAW_DISTANCE: float = 1900.0
const DROP_DISTANCE: float = 3000.0

@export var width: float = 1600.0
@export var variant: int = 1

var ink: InkBatch = InkBatch.new()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _is_drawn: bool = false


func _ready() -> void:
	add_to_group(&"scenery")
	# Story scenes pause the game as soon as he arrives somewhere, before the place has been drawn.
	process_mode = Node.PROCESS_MODE_ALWAYS


## The block at this place, or null outside all of them.
static func find_at(tree: SceneTree, x: float) -> SceneryBlock:
	for block: SceneryBlock in tree.get_nodes_in_group(&"scenery"):
		if block._is_drawn and x >= block.global_position.x and x < block.global_position.x + block.width:
			return block
	return null


func _process(_delta: float) -> void:
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera == null:
		return
	var x: float = camera.global_position.x - global_position.x
	var distance: float = maxf(maxf(-x, x - width), 0.0)
	var is_near: bool = distance <= (DROP_DISTANCE if _is_drawn else DRAW_DISTANCE)
	if is_near != _is_drawn:
		_is_drawn = is_near
		queue_redraw()


func _draw() -> void:
	if not _is_drawn:
		return
	_rng.seed = variant * 7919
	ink.begin(self)
	_paint()
	ink.flush()


## Subclasses draw the block here. `_rng` gives the same result every time.
func _paint() -> void:
	pass


# --- Shared pieces

func _wall(color: Color, stripes: float = 0.0) -> void:
	ink.draw_rect(Rect2(0, -400, width, BACK_EDGE + 400), color)
	ink.draw_rect(Rect2(0, 0, width, 90), color.darkened(0.25))
	if stripes > 0.0:
		for i: int in int(width / stripes):
			ink.draw_rect(Rect2(i * stripes, -400, stripes * 0.5, BACK_EDGE + 400), Color(1, 1, 1, 0.025))


## `lines` is the distance between floor joints. They fan out toward the viewer.
func _floor(color: Color, lines: float = 160.0) -> void:
	ink.draw_rect(Rect2(0, BACK_EDGE, width, BOTTOM - BACK_EDGE + 400), color)
	ink.draw_line(Vector2(0, BACK_EDGE), Vector2(width, BACK_EDGE), InkArt.INK, 7.0)
	for y: float in [668.0, 744.0, 850.0, 990.0]:
		ink.draw_line(Vector2(0, y), Vector2(width, y), Color(InkArt.INK, 0.22), 3.0)
	if lines <= 0.0:
		return
	for i: int in int(width / lines) + 1:
		ink.draw_line(Vector2(i * lines, BACK_EDGE), Vector2(i * lines - 150.0, 1080), Color(InkArt.INK, 0.22), 3.0)


func _skirting(color: Color) -> void:
	InkArt.box(ink, Rect2(-4, BACK_EDGE - 34, width + 8, 34), color, 4.0)


## A hanging lamp with its pool of light on the floor.
func _hanging_lamp(x: float, y: float, color: Color) -> void:
	ink.draw_line(Vector2(x, -400), Vector2(x, y), InkArt.INK, 5.0)
	InkArt.shape(ink, PackedVector2Array([Vector2(x - 30, y), Vector2(x + 30, y), Vector2(x + 62, y + 44), Vector2(x - 62, y + 44)]), Color(0.25, 0.27, 0.32), 5.0)
	ink.draw_colored_polygon(PackedVector2Array([Vector2(x - 56, y + 46), Vector2(x + 56, y + 46), Vector2(x + 270, 780), Vector2(x - 270, 780)]), Color(color, 0.06))
	InkArt.glow(ink, Vector2(x, y + 48), 84.0, Color(color, 0.5))
	ink.draw_colored_polygon(FigureArt._oval(Vector2(x, 800), Vector2(280, 50)), Color(color, 0.09))


func _pipes(y: float, color: Color) -> void:
	for i: int in 3:
		var at: float = y + i * 26.0
		ink.draw_line(Vector2(0, at), Vector2(width, at), InkArt.INK, 21.0)
		ink.draw_line(Vector2(0, at), Vector2(width, at), color.darkened(i * 0.12), 13.0)
	for x: float in [width * 0.25, width * 0.7]:
		InkArt.box(ink, Rect2(x, y - 14, 24, 80), color.lightened(0.15), 4.0)


func _sign(at: Vector2, words: String, size: int, color: Color, back: Color = Color(0.09, 0.07, 0.13)) -> void:
	var length: float = ThemeDB.fallback_font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 50.0
	InkArt.box(ink, Rect2(at.x - length * 0.5, at.y - size, length, size + 26.0), back, 5.0)
	InkArt.text(ink, at + Vector2(0, 6), words, size, color, 0, length)


func _poster(at: Vector2, color: Color) -> void:
	InkArt.box(ink, Rect2(at, Vector2(84, 116)), color, 4.0)
	ink.draw_circle(at + Vector2(42, 42), 20.0, color.darkened(0.4))
	ink.draw_rect(Rect2(at + Vector2(12, 78), Vector2(60, 8)), color.lightened(0.4))
	ink.draw_rect(Rect2(at + Vector2(20, 94), Vector2(44, 6)), color.lightened(0.3))

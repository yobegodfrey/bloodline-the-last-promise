class_name SceneryBlock
extends Node2D
## One stretch of background and floor. It is drawn when the camera comes near and dropped again behind
## it, because a whole level of drawn scenery would fill the video memory of a phone.
##
## Three nodes share the work: this one holds walls and ground, `SceneryFront` what stands in front of them, and
## `SceneryLife` the few things that move.

const BACK_EDGE: float = 616.0
const BOTTOM: float = 1080.0
## Where feet of street furniture and wheels of parked cars stand.
const PAVEMENT: float = 700.0
const KERB: float = 752.0
## Distance from the camera to the nearest edge at which a block is drawn, and at which it is dropped.
const DRAW_DISTANCE: float = 1900.0
const DROP_DISTANCE: float = 3000.0
## Behind the fighters, in front of the skyline.
const DEPTH: int = -4

@export var width: float = 1600.0
@export var variant: int = 1

var ink: InkBatch = InkBatch.new()
var style: SceneryStyle
## What moves or shines here, collected while painting. See SceneryLife.
var life: Array = []

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _is_drawn: bool = false
var _front: SceneryFront
var _life_node: SceneryLife
## Places on the pavement that are taken: [from, to].
var _taken: Array[Vector2] = []


func _ready() -> void:
	add_to_group(&"scenery")
	z_index = DEPTH
	style = SceneryStyle.find(self)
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
		if not is_near:
			_drop_layers()


func _draw() -> void:
	if not _is_drawn:
		return
	_rng.seed = variant * 7919
	life.clear()
	_taken.clear()
	ink.keeps_text_on_top = true
	ink.begin(self)
	_paint()
	ink.flush()
	_build_layers.call_deferred()


func _build_layers() -> void:
	_drop_layers()
	if not _is_drawn or not is_inside_tree():
		return
	_front = SceneryFront.new()
	_front.block = self
	add_child(_front)


## Called by the front layer once it has added its own lights and smoke.
func start_life(entries: Array) -> void:
	if _life_node != null:
		_life_node.queue_free()
	_life_node = SceneryLife.new()
	_life_node.entries = entries
	_life_node.width = width
	add_child(_life_node)


func _drop_layers() -> void:
	for node: Node in [_front, _life_node]:
		if node != null:
			node.queue_free()
	_front = null
	_life_node = null


## Subclasses draw the block here. `_rng` gives the same result every time.
func _paint() -> void:
	pass


## Subclasses add what stands in front of the wall. The level's own pieces from scenery.json come first.
func paint_front(front: InkBatch) -> void:
	_paint_props(front)
	# A kit may have something of its own for this place.
	var own: String = "_front_%s" % get(&"theme")
	if has_method(own):
		call(own, front)


## The pieces that the style of the level puts here.
func _paint_props(front: InkBatch) -> void:
	for row: Array in style.props:
		var x: float = float(row[1]) - global_position.x
		if x < 0.0 or x >= width:
			continue
		var options: Dictionary = row[2] if row.size() > 2 else {}
		set_piece(front, row[0], x, options)


## Stands a row of pieces along the wall. Each entry is [kind, share of the width, options].
func _furnish(front: InkBatch, rows: Array) -> void:
	for row: Array in rows:
		var x: float = width * float(row[1])
		if is_free(x, 60.0):
			set_piece(front, row[0], x, row[2] if row.size() > 2 else {"y": 640.0})


## Puts one thing on the pavement, at the kerb, or wherever its options say.
func set_piece(front: InkBatch, kind: String, x: float, options: Dictionary = {}) -> void:
	var seed_: int = variant * 31 + int(x)
	if kind in VehicleArt.KINDS:
		var size: Vector2 = VehicleArt.get_size(kind)
		VehicleArt.paint(front, Transform2D(0.0, Vector2(x, options.get("y", KERB))), kind, seed_, options, life)
		_taken.append(Vector2(x - size.x, x + size.x))
		return
	if kind == "text":
		WallMarks.graffiti(front, _rng, Vector2(x, options.get("y", 330.0)), options.words, options.get("size", 60), Color(options.get("color", "d9d2c4")))
		return
	if kind in InteriorKit.KINDS:
		InteriorKit.paint(front, Vector2(x, options.get("y", PAVEMENT)), kind, seed_, options, life)
	else:
		StreetKit.paint(front, Vector2(x, options.get("y", PAVEMENT)), kind, seed_, style, options, life)
	_taken.append(Vector2(x - 110.0, x + 110.0))


## True where nothing stands yet.
func is_free(x: float, half: float) -> bool:
	return x - half > 10.0 and x + half < width - 10.0 and not _taken.any(func(span: Vector2) -> bool: return x + half > span.x and x - half < span.y)


# --- Shared pieces

## A thin veil over the wall, thicker toward the ground, so that fighters stand out against it.
func _veil(strength: float = 1.0) -> void:
	var low: Color = Color(style.haze, clampf(style.haze.a * strength, 0.0, 1.0))
	var high: Color = Color(low, low.a * 0.25)
	ink.draw_rect(Rect2(0, -400, width, 400), high)
	ink.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(width, 0), Vector2(width, BACK_EDGE), Vector2(0, BACK_EDGE)]), PackedColorArray([high, high, low, low]))
	# Where wall and floor meet it is darkest.
	var dark: Color = Color(InkArt.INK, 0.42)
	ink.draw_polygon(PackedVector2Array([Vector2(0, BACK_EDGE), Vector2(width, BACK_EDGE), Vector2(width, BACK_EDGE + 46), Vector2(0, BACK_EDGE + 46)]), PackedColorArray([dark, dark, Color(dark, 0.0), Color(dark, 0.0)]))


## Closes the picture toward the viewer.
func _near_shade() -> void:
	var dark: Color = Color(InkArt.INK, 0.5)
	ink.draw_polygon(PackedVector2Array([Vector2(0, 930), Vector2(width, 930), Vector2(width, BOTTOM), Vector2(0, BOTTOM)]), PackedColorArray([Color(dark, 0.0), Color(dark, 0.0), dark, dark]))


## Cracks, stains and small things on any floor. `count` grows with the wear of the place.
func _wear(count: int, stain: Color, from: float = 640.0) -> void:
	for i: int in count:
		var at: Vector2 = Vector2(_rng.randf_range(40, width - 100), _rng.randf_range(from, 1050))
		match i % 4:
			0:
				ink.draw_colored_polygon(FigureArt._oval(at, Vector2(_rng.randf_range(30, 110), _rng.randf_range(6, 15))), stain)
			1:
				var line: PackedVector2Array = [at]
				for k: int in 4:
					line.append(line[-1] + Vector2(_rng.randf_range(14, 40), _rng.randf_range(-9, 12)))
				ink.draw_polyline(line, Color(InkArt.INK, 0.4), 3.0)
			2:
				for k: int in 4:
					ink.draw_circle(at + Vector2(_rng.randf_range(-26, 26), _rng.randf_range(-7, 7)), _rng.randf_range(2, 4.5), Color(InkArt.INK, 0.38))
			3:
				if style.decay > 0.2:
					StreetKit._litter(ink, _rng, at, 2)


func _puddles(count: int, color: Color) -> void:
	for i: int in count:
		var at: Vector2 = Vector2(_rng.randf_range(90, width - 90), _rng.randf_range(650, 1046))
		var size: Vector2 = Vector2(_rng.randf_range(50, 160), _rng.randf_range(7, 15))
		ink.draw_colored_polygon(FigureArt._oval(at, size), Color(InkArt.INK, 0.2))
		ink.draw_colored_polygon(FigureArt._oval(at + Vector2(0, 1.5), size * 0.93), Color(color, 0.17))
		ink.draw_line(at + Vector2(-size.x * 0.55, -size.y * 0.2), at + Vector2(size.x * 0.2, -size.y * 0.2), Color(1, 1, 1, 0.2), 2.5)
		if i % 3 == 0:
			life.append(["ripple", at, size])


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

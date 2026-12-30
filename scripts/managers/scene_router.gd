extends CanvasLayer
## Autoload "SceneRouter". Changes scenes behind an ink wipe and leaves the tree unpaused.

const FADE_TIME: float = 0.35
const BANDS: int = 9
const COVER_TIME: float = 0.1
const UNCOVER_TIME: float = 0.2
const STRIPS: Array[Color] = [Color(0.84, 0.17, 0.17), Color(1.0, 0.76, 0.22), Color(0.05, 0.04, 0.075)]

## 0 shows the scene, 1 hides it behind slanted bands of ink.
var amount: float = 0.0

var ink: InkBatch = InkBatch.new()

var _cover: Control = Control.new()
var _is_leaving: bool = false
var _busy: bool = false
## The sweep between two menus: 0 and 2 show the page, 1 hides it.
var _turn: float = 2.0
var _is_forward: bool = true
var _at_cover: Callable


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	_cover.draw.connect(_draw_cover)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cover)
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func go_to(path: String) -> void:
	if _busy:
		return
	_busy = true
	# Loading starts under the wipe, on another thread, so the picture never freezes half way.
	var started: Error = ResourceLoader.load_threaded_request(path)
	await cover()
	while started == OK and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	get_tree().paused = false
	var scene: PackedScene = ResourceLoader.load_threaded_get(path) as PackedScene if started == OK else null
	var error: Error = get_tree().change_scene_to_packed(scene) if scene != null else ERR_CANT_OPEN
	if error != OK:
		push_error("Cannot open %s: %s" % [path, error_string(error)])
	await get_tree().process_frame
	await get_tree().process_frame
	_busy = false
	await uncover()


## Three strips of colour sweep over the screen. `at_cover` is called while they hide everything. A new turn finishes the last
## one first, so nothing waits and nothing is lost.
func turn_page(forward: bool, at_cover: Callable) -> void:
	_finish_turn()
	_turn = 0.0
	_is_forward = forward
	_at_cover = at_cover
	AudioManager.play(&"page_turn", -9.0, 0.08)


func _process(delta: float) -> void:
	if _turn >= 2.0:
		return
	_turn += delta / (COVER_TIME if _turn < 1.0 else UNCOVER_TIME)
	if _turn >= 1.0:
		_finish_turn()
	_cover.queue_redraw()


func _finish_turn() -> void:
	var todo: Callable = _at_cover
	_at_cover = Callable()
	if todo.is_valid():
		todo.call()


func cover() -> void:
	await _fade(1.0)


func uncover() -> void:
	await _fade(0.0)


func _fade(to: float) -> void:
	_is_leaving = to < 0.5
	if to > 0.5:
		AudioManager.play(&"whoosh", -8.0)
	var tween: Tween = create_tween()
	tween.tween_method(func(value: float) -> void:
		amount = value
		_cover.queue_redraw(), amount, to, FADE_TIME)
	await tween.finished


func _draw_cover() -> void:
	if amount <= 0.0 and _turn >= 2.0:
		return
	ink.begin(_cover)
	if _turn < 2.0:
		_draw_turn()
	if amount <= 0.0:
		ink.flush()
		return
	var view: Vector2 = _cover.size
	var slant: float = view.y * 0.35
	var width: float = (view.x + slant) / BANDS
	for i: int in BANDS:
		# Bands follow each other, and leave the way they came in.
		var order: float = i / float(BANDS)
		var share: float = clampf(amount * 1.8 - (1.0 - order if _is_leaving else order) * 0.8, 0.0, 1.0)
		var left: float = i * width - (0.0 if not _is_leaving else width * (share - 1.0))
		var points: PackedVector2Array = [Vector2(left, 0), Vector2(left + width * share + 1.0, 0), Vector2(left + width * share + 1.0 - slant, view.y), Vector2(left - slant, view.y)]
		ink.draw_colored_polygon(points, InkArt.INK)
	ink.flush()


## Each strip starts a little after the one before it. The last is ink with a screen of dots along its edge.
func _draw_turn() -> void:
	var view: Vector2 = _cover.size
	var slant: float = view.y * 0.3
	var reach: float = view.x + slant * 2.0 + 260.0
	for i: int in STRIPS.size():
		var late: float = i * 0.14
		var front: float = -slant + reach * clampf((minf(_turn, 1.0) - late) / (1.0 - late - 0.02), 0.0, 1.0)
		var back: float = -slant * 2.0 - 260.0
		if _turn > 1.0:
			back = -slant + reach * ease(clampf((_turn - 1.0 - (0.28 - late)) / 0.72, 0.0, 1.0), 0.7) - slant
		if front <= back:
			continue
		var points: PackedVector2Array = [Vector2(back + slant, 0), Vector2(front + slant, 0), Vector2(front, view.y), Vector2(back, view.y)]
		if not _is_forward:
			for k: int in 4:
				points[k].x = view.x - points[k].x
		ink.draw_colored_polygon(points, STRIPS[i])

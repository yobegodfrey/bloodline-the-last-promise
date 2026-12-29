extends CanvasLayer
## Autoload "SceneRouter". Changes scenes behind an ink wipe and leaves the tree unpaused.

const FADE_TIME: float = 0.35
const BANDS: int = 9

## 0 shows the scene, 1 hides it behind slanted bands of ink.
var amount: float = 0.0

var ink: InkBatch = InkBatch.new()

var _cover: Control = Control.new()
var _is_leaving: bool = false
var _busy: bool = false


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
	if amount <= 0.0:
		return
	ink.begin(_cover)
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

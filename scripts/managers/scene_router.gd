extends CanvasLayer
## Autoload "SceneRouter". Changes scenes behind an ink wipe and leaves the tree unpaused.

const FADE_TIME: float = 0.35

var _cover: ColorRect = ColorRect.new()
var _busy: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.color = Color(InkArt.INK, 0.0)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cover)


func go_to(path: String) -> void:
	if _busy:
		return
	_busy = true
	await cover()
	get_tree().paused = false
	var error: Error = get_tree().change_scene_to_file(path)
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


func _fade(alpha: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_cover, ^"color:a", alpha, FADE_TIME)
	await tween.finished

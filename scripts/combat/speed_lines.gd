class_name SpeedLines
extends Control
## A comic impact frame: ink lines rush in from the edges for an instant.

const TIME: float = 0.24
const COUNT: int = 34

var ink: InkBatch = InkBatch.new()

var _left: float = 0.0
var _centre: Vector2 = Vector2.ZERO
var _color: Color = InkArt.INK


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## `at` is a place on the screen.
func burst(at: Vector2, color: Color) -> void:
	if SettingsManager.get_value(&"reduced_effects") or not SettingsManager.get_value(&"screen_flash"):
		return
	_centre = at
	_color = color
	_left = TIME


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta / maxf(Engine.time_scale, 0.05)
	queue_redraw()


func _draw() -> void:
	if _left <= 0.0:
		return
	ink.begin(self)
	var share: float = _left / TIME
	var far: float = size.length()
	for i: int in COUNT:
		var way: Vector2 = Vector2.from_angle(TAU * (i + 0.4 * sin(i * 7.3)) / COUNT)
		var side: Vector2 = way.orthogonal() * (12.0 + 16.0 * absf(sin(i * 3.7)))
		var near: Vector2 = _centre + way * far * lerpf(0.52, 0.27, share) * (0.85 + 0.3 * absf(sin(i * 5.1)))
		ink.draw_colored_polygon(PackedVector2Array([near, _centre + way * far + side, _centre + way * far - side]), Color(_color, 0.8 * share))
	ink.flush()

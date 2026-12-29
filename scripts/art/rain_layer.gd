class_name RainLayer
extends Control
## Falling rain in front of the street. Reduced effects switches it off.

const DROPS: int = 70

var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if SettingsManager.get_value(&"reduced_effects") or SettingsManager.get_value(&"performance_mode"):
		return
	var view: Vector2 = get_viewport_rect().size
	var lines: PackedVector2Array = []
	for i: int in DROPS:
		var speed: float = 1300.0 + (i % 7) * 90.0
		var x: float = fposmod(i * 197.0 - _time * 170.0, view.x + 60.0)
		var y: float = fposmod(i * 131.0 + _time * speed, view.y + 80.0) - 60.0
		lines.append(Vector2(x, y))
		lines.append(Vector2(x - 8.0, y + 50.0))
	draw_multiline(lines, Color(0.78, 0.87, 1.0, 0.26), 2.5)

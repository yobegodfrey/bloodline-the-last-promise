class_name ComicChecklist
extends Control
## Boxes that are ticked off with a red pen, one after another.

const ROW: float = 46.0
const STEP: float = 0.12

var ink: InkBatch = InkBatch.new()

## Text -> whether it is done.
var _items: Dictionary = {}
var _age: float = 9.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func show_items(items: Dictionary, delay: float = -1.0) -> void:
	_items = items
	custom_minimum_size.y = items.size() * ROW + 8.0
	_age = 9.0 if delay < 0.0 or SettingsManager.get_value(&"reduced_effects") else -delay
	set_process(_age < 9.0)
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age > _items.size() * STEP + 0.2:
		_age = 9.0
		set_process(false)


func _draw() -> void:
	ink.begin(self)
	var y: float = 8.0
	var i: int = 0
	for item: String in _items:
		var box: Rect2 = Rect2(40, y, 34, 34)
		ink.draw_rect(box.grow(4.0), InkArt.INK)
		ink.draw_rect(box, ComicButton.PAPER if _items[item] else Color(0.43, 0.41, 0.5))
		var share: float = clampf((_age - i * STEP) / 0.12, 0.0, 1.0)
		if _items[item] and share > 0.0:
			var large: float = 24.0 + 26.0 * (1.0 - share)
			MenuIcons.draw(ink, Transform2D(-0.1, Vector2(large, large), 0.0, box.get_center() + Vector2(4, -5)), &"check", ComicButton.RED)
		ink.draw_string(ComicButton.get_bold(), Vector2(98, y + 28), item, HORIZONTAL_ALIGNMENT_LEFT, size.x - 120.0, 28, Color(0.97, 0.95, 0.88) if _items[item] else Color(0.72, 0.69, 0.78))
		y += ROW
		i += 1
	ink.flush()

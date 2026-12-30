class_name ComicCaption
extends Label
## A narrator's box: dark words on yellow paper. It is not seen while it has nothing to say.

func _init() -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(1.0, 0.86, 0.45)
	box.border_color = InkArt.INK
	box.set_border_width_all(5)
	box.skew = Vector2(0.1, 0.0)
	box.shadow_color = Color(InkArt.INK, 0.8)
	box.shadow_size = 1
	box.shadow_offset = Vector2(6, 7)
	box.anti_aliasing = true
	box.content_margin_left = 34.0
	box.content_margin_right = 34.0
	box.content_margin_top = 12.0
	box.content_margin_bottom = 14.0
	add_theme_stylebox_override(&"normal", box)
	add_theme_color_override(&"font_color", InkArt.INK)
	add_theme_font_override(&"font", ComicButton.get_bold())
	add_theme_font_size_override(&"font_size", 28)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _draw() -> void:
	self_modulate.a = 0.0 if text.is_empty() else 1.0

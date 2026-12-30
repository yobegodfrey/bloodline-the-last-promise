class_name MenuScreen
extends Control
## Base for full-screen menus. Keeps a control focused whenever a pad or keyboard is in use.

signal closed

const ACCENT: Color = Color(1.0, 0.72, 0.2)
const ROW_HEIGHT: float = 84.0
const CONTENT_WIDTH: float = 1000.0

var content: VBoxContainer = VBoxContainer.new()

var _margin: MarginContainer = MarginContainer.new()
var _last_focus: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = _create_theme()
	_create_frame()
	_build()
	InputManager.device_changed.connect(func(_kind: InputManager.DeviceKind) -> void: restore_focus())
	visibility_changed.connect(_update_parent)
	get_viewport().gui_focus_changed.connect(_on_focus_changed)
	get_viewport().size_changed.connect(_apply_safe_area)
	InputManager.screen_changed.connect(_apply_safe_area)
	_apply_safe_area()
	restore_focus()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and not has_open_submenu() and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel()


## Lets a second finger press buttons while the first still rests on the screen, for example on the stick.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or has_open_submenu() or not event is InputEventScreenTouch or not event.pressed:
		return
	# This runs before InputManager counts the new finger.
	if InputManager.fingers.is_empty():
		return
	for button: Button in content.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and not button.disabled and button.get_global_rect().has_point(event.position):
			get_viewport().set_input_as_handled()
			InputManager.fingers[event.index] = true
			button.pressed.emit()
			return


func open() -> void:
	show()
	restore_focus()


func close() -> void:
	hide()
	closed.emit()


## Touch players do not need a highlight; everyone else must always have one.
func restore_focus() -> void:
	if not is_node_ready() or not is_visible_in_tree() or has_open_submenu() or InputManager.device_kind == InputManager.DeviceKind.TOUCH:
		return
	var current: Control = get_viewport().gui_get_focus_owner()
	if current != null and content.is_ancestor_of(current) and current.is_visible_in_tree():
		return
	if is_instance_valid(_last_focus) and _last_focus.is_visible_in_tree():
		_last_focus.grab_focus()
		return
	var first: Control = _find_focusable(content)
	if first != null:
		first.grab_focus()


## Adds a screen that opens on top of this one. Focus returns here when it closes.
func add_submenu(menu: MenuScreen) -> void:
	add_child(menu)
	menu.hide()
	menu.closed.connect(restore_focus)


func has_open_submenu() -> bool:
	return get_children().any(func(child: Node) -> bool: return child is MenuScreen and child.visible)


## Hides the menu behind this one, so it neither shows through nor takes the focus.
func _update_parent() -> void:
	var parent: MenuScreen = get_parent() as MenuScreen
	if parent != null:
		parent._margin.visible = not parent.has_open_submenu()


func add_label(text: String = "") -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(label)
	return label


func add_button(text: String, callback: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size.y = ROW_HEIGHT
	button.pressed.connect(AudioManager.play.bind(&"ui_accept"))
	if callback.is_valid():
		button.pressed.connect(callback)
	content.add_child(button)
	return button


## Override to add rows to `content`.
func _build() -> void:
	pass


## Override to change what Back does.
func _cancel() -> void:
	close()


func _title() -> String:
	return ""


## Override to let a picture behind the menu show through.
func _get_shade() -> float:
	return 0.94


func _find_focusable(from: Node) -> Control:
	for child: Node in from.get_children():
		if child is Control and child.visible:
			if child.focus_mode == Control.FOCUS_ALL:
				return child
			var nested: Control = _find_focusable(child)
			if nested != null:
				return nested
	return null


func _on_focus_changed(control: Control) -> void:
	if content.is_ancestor_of(control):
		if control != _last_focus and is_visible_in_tree():
			AudioManager.play(&"ui_move", -6.0)
		_last_focus = control


func _apply_safe_area() -> void:
	var full: Rect2 = get_viewport_rect()
	var safe: Rect2 = SafeArea.get_rect(get_viewport())
	_margin.add_theme_constant_override(&"margin_left", int(safe.position.x) + 48)
	_margin.add_theme_constant_override(&"margin_top", int(safe.position.y) + 40)
	_margin.add_theme_constant_override(&"margin_right", int(full.end.x - safe.end.x) + 48)
	_margin.add_theme_constant_override(&"margin_bottom", int(full.end.y - safe.end.y) + 40)


func _create_frame() -> void:
	var background: ColorRect = ColorRect.new()
	background.color = Color(0.06, 0.05, 0.09, _get_shade())
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 24)
	_margin.add_child(column)
	var heading: Label = Label.new()
	heading.text = _title()
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_override(&"font", InkArt.get_title_font())
	heading.add_theme_color_override(&"font_color", Color(1.0, 0.8, 0.35))
	heading.add_theme_color_override(&"font_outline_color", InkArt.INK)
	heading.add_theme_constant_override(&"outline_size", 18)
	heading.add_theme_font_size_override(&"font_size", 66)
	column.add_child(heading)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	column.add_child(scroll)
	content.custom_minimum_size.x = CONTENT_WIDTH
	content.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	content.add_theme_constant_override(&"separation", 14)
	scroll.add_child(content)


func _create_theme() -> Theme:
	var result: Theme = Theme.new()
	result.default_font_size = 34
	result.set_stylebox(&"normal", &"Button", _create_plate(Color(0.17, 0.14, 0.23, 0.94), InkArt.INK))
	result.set_stylebox(&"hover", &"Button", _create_plate(Color(0.27, 0.2, 0.32, 0.96), InkArt.INK))
	result.set_stylebox(&"pressed", &"Button", _create_plate(Color(0.78, 0.2, 0.19), InkArt.INK))
	result.set_stylebox(&"disabled", &"Button", _create_plate(Color(0.14, 0.13, 0.17, 0.7), InkArt.INK))
	var focus: StyleBoxFlat = _create_plate(Color(0.78, 0.2, 0.19, 0.4), ACCENT)
	focus.shadow_size = 0
	result.set_stylebox(&"focus", &"Button", focus)
	result.set_color(&"font_color", &"Button", Color(0.97, 0.95, 0.88))
	result.set_color(&"font_focus_color", &"Button", Color.WHITE)
	# Sliders have no focus outline in Godot, so the filled part changes colour instead.
	result.set_stylebox(&"slider", &"HSlider", _create_bar(Color(0.25, 0.24, 0.3)))
	result.set_stylebox(&"grabber_area", &"HSlider", _create_bar(Color(0.6, 0.6, 0.66)))
	result.set_stylebox(&"grabber_area_highlight", &"HSlider", _create_bar(ACCENT))
	return result


## A slanted plate with an ink edge, like the panels in the game.
func _create_plate(color: Color, edge: Color) -> StyleBoxFlat:
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	plate.bg_color = color
	plate.border_color = edge
	plate.set_border_width_all(5)
	plate.skew = Vector2(0.14, 0.0)
	plate.shadow_color = Color(InkArt.INK, 0.7)
	plate.shadow_size = 2
	plate.shadow_offset = Vector2(6, 7)
	plate.set_content_margin_all(10.0)
	plate.anti_aliasing = true
	return plate


func _create_bar(color: Color) -> StyleBoxFlat:
	var bar: StyleBoxFlat = StyleBoxFlat.new()
	bar.bg_color = color
	bar.set_corner_radius_all(8)
	bar.content_margin_top = 9.0
	bar.content_margin_bottom = 9.0
	return bar

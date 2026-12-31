class_name MenuScreen
extends Control
## Base for full-screen menus. Each is a page of a comic: an illustration, a heading and a panel with the choices.
## Keeps a control focused whenever a pad or keyboard is in use.
##
## Whatever moves on a page is only drawn moving. The controls stand in their place from the first frame and react at once.

signal closed

const ACCENT: Color = Color(1.0, 0.72, 0.2)
const ROW_HEIGHT: float = 88.0
## A tap may tremble this far before it counts as a swipe.
const TAP_SLACK: int = 22
const BACK_SIZE: Vector2 = Vector2(272.0, 98.0)
## Time between two buttons that pop up. After a while the rest, mostly out of view, follows faster.
const POP_STEP: float = 0.022
const LONGEST_POP: float = 0.3

var content: VBoxContainer = VBoxContainer.new()
var backdrop: MenuBackdrop
var title: ComicTitle = ComicTitle.new()

var _margin: MarginContainer = MarginContainer.new()
var _column: VBoxContainer = VBoxContainer.new()
## Stands still above the part that scrolls: the way back, then the heading.
var _header: HBoxContainer = HBoxContainer.new()
var _scroll: ScrollContainer = ScrollContainer.new()
var _back: ComicButton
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


## A page that nobody has opened may never have put its parts together. Then they have no parent to go with.
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for part: Variant in [_margin, _column, _header, _scroll, content, title]:
		if is_instance_valid(part) and part.get_parent() == null:
			part.free()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and not has_open_submenu() and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel()
	elif is_visible_in_tree() and not has_open_submenu() and InputRemapper.is_pad_event(event) and event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		_press_menu()


## Lets a second finger press buttons while the first still rests on the screen, for example on the stick.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or has_open_submenu() or not event is InputEventScreenTouch or not event.pressed:
		return
	# This runs before InputManager counts the new finger.
	if InputManager.fingers.is_empty():
		return
	var button: Button = find_button(event.position)
	if button != null and not button.disabled:
		get_viewport().set_input_as_handled()
		InputManager.fingers[event.index] = true
		button.pressed.emit()


## The button that can be seen at this place, or null. What has been scrolled away does not count.
func find_button(point: Vector2) -> Button:
	if _back != null and _back.is_visible_in_tree() and _back.get_global_rect().has_point(point):
		return _back
	if not _scroll.get_global_rect().has_point(point):
		return null
	for button: Button in content.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and button.get_global_rect().has_point(point):
			return button
	return null


func open() -> void:
	var turns: bool = _turns_page()
	if turns:
		for button: Node in _column.find_children("*", "Button", true, false):
			if button is ComicButton:
				button.hold()
	show()
	restore_focus()
	if turns:
		# Seen when the sweeping colours cover the screen. It listens to the player from now on.
		modulate.a = 0.0
		SceneRouter.turn_page(true, _appear)
	else:
		_appear()


func close() -> void:
	var parent: MenuScreen = get_parent() as MenuScreen
	var was_open: bool = visible
	modulate.a = 1.0
	hide()
	_cover_parent(false)
	if was_open and parent != null and _turns_page():
		parent._margin.modulate.a = 0.0
		SceneRouter.turn_page(false, parent._return)
	closed.emit()


## Called while the colours hide the screen. These are methods, not lambdas, so a page that is gone by then is simply left out.
func _appear() -> void:
	modulate.a = 1.0
	_cover_parent(visible)
	if visible:
		enter()


func _return() -> void:
	_margin.modulate.a = 1.0
	enter()


## A picture nobody can see is not drawn.
func _cover_parent(is_covered: bool) -> void:
	var parent: MenuScreen = get_parent() as MenuScreen
	if parent != null:
		parent.backdrop.visible = not is_covered


## Plays the entrance of the page.
func enter() -> void:
	backdrop.enter()
	if SettingsManager.get_value(&"reduced_effects"):
		return
	title.slam()
	var delay: float = 0.03
	for button: Node in _column.find_children("*", "Button", true, false):
		if button is ComicButton:
			button.appear(delay)
			if not button.is_visible_in_tree():
				continue
			delay += POP_STEP if delay < LONGEST_POP else POP_STEP * 0.4


## Touch players do not need a highlight; everyone else must always have one.
func restore_focus() -> void:
	if not is_node_ready() or not is_visible_in_tree() or has_open_submenu() or InputManager.device_kind == InputManager.DeviceKind.TOUCH:
		return
	var current: Control = get_viewport().gui_get_focus_owner()
	if current != null and _column.is_ancestor_of(current) and current.is_visible_in_tree():
		return
	if is_instance_valid(_last_focus) and _last_focus.is_visible_in_tree():
		_last_focus.grab_focus()
		return
	var first: Control = _find_focusable(content)
	if first != null:
		first.grab_focus()


## Adds a screen that opens on top of this one. Focus returns here when it closes.
func add_submenu(menu: MenuScreen) -> void:
	# Hidden first, or it would take the focus while it is being built.
	menu.hide()
	add_child(menu)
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


## A narrator's box.
func add_caption(text: String = "") -> ComicCaption:
	var caption: ComicCaption = ComicCaption.new()
	caption.text = text
	content.add_child(caption)
	return caption


## A line of lettering between groups of buttons.
func add_heading(text: String) -> ComicTitle:
	var heading: ComicTitle = ComicTitle.new()
	heading.words = text
	heading.letters = 34.0
	heading.custom_minimum_size.y = 74.0
	heading.strip = Color(0.3, 0.24, 0.46)
	content.add_child(heading)
	return heading


func add_button(text: String, callback: Callable, into: Control = null) -> Button:
	var button: ComicButton = ComicButton.new(text)
	button.custom_minimum_size.y = ROW_HEIGHT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# A swipe that starts on a button scrolls the page, and the button lets go.
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.pressed.connect(func() -> void: AudioManager.play(&"menu_back" if text in ["Back", "Cancel"] else &"menu_select", 0.0, 0.04))
	if callback.is_valid():
		button.pressed.connect(callback)
	(into if into != null else content).add_child(button)
	return button


## The way back. It stands beside the heading, outside the part that scrolls, so it can always be seen and pressed.
func add_back(callback: Callable = close) -> Button:
	_back = add_button("Back", callback, _header)
	_header.move_child(_back, 0)
	_back.custom_minimum_size = BACK_SIZE
	_back.size_flags_horizontal = Control.SIZE_FILL
	_back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_back.paper = ComicButton.GOLD
	_back.letter_share = 0.4
	return _back


## A button with a picture above its caption.
func add_card(text: String, callback: Callable, art: Callable, height: float, into: Control) -> ComicButton:
	var card: ComicButton = add_button(text, callback, into)
	card.art = art
	card.custom_minimum_size.y = height
	return card


func add_grid(columns: int) -> GridContainer:
	var grid: GridContainer = GridContainer.new()
	grid.columns = columns
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override(&"h_separation", 16)
	grid.add_theme_constant_override(&"v_separation", 12)
	content.add_child(grid)
	return grid


## Left and right change the value of a button that has one, as they do for a slider. `change` gets -1 or 1.
func add_ways(button: Button, change: Callable) -> void:
	button.gui_input.connect(func(event: InputEvent) -> void:
		for step: int in [-1, 1]:
			if event.is_action_pressed(&"ui_left" if step < 0 else &"ui_right"):
				button.accept_event()
				AudioManager.play(&"ui_move")
				change.call(step))


## Override to add rows to `content`.
func _build() -> void:
	pass


## Override to change what Back does.
func _cancel() -> void:
	AudioManager.play(&"menu_back", 0.0, 0.04)
	close()


## What the Menu button of a controller does here: it leaves the page.
func _press_menu() -> void:
	_cancel()


func _title() -> String:
	return ""


## Override to choose the illustration. See MenuBackdrop.
func _get_scene() -> Dictionary:
	return {}


func _create_backdrop() -> MenuBackdrop:
	return MenuBackdrop.new(_get_scene())


## Colours sweep across the screen when this page opens or closes.
func _turns_page() -> bool:
	return is_inside_tree() and not SettingsManager.get_value(&"reduced_effects")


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
	if _column.is_ancestor_of(control):
		if control != _last_focus and is_visible_in_tree():
			AudioManager.play(&"ui_move")
		_last_focus = control


func _apply_safe_area() -> void:
	var full: Rect2 = get_viewport_rect()
	var room: Rect2 = backdrop.fit(full.size, SafeArea.get_rect(get_viewport()))
	_margin.add_theme_constant_override(&"margin_left", int(room.position.x))
	_margin.add_theme_constant_override(&"margin_top", int(room.position.y))
	_margin.add_theme_constant_override(&"margin_right", int(full.end.x - room.end.x))
	_margin.add_theme_constant_override(&"margin_bottom", int(full.end.y - room.end.y))


func _create_frame() -> void:
	backdrop = _create_backdrop()
	add_child(backdrop)
	_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_margin)
	_column.add_theme_constant_override(&"separation", 14)
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_margin.add_child(_column)
	title.words = _title()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_child(title)
	_column.add_child(_header)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.scroll_deadzone = TAP_SLACK
	_column.add_child(_scroll)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override(&"separation", 10)
	# Keeps the shadows and the frame of the chosen button away from the scroll bar.
	var gap: MarginContainer = MarginContainer.new()
	gap.add_theme_constant_override(&"margin_right", 16)
	gap.add_theme_constant_override(&"margin_left", 6)
	gap.add_theme_constant_override(&"margin_top", 6)
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(gap)
	gap.add_child(content)


func _create_theme() -> Theme:
	var result: Theme = Theme.new()
	result.default_font_size = 31
	result.set_color(&"font_color", &"Label", Color(0.97, 0.95, 0.88))
	var mark: StyleBoxFlat = StyleBoxFlat.new()
	mark.bg_color = Color(ACCENT, 0.14)
	mark.skew = Vector2(0.05, 0.0)
	result.set_stylebox(&"focus", &"Label", mark)
	var track: StyleBoxFlat = _create_bar(Color(0.05, 0.04, 0.075, 0.8))
	result.set_stylebox(&"scroll", &"VScrollBar", track)
	result.set_stylebox(&"grabber", &"VScrollBar", _create_bar(ComicButton.PAPER))
	result.set_stylebox(&"grabber_highlight", &"VScrollBar", _create_bar(ACCENT))
	result.set_stylebox(&"grabber_pressed", &"VScrollBar", _create_bar(ComicButton.RED))
	return result


func _create_bar(color: Color) -> StyleBoxFlat:
	var bar: StyleBoxFlat = StyleBoxFlat.new()
	bar.bg_color = color
	bar.border_color = InkArt.INK
	bar.set_border_width_all(3)
	bar.content_margin_left = 9.0
	bar.content_margin_right = 9.0
	return bar

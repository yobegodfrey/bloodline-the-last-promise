extends CanvasLayer
## Autoload "GraphicsManager". Applies the graphics profile and the frame limit, and shows the frame rate.
##
## Quality: smooth edges, glows, rain and air, full screen resolution.
## Performance: none of these, and never more than 1080 lines, however sharp the screen is.
##
## On a computer it also looks after the window. F11 and Alt+Enter do the same as the setting.

## The game advances 60 times a second, so more pictures than that would only cost battery.
const FULL_RATE: int = 60
const SAVING_RATE: int = 30
## A 60 Hz screen already sets the pace. A limit on top of it makes every second picture late.
const FAST_SCREEN: float = 75.0
const PERFORMANCE_LINES: int = 1080
## Phones with less memory than this start with the Performance profile.
const LOW_MEMORY: int = 3 * 1024 * 1024 * 1024
const REPORT_TIME: float = 0.5

var _label: Label = Label.new()
var _time: float = 0.0
var _frames: int = 0
var _worst: float = 0.0
## What the window goes back to after full screen: as it was, or maximised.
var _window_before: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_WINDOWED


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 110
	_label.add_theme_font_size_override(&"font_size", 26)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 8)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	if not FileAccess.file_exists(SettingsManager.file_path) and is_weak(OS.get_memory_info().get("physical", -1)):
		SettingsManager.set_value(&"performance_mode", true)
	SettingsManager.changed.connect(func(key: StringName) -> void:
		if key in [&"performance_mode", &"battery_saver", &"show_fps"]:
			apply()
		elif key == &"full_screen":
			apply_window())
	get_tree().root.size_changed.connect(apply)
	apply()
	apply_window()


## Runs before buttons see the key, so Alt+Enter never presses the chosen one.
func _input(event: InputEvent) -> void:
	if has_window() and is_window_key(event):
		get_viewport().set_input_as_handled()
		SettingsManager.set_value(&"full_screen", not SettingsManager.get_value(&"full_screen"))
		SettingsManager.save_file()


## Whether there is a window whose size the player can choose.
static func has_window() -> bool:
	return OS.has_feature("pc")


## F11, unless the player gave that key to an action, or Alt+Enter.
static func is_window_key(event: InputEvent) -> bool:
	if not event is InputEventKey or not event.pressed or event.echo:
		return false
	if event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		return event.alt_pressed
	return event.keycode == KEY_F11 and not InputMap.get_actions().any(func(action: StringName) -> bool: return not action.begins_with("ui_") and InputMap.event_is_action(event, action))


func apply_window() -> void:
	if not has_window():
		return
	var now: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	var is_full: bool = now in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	if is_full == SettingsManager.get_value(&"full_screen"):
		return
	if not is_full:
		_window_before = now if now == DisplayServer.WINDOW_MODE_MAXIMIZED else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(_window_before if is_full else DisplayServer.WINDOW_MODE_FULLSCREEN)


## `memory` is in bytes. Unknown amounts count as strong.
static func is_weak(memory: int) -> bool:
	return memory > 0 and memory < LOW_MEMORY


func apply() -> void:
	var fast: bool = SettingsManager.get_value(&"performance_mode")
	var root: Window = get_tree().root
	root.msaa_2d = Viewport.MSAA_DISABLED if fast else Viewport.MSAA_2X
	root.content_scale_mode = get_scale_mode(fast, root.size.y)
	# A test run must not wait for a screen.
	if DisplayServer.get_name() != "headless":
		Engine.max_fps = get_limit(SettingsManager.get_value(&"battery_saver"), DisplayServer.screen_get_refresh_rate())
	_label.visible = SettingsManager.get_value(&"show_fps")
	set_process(_label.visible)


## Pictures a second, or 0 to leave it to the screen. `refresh` is -1 when unknown.
static func get_limit(saves_battery: bool, refresh: float) -> int:
	if saves_battery:
		return SAVING_RATE
	return FULL_RATE if refresh > FAST_SCREEN else 0


static func get_scale_mode(fast: bool, lines: int) -> Window.ContentScaleMode:
	return Window.CONTENT_SCALE_MODE_VIEWPORT if fast and lines > PERFORMANCE_LINES else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS


func _process(delta: float) -> void:
	var real: float = delta / maxf(Engine.time_scale, 0.001)
	_time += real
	_frames += 1
	_worst = maxf(_worst, real)
	if _time < REPORT_TIME:
		return
	_label.text = "%d FPS   slowest %.0f ms" % [roundi(_frames / _time), _worst * 1000.0]
	var safe: Rect2 = SafeArea.get_rect(get_viewport())
	_label.position = Vector2(safe.get_center().x - _label.size.x * 0.5, safe.position.y + 6.0)
	_time = 0.0
	_frames = 0
	_worst = 0.0

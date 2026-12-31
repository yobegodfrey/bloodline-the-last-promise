extends Node
## Autoload "InputManager". Tracks which input device the player is using.
##
## Gameplay code reads InputMap actions and never asks what hardware is attached.
## UI listens to the signals here to choose prompts and to show or hide touch controls.

signal device_changed(kind: DeviceKind)
signal controller_connected(device: int, pad_name: String)
signal controller_disconnected(device: int, was_active: bool)
## The usable part of the screen changed, also without a new size: turning a phone around moves the notch.
signal screen_changed
## The player changed from the mouse to the keys or back. Both together are one device, but some buttons have two names.
signal pointer_changed

enum DeviceKind { KEYBOARD, TOUCH, GAMEPAD }
enum PadFamily { GENERIC, XBOX, PLAYSTATION, NINTENDO }

const NO_PAD: int = -1
## Stick travel needed before a pad takes over, so a drifting stick cannot steal focus.
const TAKEOVER_THRESHOLD: float = 0.5
const STICK_ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down",
	&"aim_left", &"aim_right", &"aim_up", &"aim_down",
]
## Phone hardware keys. They must not make the game think a keyboard is in use.
const PHONE_KEYS: Array[Key] = [KEY_VOLUMEUP, KEY_VOLUMEDOWN, KEY_VOLUMEMUTE, KEY_BACK]
const SCREEN_CHECK: float = 0.5
## Parts of controller names, and the makers' numbers on USB and Bluetooth, for names that say nothing.
const FAMILY_HINTS: Dictionary = {
	PadFamily.PLAYSTATION: ["dualshock", "dualsense", "playstation", "ps4", "ps5", "sony"],
	PadFamily.NINTENDO: ["nintendo", "switch pro", "joy-con", "joycon"],
	PadFamily.XBOX: ["xbox", "xinput", "x-box", "series x", "series s", "microsoft"],
}
const MAKERS: Dictionary = {0x045e: PadFamily.XBOX, 0x054c: PadFamily.PLAYSTATION, 0x057e: PadFamily.NINTENDO}
## Pixels the mouse has to travel within MOUSE_PAUSE seconds before it counts as used. A bump on the desk does not.
const MOUSE_TAKEOVER: float = 90.0
const MOUSE_PAUSE: float = 0.35
## A direction held on a controller goes on through a menu like a held key does: after a moment, then this often.
const REPEAT_DELAY: float = 0.42
const REPEAT_STEP: float = 0.1
const MENU_WAYS: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right"]

var device_kind: DeviceKind = DeviceKind.KEYBOARD
## The pad that last sent input, or NO_PAD.
var active_pad: int = NO_PAD
var pad_family: PadFamily = PadFamily.GENERIC
## Fingers on the screen. Only the first one is turned into clicks by Godot.
var fingers: Dictionary = {}
## True after the mouse was used for something the keyboard can do as well.
var prefers_mouse: bool = false

var _safe_rect: Rect2
var _next_screen_check: float = 0.0
var _time: float = 0.0
var _last_mouse: float = -INF
var _last_motion: float = -INF
var _travel: float = 0.0
var _held_way: StringName = &""
var _next_repeat: float = 0.0


func _ready() -> void:
	# Devices must keep being tracked while the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(handle_connection_change)
	SettingsManager.changed.connect(_on_setting_changed)
	InputRemapper.apply_saved()
	apply_deadzone()
	device_kind = _fallback_kind()
	var pads: Array[int] = Input.get_connected_joypads()
	if not pads.is_empty():
		_use_pad(pads[0], Input.get_joy_name(pads[0]))


func _process(delta: float) -> void:
	_time += delta
	_repeat_way(delta)
	_next_screen_check -= delta
	if _next_screen_check > 0.0:
		return
	_next_screen_check = SCREEN_CHECK
	var rect: Rect2 = SafeArea.get_rect(get_viewport())
	if rect != _safe_rect:
		_safe_rect = rect
		screen_changed.emit()


func _notification(what: int) -> void:
	# Releases are lost while another app is in front.
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		fingers.clear()
	# Android's Back gesture: pause during play, otherwise go back one menu.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		var playing: bool = get_tree().has_group(&"gameplay") and not get_tree().paused
		for pressed: bool in [true, false]:
			var event: InputEventAction = InputEventAction.new()
			event.action = &"pause" if playing else &"ui_cancel"
			event.pressed = pressed
			Input.parse_input_event(event)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_count_finger(event)
	# Mouse events synthesised from touches would otherwise read as a keyboard/mouse user.
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventJoypadButton and event.pressed:
		_use_pad(event.device, Input.get_joy_name(event.device))
	elif event is InputEventJoypadMotion and absf(event.axis_value) >= TAKEOVER_THRESHOLD:
		_use_pad(event.device, Input.get_joy_name(event.device))
	elif event is InputEventKey and event.keycode in PHONE_KEYS:
		return
	elif event is InputEventKey and event.is_pressed():
		_set_kind(DeviceKind.KEYBOARD)
		if prefers_mouse and _has_mouse_twin(event):
			_set_prefers_mouse(false)
	elif event is InputEventMouseButton and event.is_pressed():
		_last_mouse = _time
		_set_kind(DeviceKind.KEYBOARD)
		_set_prefers_mouse(true)
	elif event is InputEventMouseMotion:
		_track_mouse(event)


## For whoever a touch belongs to: nothing else in the game sees it after this.
func claim_touch(event: InputEventScreenTouch) -> void:
	_count_finger(event)
	get_viewport().set_input_as_handled()


## Public so tests can simulate plugging and unplugging without hardware.
func handle_connection_change(device: int, connected: bool) -> void:
	if connected:
		var pad_name: String = Input.get_joy_name(device)
		controller_connected.emit(device, pad_name)
		if active_pad == NO_PAD:
			_use_pad(device, pad_name)
		return
	var was_active: bool = device == active_pad
	if was_active:
		active_pad = NO_PAD
		pad_family = PadFamily.GENERIC
		# A stick held during the disconnect would otherwise keep the player walking.
		release_all_actions()
		# Never leave the player without a usable control scheme.
		_set_kind(_fallback_kind())
	controller_disconnected.emit(device, was_active)


## Seconds since the mouse was last used on purpose.
func get_mouse_age() -> float:
	return _time - _last_mouse


## What is known about a connected controller: name, family, whether it can shake.
func describe_pad(device: int) -> Dictionary:
	var pad_name: String = Input.get_joy_name(device)
	return {"name": pad_name if pad_name != "" else "Controller %d" % (device + 1), "family": identify_family(pad_name, _get_maker(device)), "shakes": device in Input.get_connected_joypads() and Input.has_joy_vibration(device)}


func release_all_actions() -> void:
	for action: StringName in InputMap.get_actions():
		if Input.is_action_pressed(action):
			Input.action_release(action)


func apply_deadzone() -> void:
	for action: StringName in STICK_ACTIONS:
		InputMap.action_set_deadzone(action, SettingsManager.get_value(&"stick_deadzone"))


func rumble(weak: float, strong: float, seconds: float) -> void:
	if active_pad != NO_PAD and SettingsManager.get_value(&"vibration"):
		Input.start_joy_vibration(active_pad, weak, strong, seconds)


## By its name first, since many pads of other makers copy the layout of an Xbox controller and say so.
static func identify_family(pad_name: String, maker: int = 0) -> PadFamily:
	var lowered: String = pad_name.to_lower()
	for family: PadFamily in FAMILY_HINTS:
		if FAMILY_HINTS[family].any(func(hint: String) -> bool: return lowered.contains(hint)):
			return family
	return MAKERS.get(maker, PadFamily.GENERIC)


static func _get_maker(device: int) -> int:
	if not device in Input.get_connected_joypads():
		return 0
	var id: Variant = Input.get_joy_info(device).get("vendor_id", 0)
	return id if id is int else str(id).to_int()


## True when a mouse button does the same as this key.
func _has_mouse_twin(event: InputEventKey) -> bool:
	for action: StringName in InputRemapper.MOUSE_ACTIONS:
		if event.is_action(action) and not InputRemapper.get_events(action, InputRemapper.Device.MOUSE).is_empty():
			return true
	return false


func _set_prefers_mouse(on: bool) -> void:
	if prefers_mouse != on:
		prefers_mouse = on
		pointer_changed.emit()


func _track_mouse(event: InputEventMouseMotion) -> void:
	if _time - _last_motion > MOUSE_PAUSE:
		_travel = 0.0
	_last_motion = _time
	_travel += event.relative.length()
	if _travel >= MOUSE_TAKEOVER:
		_last_mouse = _time
		_set_kind(DeviceKind.KEYBOARD)


## Sends the direction again while a stick or D-pad is held in a menu. Keyboards do this by themselves.
func _repeat_way(delta: float) -> void:
	var way: StringName = &""
	if device_kind == DeviceKind.GAMEPAD and get_viewport().gui_get_focus_owner() != null:
		for action: StringName in MENU_WAYS:
			if Input.is_action_pressed(action):
				way = action
	if way != _held_way:
		_held_way = way
		_next_repeat = REPEAT_DELAY
		return
	if way == &"":
		return
	_next_repeat -= delta
	if _next_repeat > 0.0:
		return
	_next_repeat = REPEAT_STEP
	var event: InputEventAction = InputEventAction.new()
	event.action = way
	event.pressed = true
	# Only for the menus: the state of the action itself does not change.
	get_viewport().push_input(event)


func _count_finger(event: InputEventScreenTouch) -> void:
	if event.pressed:
		fingers[event.index] = true
		_set_kind(DeviceKind.TOUCH)
	else:
		fingers.erase(event.index)


func _use_pad(device: int, pad_name: String) -> void:
	if active_pad != device:
		active_pad = device
		pad_family = identify_family(pad_name, _get_maker(device))
		# Force a refresh: two pads can need different prompts.
		device_kind = DeviceKind.GAMEPAD
		_show_pointer()
		device_changed.emit(device_kind)
		return
	_set_kind(DeviceKind.GAMEPAD)


func _set_kind(kind: DeviceKind) -> void:
	if device_kind == kind:
		return
	device_kind = kind
	_show_pointer()
	device_changed.emit(kind)


## The arrow of the mouse would only be in the way of a controller.
func _show_pointer() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if device_kind == DeviceKind.GAMEPAD else Input.MOUSE_MODE_VISIBLE


func _fallback_kind() -> DeviceKind:
	return DeviceKind.TOUCH if DisplayServer.is_touchscreen_available() else DeviceKind.KEYBOARD


func _on_setting_changed(key: StringName) -> void:
	if key == &"stick_deadzone":
		apply_deadzone()

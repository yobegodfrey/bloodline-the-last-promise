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

enum DeviceKind { KEYBOARD, TOUCH, GAMEPAD }
enum PadFamily { GENERIC, XBOX, PLAYSTATION }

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

var device_kind: DeviceKind = DeviceKind.KEYBOARD
## The pad that last sent input, or NO_PAD.
var active_pad: int = NO_PAD
var pad_family: PadFamily = PadFamily.GENERIC
## Fingers on the screen. Only the first one is turned into clicks by Godot.
var fingers: Dictionary = {}

var _safe_rect: Rect2
var _next_screen_check: float = 0.0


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
	elif (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		_set_kind(DeviceKind.KEYBOARD)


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


static func identify_family(pad_name: String) -> PadFamily:
	var lowered: String = pad_name.to_lower()
	for hint: String in ["dualshock", "dualsense", "playstation", "ps4", "ps5", "sony"]:
		if lowered.contains(hint):
			return PadFamily.PLAYSTATION
	for hint: String in ["xbox", "xinput", "x-box"]:
		if lowered.contains(hint):
			return PadFamily.XBOX
	return PadFamily.GENERIC


func _count_finger(event: InputEventScreenTouch) -> void:
	if event.pressed:
		fingers[event.index] = true
		_set_kind(DeviceKind.TOUCH)
	else:
		fingers.erase(event.index)


func _use_pad(device: int, pad_name: String) -> void:
	if active_pad != device:
		active_pad = device
		pad_family = identify_family(pad_name)
		# Force a refresh: two pads can need different prompts.
		device_kind = DeviceKind.GAMEPAD
		device_changed.emit(device_kind)
		return
	_set_kind(DeviceKind.GAMEPAD)


func _set_kind(kind: DeviceKind) -> void:
	if device_kind == kind:
		return
	device_kind = kind
	device_changed.emit(kind)


func _fallback_kind() -> DeviceKind:
	return DeviceKind.TOUCH if DisplayServer.is_touchscreen_available() else DeviceKind.KEYBOARD


func _on_setting_changed(key: StringName) -> void:
	if key == &"stick_deadzone":
		apply_deadzone()

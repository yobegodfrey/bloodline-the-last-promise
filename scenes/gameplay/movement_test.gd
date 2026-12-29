extends Node2D
## Step 4 test stage: movement, collision, camera, touch controls and pausing. Not game content.

const MENU: String = "res://scenes/main_menu/test_menu.tscn"
const STAGE_WIDTH: float = 5400.0

@onready var player: Player = $Actors/Player
@onready var pause_menu: PauseMenu = $Menus/PauseMenu
@onready var _camera: GameCamera = $GameCamera
@onready var _status: Label = $Hud/Info/Status
@onready var _action: Label = $Hud/Info/Action
@onready var _hint: Label = $Hud/Info/Hint
@onready var _touch: TouchControls = $Hud/TouchControls


func _ready() -> void:
	_camera.bounds = Vector2(0.0, STAGE_WIDTH)
	_camera.snap()
	var safe: Rect2 = SafeArea.get_rect(get_viewport())
	$Hud/Info.position = safe.position + Vector2(48, 36)
	player.input.action_pressed.connect(_on_action)
	$Actors/Sign.interacted.connect(func() -> void: _action.text = "The sign says: bring her home.")
	pause_menu.quit_requested.connect(_quit)
	pause_menu.closed.connect(_on_resumed)
	InputManager.device_changed.connect(func(_kind: InputManager.DeviceKind) -> void: _refresh_hint())
	InputManager.controller_disconnected.connect(_on_controller_disconnected)
	_refresh_hint()
	print("Movement test ready: %s, viewport %s" % [OS.get_name(), get_viewport_rect().size])


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_pause()


func _process(_delta: float) -> void:
	_status.text = "%s | %s | x %d, depth %d, height %d" % [
		InputManager.DeviceKind.keys()[InputManager.device_kind].capitalize(),
		player.visual.animation, player.position.x, player.position.y, player.height,
	]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		_pause()


func _pause(notice: String = "") -> void:
	_touch.release_all()
	$Hud.hide()
	pause_menu.pause(notice)


func _on_resumed() -> void:
	player.input.clear()
	$Hud.show()
	_refresh_hint()


func _on_controller_disconnected(_device: int, was_active: bool) -> void:
	if was_active:
		_pause("Controller disconnected. Reconnect it, or continue with another input.")


func _on_action(action: StringName) -> void:
	_action.text = "Input received: %s" % String(action).capitalize()
	print("Action: %s" % action)


func _refresh_hint() -> void:
	if InputManager.device_kind == InputManager.DeviceKind.TOUCH:
		_hint.text = "Push the stick to its edge to run. Attack buttons work from step 5."
		return
	var parts: PackedStringArray = []
	for action: StringName in [&"jump", &"dodge", &"sprint", &"interact", &"ghost_fury", &"pause"]:
		parts.append("%s: %s" % [String(action).capitalize(), InputPrompts.for_action(action)])
	_hint.text = "   ".join(parts)


func _quit() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU)

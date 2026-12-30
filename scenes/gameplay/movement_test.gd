extends PlayableStage
## Test stage for movement, collision, camera and input devices. Not game content.

@onready var _status: Label = $Hud/Info/Status
@onready var _action: Label = $Hud/Info/Action
@onready var _hint: Label = $Hud/Info/Hint


func _ready() -> void:
	super()
	dress("yard", 62)
	$Hud/Info.position = SafeArea.get_rect(get_viewport()).position + Vector2(48, 36)
	player.input.action_pressed.connect(_on_action)
	$Actors/Sign.interacted.connect(func() -> void: _action.text = "The sign says: bring her home.")
	InputManager.device_changed.connect(func(_kind: InputManager.DeviceKind) -> void: _refresh_hint())
	_refresh_hint()


func _process(_delta: float) -> void:
	_status.text = "%s | %s | x %d, depth %d, height %d" % [
		InputManager.DeviceKind.keys()[InputManager.device_kind].capitalize(),
		player.visual.animation, player.position.x, player.position.y, player.height,
	]


func _on_resumed() -> void:
	super()
	_refresh_hint()


func _on_action(action: StringName) -> void:
	_action.text = "Input received: %s" % String(action).capitalize()


func _refresh_hint() -> void:
	if InputManager.device_kind == InputManager.DeviceKind.TOUCH:
		_hint.text = "Hold an arrow to run." if SettingsManager.get_value(&"touch_arrows") else "Push the stick to its edge to run."
		return
	var parts: PackedStringArray = []
	for action: StringName in [&"jump", &"dodge", &"sprint", &"interact", &"ghost_fury", &"pause"]:
		parts.append("%s: %s" % [String(action).capitalize(), InputPrompts.for_action(action)])
	_hint.text = "   ".join(parts)

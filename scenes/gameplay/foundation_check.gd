extends Node2D
## Temporary main scene for milestone 1. It proves that the project boots, renders and
## receives input on each target. The main menu replaces it in phase 7.

const MOVE_SPEED: float = 520.0
## Walkable strip: x is limited by the screen, y is depth on the fighting plane.
const PLANE_TOP: float = 640.0
const PLANE_BOTTOM: float = 960.0
const SIDE_MARGIN: float = 60.0

const TRACKED_ACTIONS: Array[StringName] = [
	&"jump", &"attack_light", &"attack_heavy", &"dodge", &"shoot", &"aim",
	&"switch_melee", &"switch_ranged", &"ghost_fury", &"pause",
]

@onready var _marker: Node2D = $Marker
@onready var _device_label: Label = $Hud/Info/Device
@onready var _action_label: Label = $Hud/Info/Action


func _ready() -> void:
	InputManager.device_changed.connect(_on_device_changed)
	_on_device_changed(InputManager.device_kind)
	print("Foundation check ready: %s, renderer %s, viewport %s" % [
		OS.get_name(), RenderingServer.get_current_rendering_method(), get_viewport_rect().size,
	])


func _process(delta: float) -> void:
	var direction: Vector2 = Input.get_vector(
		&"move_left", &"move_right", &"move_up", &"move_down"
	)
	var target: Vector2 = _marker.position + direction * MOVE_SPEED * delta
	_marker.position = target.clamp(
		Vector2(SIDE_MARGIN, PLANE_TOP),
		Vector2(get_viewport_rect().size.x - SIDE_MARGIN, PLANE_BOTTOM)
	)


func _unhandled_input(event: InputEvent) -> void:
	for action: StringName in TRACKED_ACTIONS:
		if event.is_action_pressed(action):
			_action_label.text = "Last action: %s" % action
			print("Action: %s" % action)
	if event is InputEventScreenTouch and event.pressed:
		_action_label.text = "Last touch: %s" % Vector2i(event.position)
		print("Touch: %s" % Vector2i(event.position))


func _on_device_changed(kind: InputManager.DeviceKind) -> void:
	var text: String = "Active input: %s" % InputManager.DeviceKind.keys()[kind].capitalize()
	if kind == InputManager.DeviceKind.GAMEPAD:
		text += " (jump: %s)" % InputManager.get_button_prompt(JOY_BUTTON_A)
	_device_label.text = text

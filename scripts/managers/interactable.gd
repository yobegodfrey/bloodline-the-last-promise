class_name Interactable
extends Area2D
## Something the player can use when standing close. The owner decides what happens.

signal interacted

@export var verb: String = "Use"

@onready var _label: Label = $Prompt


func _ready() -> void:
	set_highlighted(false)
	InputManager.device_changed.connect(func(_kind: InputManager.DeviceKind) -> void: _refresh())


func set_highlighted(active: bool) -> void:
	_label.visible = active
	_refresh()


func interact() -> void:
	interacted.emit()


func _refresh() -> void:
	var button: String = InputPrompts.for_action(&"interact")
	_label.text = "Tap Light: %s" % verb if button.is_empty() else "[%s] %s" % [button, verb]

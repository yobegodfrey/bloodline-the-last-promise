class_name Interactable
extends Area2D
## Something the player can use when standing close. The owner decides what happens.

signal interacted

@export var verb: String = "Use"
## A smaller prompt, for things to throw.
@export var is_small: bool = false

var prompt: InteractPrompt


func _ready() -> void:
	prompt = InteractPrompt.new()
	prompt.name = "Prompt"
	prompt.verb = verb
	prompt.is_small = is_small
	add_child(prompt)


func set_highlighted(active: bool) -> void:
	prompt.verb = verb
	prompt.set_wanted(active)


func interact() -> void:
	prompt.answer_press()
	interacted.emit()

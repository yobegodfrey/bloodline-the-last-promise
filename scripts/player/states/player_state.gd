class_name PlayerState
extends Node
## Base class for the player's states. exit() must undo anything enter() switched on.

var player: Player


func enter() -> void:
	pass


func exit() -> void:
	pass


## Returns the name of the next state, or an empty name to stay.
func physics_update(_delta: float) -> StringName:
	return &""


## Moves available from any grounded state.
func check_ground_moves() -> StringName:
	if player.input.consume(&"jump"):
		return &"Jump"
	if player.can_dodge() and player.input.consume(&"dodge"):
		return &"Dodge"
	return &""

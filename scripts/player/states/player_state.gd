class_name PlayerState
extends Node
## Base class for the player's states. exit() must undo anything enter() switched on, because a hit
## can end any state at any moment.

var player: Player


func enter() -> void:
	pass


func exit() -> void:
	pass


## Returns the name of the next state, or an empty name to stay.
func physics_update(_delta: float) -> StringName:
	return &""


## Moves that can start from the ground, and that can cancel a recovery.
func check_evasion() -> StringName:
	if player.input.consume(&"jump"):
		return &"Jump"
	if player.can_dodge() and player.input.consume(&"dodge"):
		return &"Dodge"
	return &""


func check_ground_moves() -> StringName:
	var next: StringName = check_evasion()
	return next if next != &"" else player.combat.check_attacks()

class_name PlayerStateMachine
extends Node
## Runs one child PlayerState at a time. Each child's node name is its state name.

signal state_changed(previous: StringName, current: StringName)

@export var initial_state: PlayerState

var current: PlayerState


func start(player: Player) -> void:
	for state: PlayerState in get_children():
		state.player = player
	current = initial_state
	current.enter()


func physics_update(delta: float) -> void:
	var running: PlayerState = current
	var next: StringName = running.physics_update(delta)
	# A hit taken during the update may already have forced a different state.
	if next != &"" and current == running:
		change_to(next)


func is_in(state_name: StringName) -> bool:
	return current.name == state_name


func change_to(state_name: StringName) -> void:
	var next: PlayerState = get_node(NodePath(state_name)) as PlayerState
	var previous: StringName = current.name
	current.exit()
	current = next
	current.enter()
	state_changed.emit(previous, state_name)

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
	var next: StringName = current.physics_update(delta)
	if next != &"":
		change_to(next)


func change_to(state_name: StringName) -> void:
	var next: PlayerState = get_node(NodePath(state_name)) as PlayerState
	var previous: StringName = current.name
	current.exit()
	current = next
	current.enter()
	state_changed.emit(previous, state_name)

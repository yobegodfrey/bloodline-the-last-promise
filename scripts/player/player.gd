class_name Player
extends CharacterBody2D
## Mabullet's body on the fighting plane. States decide what he does; this script owns how he moves.
## Fighting lives in PlayerCombat.
##
## `position` is where his feet are: x along the street, y is depth. Jumping changes only `height`.

@export var movement: PlayerMovementData

var height: float = 0.0
var vertical_speed: float = 0.0
## 1 faces right, -1 faces left.
var facing: int = 1
var is_invulnerable: bool = false

var _dodge_cooldown: float = 0.0
var _nearby: Array[Interactable] = []

@onready var input: PlayerInput = $PlayerInput
@onready var state_machine: PlayerStateMachine = $StateMachine
@onready var visual: PlayerVisual = $Visual
@onready var combat: PlayerCombat = $Combat
@onready var _shadow: Node2D = $Shadow


func _ready() -> void:
	input.buffer_time = movement.buffer_time
	$InteractionArea.area_entered.connect(_on_area_entered)
	$InteractionArea.area_exited.connect(_on_area_exited)
	state_machine.start(self)


func _physics_process(delta: float) -> void:
	_dodge_cooldown = maxf(_dodge_cooldown - delta, 0.0)
	_apply_gravity(delta)
	combat.update(delta)
	state_machine.physics_update(delta)
	move_and_slide()
	visual.position.y = -height
	visual.scale.x = facing
	_shadow.scale = Vector2.ONE * remap(minf(height, 240.0), 0.0, 240.0, 1.0, 0.6)


func is_airborne() -> bool:
	return height > 0.0 or vertical_speed > 0.0


func launch(speed: float) -> void:
	vertical_speed = speed


## Accelerates toward `direction` at `speed`. `control` below 1 makes steering sluggish.
func move_on_plane(direction: Vector2, speed: float, delta: float, control: float = 1.0) -> void:
	var target: Vector2 = plane_velocity(direction, speed)
	var rate: float = movement.deceleration if direction.is_zero_approx() else movement.acceleration
	velocity = velocity.move_toward(target, rate * control * delta)


func plane_velocity(direction: Vector2, speed: float) -> Vector2:
	return direction * speed * Vector2(1.0, movement.depth_ratio)


func face_towards(direction_x: float) -> void:
	if absf(direction_x) > 0.1:
		facing = 1 if direction_x > 0.0 else -1


func can_dodge() -> bool:
	return _dodge_cooldown <= 0.0


func start_dodge_cooldown() -> void:
	_dodge_cooldown = movement.dodge_cooldown


func interact() -> void:
	if not _nearby.is_empty():
		_nearby.back().interact()


func respawn(at: Vector2) -> void:
	position = at
	velocity = Vector2.ZERO
	height = 0.0
	vertical_speed = 0.0
	input.clear()
	combat.reset()
	state_machine.change_to(&"Ground")


func _apply_gravity(delta: float) -> void:
	if not is_airborne():
		return
	vertical_speed -= movement.gravity * delta
	height += vertical_speed * delta
	if height <= 0.0:
		height = 0.0
		vertical_speed = 0.0


func _on_area_entered(area: Area2D) -> void:
	if area is Interactable:
		_nearby.append(area)
		_refresh_interactables()


func _on_area_exited(area: Area2D) -> void:
	if area is Interactable:
		_nearby.erase(area)
		area.set_highlighted(false)
		_refresh_interactables()


func _refresh_interactables() -> void:
	input.can_interact = not _nearby.is_empty()
	for item: Interactable in _nearby:
		item.set_highlighted(item == _nearby.back())

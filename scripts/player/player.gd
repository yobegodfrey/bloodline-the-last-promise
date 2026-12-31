class_name Player
extends CharacterBody2D
## Mabullet's body. States decide what he does; this script owns how he moves.
## Fighting lives in PlayerCombat.
##
## The game has one plane: `position.x` is where he stands and `height` how high his feet are. Ledges raise the floor.

@export var movement: PlayerMovementData

var height: float = 0.0
var vertical_speed: float = 0.0
## Height of whatever is under his feet: the ground or a ledge.
var floor_height: float = 0.0
## Something solid that stopped him in the last tick.
var wall: Ledge
## Air attacks lower it, so he hangs in the air while he strikes.
var gravity_scale: float = 1.0
## While climbing, the state moves him by itself.
var is_climbing: bool = false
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
	input.dodge_buffer = movement.dodge_buffer
	$InteractionArea.area_entered.connect(_on_area_entered)
	$InteractionArea.area_exited.connect(_on_area_exited)
	state_machine.start(self)


func _physics_process(delta: float) -> void:
	_dodge_cooldown = maxf(_dodge_cooldown - delta, 0.0)
	_apply_gravity(delta)
	gravity_scale = 1.0
	combat.update(delta)
	state_machine.physics_update(delta)
	var before: float = position.x
	velocity.y = 0.0
	move_and_slide()
	position.y = Ledge.PLANE_Y
	wall = null if is_climbing else Ledge.push_out(self, height, before)
	if wall != null:
		velocity.x = 0.0
	visual.position.y = -height
	visual.scale.x = facing
	_shadow.position.y = -floor_height
	_shadow.scale = Vector2.ONE * remap(minf(height - floor_height, 240.0), 0.0, 240.0, 1.0, 0.6)


func is_airborne() -> bool:
	return height > floor_height or vertical_speed > 0.0


func launch(speed: float) -> void:
	vertical_speed = speed


## Accelerates sideways toward `direction` at `speed`. `control` below 1 makes steering sluggish.
func move_on_plane(direction: Vector2, speed: float, delta: float, control: float = 1.0) -> void:
	var target: Vector2 = plane_velocity(direction, speed)
	var rate: float = movement.deceleration if direction.is_zero_approx() else movement.acceleration
	if target.x * velocity.x < 0.0:
		rate = movement.turn_acceleration
	velocity = velocity.move_toward(target, rate * control * delta)


func plane_velocity(direction: Vector2, speed: float) -> Vector2:
	return Vector2(direction.x * speed, 0.0)


func face_towards(direction_x: float) -> void:
	if absf(direction_x) > 0.1:
		facing = 1 if direction_x > 0.0 else -1


func can_dodge() -> bool:
	return _dodge_cooldown <= 0.0


## Too fast to be hit or seen for a moment, on the way to somebody he has sent flying.
func make_chase(seconds: float) -> void:
	combat.make_safe(seconds)
	visual.blur(seconds + 0.05)


func start_dodge_cooldown() -> void:
	_dodge_cooldown = movement.dodge_cooldown


func interact() -> void:
	if not _nearby.is_empty():
		_get_nearest_item().interact()


func respawn(at: Vector2) -> void:
	position = Vector2(at.x, Ledge.PLANE_Y)
	velocity = Vector2.ZERO
	height = 0.0
	floor_height = 0.0
	vertical_speed = 0.0
	is_climbing = false
	input.clear()
	combat.reset()
	state_machine.change_to(&"Ground")


func _apply_gravity(delta: float) -> void:
	if is_climbing:
		return
	# Asked before moving, so no fall is too fast for a thin platform.
	floor_height = Ledge.find_floor(position.x, height)
	if not is_airborne():
		height = floor_height
		return
	vertical_speed -= movement.gravity * gravity_scale * delta
	height += vertical_speed * delta
	if height <= floor_height and vertical_speed <= 0.0:
		height = floor_height
		vertical_speed = 0.0


## Lets go of a platform that is not solid. Returns false on firm ground.
func drop_down() -> bool:
	if floor_height <= 0.0 or is_airborne():
		return false
	for ledge: Ledge in get_tree().get_nodes_in_group(Ledge.GROUP):
		if ledge.is_solid and is_equal_approx(ledge.height, floor_height) and ledge.covers(position.x, Ledge.TOE):
			return false
	height -= Ledge.STEP + 4.0
	floor_height = Ledge.find_floor(position.x, height)
	vertical_speed = -120.0
	return true


func _on_area_entered(area: Area2D) -> void:
	if area is Interactable:
		_nearby.append(area)
		_refresh_interactables()


func _on_area_exited(area: Area2D) -> void:
	if area is Interactable:
		_nearby.erase(area)
		area.set_highlighted(false)
		_refresh_interactables()


## Things that belong to the story come before things to throw.
func _get_nearest_item() -> Interactable:
	for i: int in range(_nearby.size() - 1, -1, -1):
		if not _nearby[i].get_parent() is Throwable:
			return _nearby[i]
	return _nearby.back()


func _refresh_interactables() -> void:
	input.can_interact = not _nearby.is_empty()
	for item: Interactable in _nearby:
		item.set_highlighted(item == _get_nearest_item())

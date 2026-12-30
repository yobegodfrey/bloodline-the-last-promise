class_name PlayerMovementData
extends Resource
## Movement tuning. Distances are pixels on the 1920x1080 canvas, times are seconds.

@export_group("Ground")
## The only speed at which he moves about.
@export var run_speed: float = 660.0
## While his hands are busy with a load, a magazine or a drawn gun.
@export var busy_speed: float = 380.0
## Depth movement is slower than sideways movement, which sells the perspective.
@export_range(0.1, 1.0) var depth_ratio: float = 0.6
@export var acceleration: float = 5600.0
@export var deceleration: float = 6000.0
## Used while he is still sliding the other way, so turning round never feels like steering a boat.
@export var turn_acceleration: float = 9000.0

@export_group("Jump")
@export var jump_velocity: float = 1080.0
@export var gravity: float = 3000.0
@export_range(0.0, 1.0) var air_control: float = 0.45
@export var land_time: float = 0.09

@export_group("Dodge")
@export var dodge_speed: float = 980.0
@export var dodge_time: float = 0.44
## The duck before the turn, and the turn itself. What is left of the time is spent getting up.
@export var dodge_tuck_time: float = 0.07
@export var dodge_turn_time: float = 0.25
@export var dodge_cooldown: float = 0.25
## Start and end of the invulnerable part of a dodge. It covers the whole turn.
@export var dodge_safe_window: Vector2 = Vector2(0.03, 0.32)

@export_group("Input")
@export var buffer_time: float = 0.15
## A roll may be asked for a little earlier than other moves, because lives depend on it.
@export var dodge_buffer: float = 0.24

class_name PlayerMovementData
extends Resource
## Movement tuning. Distances are pixels on the 1920x1080 canvas, times are seconds.

@export_group("Ground")
@export var walk_speed: float = 380.0
@export var run_speed: float = 660.0
## Depth movement is slower than sideways movement, which sells the perspective.
@export_range(0.1, 1.0) var depth_ratio: float = 0.6
@export var acceleration: float = 4200.0
@export var deceleration: float = 5200.0

@export_group("Jump")
@export var jump_velocity: float = 1080.0
@export var gravity: float = 3000.0
@export_range(0.0, 1.0) var air_control: float = 0.45
@export var land_time: float = 0.09

@export_group("Dodge")
@export var dodge_speed: float = 1050.0
@export var dodge_time: float = 0.34
@export var dodge_cooldown: float = 0.25
## Start and end of the invulnerable part of a dodge. Used by combat from step 5.
@export var dodge_safe_window: Vector2 = Vector2(0.03, 0.24)

@export_group("Input")
@export var buffer_time: float = 0.15

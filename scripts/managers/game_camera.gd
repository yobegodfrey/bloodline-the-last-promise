class_name GameCamera
extends Camera2D
## Follows the player sideways, looks slightly ahead and never shows beyond the stage.

const CANVAS_HEIGHT: float = 1080.0
const SHAKE_PIXELS: float = 34.0
const SHAKE_DECAY: float = 2.6

@export var target: Player
@export var look_ahead: float = 180.0
@export var follow_speed: float = 7.0

## Left and right edge the view may show. Encounters can narrow this to lock the screen.
var bounds: Vector2 = Vector2(0.0, 1920.0)

var _shake: float = 0.0


func _ready() -> void:
	snap()


func _physics_process(delta: float) -> void:
	position.x = lerpf(position.x, _desired_x(), 1.0 - exp(-follow_speed * delta))
	_apply_bounds()
	_shake = maxf(_shake - delta * SHAKE_DECAY, 0.0)
	var strength: float = _shake * _shake * SHAKE_PIXELS * SettingsManager.get_value(&"camera_shake")
	offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength


## Strength runs from 0 to 1. Shakes do not add up, so a crowd cannot make the view unreadable.
func shake(strength: float) -> void:
	_shake = maxf(_shake, clampf(strength, 0.0, 1.0))


func snap() -> void:
	position.x = target.position.x
	_apply_bounds()


func _desired_x() -> float:
	var speed_ratio: float = target.velocity.x / target.movement.run_speed
	return target.position.x + look_ahead * clampf(speed_ratio, -1.0, 1.0)


func _apply_bounds() -> void:
	var view: Vector2 = get_viewport_rect().size
	var half: float = view.x * 0.5
	if bounds.y - bounds.x <= view.x:
		position.x = (bounds.x + bounds.y) * 0.5
	else:
		position.x = clampf(position.x, bounds.x + half, bounds.y - half)
	# Taller screens, such as tablets, gain sky instead of empty space under the street.
	position.y = CANVAS_HEIGHT - view.y * 0.5

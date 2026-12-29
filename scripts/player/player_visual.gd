class_name PlayerVisual
extends Node2D
## PLACEHOLDER. Draws a simple jointed figure so states can be told apart before final art exists.
## Final sprites replace this node and keep the same play() call.

const SKIN: Color = Color(0.36, 0.22, 0.15)
const VEST: Color = Color(0.13, 0.14, 0.17)
const TROUSERS: Color = Color(0.27, 0.27, 0.3)
const BRACELET: Color = Color(0.85, 0.15, 0.15)

var animation: StringName = &"idle"

var _time: float = 0.0
var _duration: float = 1.0


## Starts an animation. Asking for the one already playing does nothing.
func play(anim: StringName, duration: float = 1.0) -> void:
	if anim == animation:
		return
	animation = anim
	_duration = duration
	_time = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var swing: float = 0.0
	var crouch: float = 0.0
	var lean: float = 0.0
	var arm_lift: float = 0.0
	match animation:
		&"idle":
			crouch = 3.0 + sin(_time * 3.0) * 3.0
		&"walk":
			swing = sin(_time * 10.0) * 0.45
			lean = 0.05
		&"run":
			swing = sin(_time * 16.0) * 0.85
			lean = 0.2
		&"jump":
			swing = 0.5
			arm_lift = 1.6
		&"fall":
			swing = 0.25
			arm_lift = 2.2
		&"land":
			crouch = 34.0
		&"dodge":
			crouch = 50.0
			swing = 0.9
			var angle: float = TAU * clampf(_time / _duration, 0.0, 1.0)
			var pivot: Vector2 = Vector2(0.0, -70.0)
			draw_set_transform(pivot - pivot.rotated(angle), angle)
	var hip: Vector2 = Vector2(0.0, -104.0 + crouch)
	var neck: Vector2 = hip + Vector2(0.0, -88.0).rotated(lean)
	_draw_limb(hip, -swing, 50.0 - crouch * 0.4, TROUSERS.darkened(0.25), 24.0)
	_draw_limb(neck + Vector2(0, 14), swing + arm_lift * 0.8, 38.0, SKIN.darkened(0.25), 17.0)
	draw_line(hip, neck, VEST, 50.0)
	_draw_limb(hip, swing, 50.0 - crouch * 0.4, TROUSERS, 26.0)
	var hand: Vector2 = _draw_limb(neck + Vector2(0, 14), -swing - arm_lift, 38.0, SKIN, 19.0)
	draw_circle(hand, 8.0, BRACELET)
	draw_circle(neck + Vector2(4.0, -26.0), 25.0, SKIN)
	# A nose makes the facing direction obvious.
	draw_circle(neck + Vector2(28.0, -24.0), 6.0, SKIN)


## Draws a two-part limb hanging from `from` and returns where it ends.
func _draw_limb(from: Vector2, angle: float, length: float, color: Color, width: float) -> Vector2:
	var joint: Vector2 = from + Vector2(0.0, length).rotated(-angle)
	var end: Vector2 = joint + Vector2(0.0, length).rotated(-angle * 0.5)
	draw_line(from, joint, color, width)
	draw_circle(joint, width * 0.5, color)
	draw_line(joint, end, color, width * 0.85)
	return end

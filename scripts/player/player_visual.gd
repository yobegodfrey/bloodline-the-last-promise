class_name PlayerVisual
extends Node2D
## PLACEHOLDER. Draws a jointed figure so moves can be told apart before final art exists.
## Final sprites replace this node and keep the same play() call.

const SKIN: Color = Color(0.36, 0.22, 0.15)
const VEST: Color = Color(0.13, 0.14, 0.17)
const TROUSERS: Color = Color(0.27, 0.27, 0.3)
const BRACELET: Color = Color(0.85, 0.15, 0.15)
const FURY_GLOW: Color = Color(0.45, 0.85, 1.0)

## Weapon angle at the start and end of each swing. 0 points forward, negative points up.
const SWINGS: Dictionary = {
	&"slash_a": Vector2(-2.2, 0.9), &"slash_b": Vector2(1.1, -1.6), &"slash_up": Vector2(1.4, -2.0),
	&"overhead": Vector2(-2.9, 1.0), &"thrust": Vector2(-0.1, 0.0), &"stab_a": Vector2(0.15, 0.0),
	&"stab_b": Vector2(-0.35, -0.1), &"spin": Vector2(-1.5, 11.0), &"fury": Vector2(-1.5, 36.0),
}
const WEAPON_LENGTHS: Dictionary = {&"katana": 130.0, &"axe": 100.0, &"knives": 46.0}

var animation: StringName = &"idle"
## Set by the owner whenever the loadout changes.
var melee: MeleeWeaponData
var ranged: RangedWeaponData

var _time: float = 0.0
var _duration: float = 1.0


## Starts an animation. Asking for the one already playing does nothing unless `restart` is set.
func play(anim: StringName, duration: float = 1.0, restart: bool = false) -> void:
	if anim == animation and not restart:
		return
	animation = anim
	_duration = maxf(duration, 0.01)
	_time = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var progress: float = clampf(_time / _duration, 0.0, 1.0)
	var swing: float = 0.0
	var crouch: float = 0.0
	var lean: float = 0.0
	var arm: float = NAN
	match animation:
		&"idle":
			crouch = 3.0 + sin(_time * 3.0) * 3.0
		&"walk":
			swing = sin(_time * 10.0) * 0.45
			lean = 0.05
		&"run":
			swing = sin(_time * 16.0) * 0.85
			lean = 0.2
		&"jump", &"fall":
			swing = 0.5
		&"land", &"recover":
			crouch = 34.0
		&"dodge":
			crouch = 50.0
			swing = 0.9
			var angle: float = TAU * progress
			var pivot: Vector2 = Vector2(0.0, -70.0)
			draw_set_transform(pivot - pivot.rotated(angle), angle)
		&"aim", &"reload":
			arm = 0.0 if animation == &"aim" else 0.7 + sin(_time * 14.0) * 0.25
		&"shoot":
			arm = -0.25 * (1.0 - progress)
		&"parry":
			arm = -1.1
			lean = -0.12
		&"hurt":
			lean = -0.4 * (1.0 - progress)
			swing = -0.3
		&"knockdown", &"dead":
			draw_set_transform(Vector2(0.0, -24.0 * progress), -PI * 0.5 * progress)
		&"victory":
			arm = -1.5
	if SWINGS.has(animation):
		var arc: Vector2 = SWINGS[animation]
		arm = lerpf(arc.x, arc.y, ease(progress, 0.35))
		lean = 0.15
		swing = 0.35
	_draw_body(swing, crouch, lean, arm)


func _draw_body(swing: float, crouch: float, lean: float, arm: float) -> void:
	var hip: Vector2 = Vector2(0.0, -104.0 + crouch)
	var neck: Vector2 = hip + Vector2(0.0, -88.0).rotated(lean)
	var shoulder: Vector2 = neck + Vector2(0.0, 14.0)
	if animation == &"fury":
		draw_circle(hip, 110.0 + sin(_time * 30.0) * 12.0, Color(FURY_GLOW, 0.25))
	_draw_limb(hip, -swing, 50.0 - crouch * 0.4, TROUSERS.darkened(0.25), 24.0)
	_draw_limb(shoulder, swing, 38.0, SKIN.darkened(0.25), 17.0)
	draw_line(hip, neck, VEST, 50.0)
	_draw_limb(hip, swing, 50.0 - crouch * 0.4, TROUSERS, 26.0)
	var hand: Vector2
	if is_nan(arm):
		hand = _draw_limb(shoulder, -swing, 38.0, SKIN, 19.0)
	else:
		hand = shoulder + Vector2(72.0, 0.0).rotated(arm)
		draw_line(shoulder, hand, SKIN, 19.0)
		_draw_weapon(hand, arm)
	draw_circle(hand, 8.0, BRACELET)
	draw_circle(neck + Vector2(4.0, -26.0), 25.0, SKIN)
	# A nose makes the facing direction obvious.
	draw_circle(neck + Vector2(28.0, -24.0), 6.0, SKIN)


func _draw_weapon(hand: Vector2, angle: float) -> void:
	if animation in [&"aim", &"shoot", &"reload"]:
		if ranged != null:
			var length: float = 34.0 if ranged.id == &"pistol" else 84.0
			draw_line(hand, hand + Vector2(length, 0.0).rotated(angle), ranged.color, 14.0)
		return
	if melee == null:
		return
	var tip: Vector2 = hand + Vector2(WEAPON_LENGTHS.get(melee.id, 80.0), 0.0).rotated(angle)
	draw_line(hand, tip, melee.color, 9.0)
	if melee.id == &"axe":
		draw_circle(tip, 26.0, melee.color)


## Draws a two-part limb hanging from `from` and returns where it ends.
func _draw_limb(from: Vector2, angle: float, length: float, color: Color, width: float) -> Vector2:
	var joint: Vector2 = from + Vector2(0.0, length).rotated(-angle)
	var end: Vector2 = joint + Vector2(0.0, length).rotated(-angle * 0.5)
	draw_line(from, joint, color, width)
	draw_circle(joint, width * 0.5, color)
	draw_line(joint, end, color, width * 0.85)
	return end

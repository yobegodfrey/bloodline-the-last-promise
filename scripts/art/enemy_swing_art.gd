class_name EnemySwingArt
extends RefCounted
## How enemies move when they strike. Each style has the pose of the warning, of the blow, and of the moment after it, so
## the blows of a string can be told apart before they land.

const STYLES: Dictionary = {
	# Fists.
	&"jab": [
		{"lean": -0.08, "arm_f": 0.5, "elbow_f": 2.2, "arm_b": 0.8, "elbow_b": 1.9, "leg_f": 0.5, "knee_f": 0.4, "leg_b": -0.4, "drop": 10.0, "weapon": -0.4},
		{"lean": 0.28, "arm_f": 1.55, "elbow_f": 0.0, "arm_b": 0.5, "elbow_b": 2.1, "leg_f": 0.8, "knee_f": 0.6, "leg_b": -0.6, "drop": 12.0, "weapon": 0.0},
	],
	&"cross": [
		{"lean": -0.2, "arm_b": -0.7, "elbow_b": 1.9, "arm_f": 1.1, "elbow_f": 1.5, "leg_f": 0.4, "leg_b": -0.6, "knee_b": 0.4, "drop": 14.0, "head": 0.15},
		{"lean": 0.42, "arm_b": 1.62, "elbow_b": 0.0, "arm_f": 0.3, "elbow_f": 2.0, "leg_f": 0.95, "knee_f": 0.9, "leg_b": -0.8, "drop": 16.0},
	],
	&"hook": [
		{"lean": -0.3, "arm_f": -0.9, "elbow_f": 1.4, "arm_b": 0.9, "elbow_b": 1.7, "leg_f": 0.5, "leg_b": -0.5, "drop": 16.0, "head": 0.2, "weapon": -1.5},
		{"lean": 0.3, "arm_f": 1.75, "elbow_f": 0.9, "arm_b": -0.3, "elbow_b": 1.4, "leg_f": 0.7, "knee_f": 0.8, "leg_b": -0.8, "drop": 14.0, "weapon": 0.6},
	],
	&"uppercut": [
		{"lean": 0.45, "arm_f": -0.4, "elbow_f": 1.6, "arm_b": 0.9, "elbow_b": 1.8, "leg_f": 1.0, "knee_f": 1.5, "leg_b": -0.2, "knee_b": 1.1, "drop": 42.0, "head": -0.3, "weapon": 1.0},
		{"lean": -0.22, "arm_f": 2.7, "elbow_f": 0.3, "arm_b": -0.3, "elbow_b": 1.2, "leg_f": 0.3, "knee_f": 0.1, "leg_b": -0.35, "drop": -10.0, "head": -0.4, "weapon": -0.6},
	],
	&"elbow": [
		{"lean": -0.25, "arm_f": 0.2, "elbow_f": 2.5, "arm_b": 0.6, "elbow_b": 1.6, "leg_f": 0.3, "leg_b": -0.6, "drop": 10.0},
		{"lean": 0.5, "arm_f": 1.9, "elbow_f": 2.5, "arm_b": -0.2, "elbow_b": 1.6, "leg_f": 1.0, "knee_f": 1.0, "leg_b": -0.7, "drop": 18.0},
	],
	&"headbutt": [
		{"lean": -0.55, "head": -0.5, "arm_f": 0.9, "elbow_f": 1.3, "arm_b": 0.8, "elbow_b": 1.3, "leg_f": 0.3, "leg_b": -0.6, "drop": 8.0},
		{"lean": 0.85, "head": 0.5, "arm_f": -0.5, "elbow_f": 0.8, "arm_b": -0.6, "elbow_b": 0.8, "leg_f": 1.0, "knee_f": 1.1, "leg_b": -0.7, "drop": 20.0},
	],
	# Legs.
	&"kick": [
		{"lean": -0.12, "leg_f": 1.5, "knee_f": 2.0, "leg_b": -0.1, "knee_b": 0.3, "arm_f": 0.9, "elbow_f": 1.4, "arm_b": 0.7, "elbow_b": 1.4},
		{"lean": -0.5, "head": 0.3, "leg_f": 1.62, "knee_f": 0.0, "leg_b": -0.12, "knee_b": 0.15, "arm_f": -0.5, "elbow_f": 1.0, "arm_b": 0.9, "elbow_b": 1.0},
	],
	&"high_kick": [
		{"lean": 0.12, "leg_f": 0.3, "knee_f": 0.3, "leg_b": -0.9, "knee_b": 1.4, "arm_f": 1.2, "elbow_f": 1.3, "arm_b": -0.6, "elbow_b": 1.0, "drop": 12.0},
		{"lean": -0.75, "head": 0.4, "leg_b": 2.15, "knee_b": 0.0, "leg_f": -0.1, "knee_f": 0.2, "arm_f": -0.7, "elbow_f": 0.6, "arm_b": 1.3, "elbow_b": 0.7, "drop": 4.0},
	],
	&"sweep": [
		{"lean": 0.3, "drop": 58.0, "leg_f": 1.7, "knee_f": 2.3, "leg_b": -0.2, "knee_b": 1.8, "arm_f": 0.3, "elbow_f": 0.4, "arm_b": -0.4, "elbow_b": 0.3, "weapon": 1.6},
		{"lean": -0.35, "drop": 62.0, "leg_f": 1.5, "knee_f": 0.0, "leg_b": 0.4, "knee_b": 2.3, "arm_f": -0.5, "elbow_f": 0.2, "arm_b": -0.7, "elbow_b": 0.2, "weapon": 2.0},
	],
	&"knee": [
		{"lean": 0.15, "leg_b": -0.7, "knee_b": 0.9, "leg_f": 0.3, "arm_f": 1.5, "elbow_f": 0.5, "arm_b": 1.4, "elbow_b": 0.5, "drop": 12.0},
		{"lean": 0.25, "leg_b": 1.75, "knee_b": 2.3, "leg_f": -0.1, "arm_f": 0.6, "elbow_f": 1.1, "arm_b": 0.5, "elbow_b": 1.1, "drop": -6.0},
	],
	# Turns once in the air. The figure's root is moved by EnemyVisual.
	&"flip_kick": [
		{"lean": 0.55, "drop": 50.0, "leg_f": 1.2, "knee_f": 1.9, "leg_b": 0.1, "knee_b": 1.6, "arm_f": -0.8, "elbow_f": 0.4, "arm_b": -0.9, "elbow_b": 0.4},
		{"lean": -0.2, "leg_f": 1.9, "knee_f": 0.1, "leg_b": 0.9, "knee_b": 0.9, "arm_f": 1.9, "elbow_f": 0.4, "arm_b": 2.2, "elbow_b": 0.4, "drop": -26.0},
	],
	# Rolls into him along the ground. The turn itself comes from RollArt.
	&"roll": [RollArt.CROUCH, RollArt.BALL],
	# Blades and clubs.
	&"slash_down": [
		{"lean": -0.28, "arm_f": 2.7, "elbow_f": 0.8, "arm_b": 0.8, "elbow_b": 1.0, "leg_f": 0.4, "leg_b": -0.6, "knee_b": 0.5, "weapon": -1.9, "drop": 8.0},
		{"lean": 0.42, "arm_f": 0.95, "elbow_f": 0.1, "arm_b": -0.5, "elbow_b": 0.7, "leg_f": 0.9, "knee_f": 0.8, "leg_b": -0.7, "weapon": 0.75, "drop": 16.0},
	],
	&"slash_up": [
		{"lean": 0.42, "arm_f": -0.3, "elbow_f": 0.4, "arm_b": 0.9, "elbow_b": 1.2, "leg_f": 0.9, "knee_f": 1.2, "leg_b": -0.4, "knee_b": 0.7, "weapon": 2.1, "drop": 30.0},
		{"lean": -0.2, "arm_f": 2.35, "elbow_f": 0.1, "arm_b": -0.4, "elbow_b": 0.8, "leg_f": 0.5, "knee_f": 0.3, "leg_b": -0.6, "weapon": -0.75, "drop": 2.0},
	],
	&"thrust": [
		{"lean": -0.15, "arm_f": -0.7, "elbow_f": 2.0, "arm_b": 1.3, "elbow_b": 0.5, "leg_f": 0.5, "knee_f": 0.7, "leg_b": -0.5, "knee_b": 0.6, "weapon": 0.0, "drop": 22.0},
		{"lean": 0.55, "arm_f": 1.55, "elbow_f": 0.0, "arm_b": -0.9, "elbow_b": 0.3, "leg_f": 1.15, "knee_f": 1.1, "leg_b": -0.95, "knee_b": 0.1, "weapon": 0.0, "drop": 32.0},
	],
	&"spin": [
		{"lean": 0.2, "arm_f": -1.3, "elbow_f": 0.5, "arm_b": -0.9, "elbow_b": 0.7, "leg_f": 0.7, "knee_f": 1.0, "leg_b": -0.4, "knee_b": 0.8, "weapon": -2.7, "drop": 28.0},
		{"lean": 0.1, "arm_f": 1.6, "elbow_f": 0.0, "arm_b": -1.6, "elbow_b": 0.0, "leg_f": 0.6, "knee_f": 0.4, "leg_b": -0.6, "knee_b": 0.4, "weapon": 0.0, "drop": 14.0},
	],
	&"overhead": [
		{"lean": -0.38, "arm_f": 3.0, "elbow_f": 0.5, "arm_b": 2.9, "elbow_b": 0.6, "leg_f": 0.5, "leg_b": -0.6, "weapon": -1.6, "drop": 4.0, "head": -0.2},
		{"lean": 0.8, "arm_f": 0.8, "elbow_f": 0.0, "arm_b": 0.7, "elbow_b": 0.0, "leg_f": 1.0, "knee_f": 1.4, "leg_b": -0.7, "weapon": 0.9, "drop": 34.0},
	],
	&"side_swing": [
		{"lean": -0.32, "arm_f": -1.2, "elbow_f": 0.4, "arm_b": -0.4, "elbow_b": 0.9, "leg_f": 0.4, "leg_b": -0.7, "knee_b": 0.5, "weapon": -2.9, "drop": 12.0},
		{"lean": 0.4, "arm_f": 1.75, "elbow_f": 0.0, "arm_b": 1.2, "elbow_b": 0.5, "leg_f": 0.9, "knee_f": 0.9, "leg_b": -0.8, "weapon": 0.3, "drop": 20.0},
	],
	&"backhand": [
		{"lean": 0.3, "arm_f": 0.9, "elbow_f": 2.3, "arm_b": 0.5, "elbow_b": 1.2, "leg_f": 0.5, "leg_b": -0.4, "weapon": -2.4, "drop": 12.0, "head": -0.5},
		{"lean": -0.15, "arm_f": 1.75, "elbow_f": 0.0, "arm_b": -0.8, "elbow_b": 0.8, "leg_f": 0.7, "knee_f": 0.5, "leg_b": -0.7, "weapon": 0.1, "drop": 12.0},
	],
	&"shield_bash": [
		{"lean": -0.2, "arm_b": 0.3, "elbow_b": 2.0, "arm_f": -0.4, "elbow_f": 1.3, "leg_f": 0.4, "leg_b": -0.6, "knee_b": 0.5, "drop": 18.0},
		{"lean": 0.5, "arm_b": 1.55, "elbow_b": 0.1, "arm_f": -0.6, "elbow_f": 1.0, "leg_f": 1.1, "knee_f": 1.1, "leg_b": -0.8, "drop": 22.0},
	],
}
## Used when a move names no style: light blows and heavy ones, by what is in the hand.
const WITH_BLADE: Array[StringName] = [&"slash_down", &"overhead"]
const WITH_FISTS: Array[StringName] = [&"jab", &"kick"]


static func get_style(move: EnemyMove, weapon: StringName) -> StringName:
	if STYLES.has(move.style):
		return move.style
	if weapon == &"" or weapon == &"charge" or WeaponGrip.is_gun(weapon):
		return WITH_FISTS[int(move.attack.knocks_down)]
	return WITH_BLADE[int(move.attack.kind == HitData.Kind.HEAVY)]


static func get_windup(style: StringName) -> Dictionary:
	return STYLES[style][0]


static func get_strike(style: StringName) -> Dictionary:
	return STYLES[style][1]

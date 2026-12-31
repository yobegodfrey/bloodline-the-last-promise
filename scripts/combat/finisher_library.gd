class_name FinisherLibrary
extends RefCounted
## The choreography of every weapon's finisher, for both people in it. Times are shares of the whole.
##
## player: [time, distance from the enemy along his facing, pose changes]
## enemy: [time, height, pose changes]
## beats: [time, sound, shake]. The last one kills; the others only hurt to look at.
## cuts: what the last blow may take off, see Dismemberment.

const KNEEL: Dictionary = {"drop": 52.0, "leg_f": 1.5, "knee_f": 2.0, "leg_b": 0.2, "knee_b": 1.9, "arm_f": 0.2, "elbow_f": 0.2, "arm_b": 0.0, "elbow_b": 0.2, "weapon": 1.4}
const DAZED: Dictionary = {"lean": -0.18, "head": -0.3, "arm_f": 0.5, "elbow_f": 0.9, "arm_b": -0.3, "elbow_b": 0.6, "weapon": 1.6}

## Weapons with more than one. They take turns.
const VARIANTS: Dictionary = {&"katana": [&"katana", &"katana_cross"], &"axe": [&"axe", &"axe_fell"]}

const MOVES: Dictionary = {
	# One pass, a held breath, and then the cut opens.
	&"katana": {
		"seconds": 1.2, "beats": [[0.3, &"finish_katana", 0.35], [0.72, &"finish_cut", 0.6]], "kick": 90.0, "cuts": [&"head"],
		"player": [
			[0.0, -130.0, {"drop": 36.0, "lean": 0.55, "leg_f": 1.1, "knee_f": 1.35, "leg_b": -0.9, "arm_f": -0.6, "elbow_f": 0.3, "arm_b": 0.3, "weapon": 2.5}],
			[0.24, -140.0, {"drop": 42.0, "lean": 0.62, "leg_f": 1.15, "knee_f": 1.5, "leg_b": -0.95, "arm_f": -0.8, "elbow_f": 0.3, "arm_b": 0.4, "weapon": 2.6}],
			[0.33, 125.0, {"drop": 40.0, "lean": 0.6, "leg_f": 1.25, "knee_f": 1.35, "leg_b": -1.05, "arm_f": 1.65, "elbow_f": 0.0, "arm_b": -0.7, "weapon": -0.1}],
			[0.55, 135.0, {"drop": 26.0, "lean": 0.3, "leg_f": 1.0, "knee_f": 1.1, "leg_b": -0.8, "arm_f": 1.2, "elbow_f": 0.2, "arm_b": -0.4, "weapon": 0.4}],
			[0.74, 135.0, {"drop": 3.0, "lean": -0.02, "head": 0.18, "leg_f": 0.2, "knee_f": 0.05, "leg_b": -0.25, "arm_f": 0.1, "elbow_f": 0.25, "arm_b": 0.2, "elbow_b": 1.6, "weapon": 1.9}],
			[1.0, 135.0, {"drop": 5.0, "arm_f": 0.4, "elbow_f": 0.8, "weapon": 1.1}],
		],
		"enemy": [[0.0, 0.0, DAZED], [0.31, 0.0, {"lean": -0.1, "head": -0.1, "arm_f": 0.9, "elbow_f": 0.4}], [0.4, 0.0, {"lean": 0.1, "head": 0.35, "arm_f": 0.1, "elbow_f": 0.1, "arm_b": 0.05, "elbow_b": 0.1}], [0.72, 0.0, KNEEL], [1.0, 0.0, KNEEL]],
	},
	# A boot to the knee, then all his weight behind one blow.
	&"axe": {
		"seconds": 1.3, "beats": [[0.13, &"impact", 0.25], [0.58, &"finish_axe", 1.0]], "kick": 60.0, "cuts": [&"arm", &"head"],
		"player": [
			[0.0, -105.0, {"lean": -0.2, "leg_f": 1.3, "knee_f": 1.7, "arm_f": 0.8, "elbow_f": 1.4, "weapon": -1.6}],
			[0.13, -100.0, {"lean": -0.5, "head": 0.3, "leg_f": 1.35, "knee_f": 0.0, "leg_b": -0.1, "knee_b": 0.2, "arm_f": 0.6, "elbow_f": 1.6, "weapon": -1.8}],
			[0.3, -92.0, {"lean": -0.35, "drop": -4.0, "leg_f": 0.3, "leg_b": -0.4, "arm_f": 3.2, "elbow_f": 0.25, "arm_b": 3.0, "elbow_b": 0.3, "weapon": -2.7}],
			[0.5, -92.0, {"lean": -0.42, "drop": -6.0, "leg_f": 0.35, "leg_b": -0.45, "arm_f": 3.35, "elbow_f": 0.3, "arm_b": 3.15, "elbow_b": 0.35, "weapon": -2.9}],
			[0.58, -84.0, {"lean": 0.85, "head": -0.2, "drop": 42.0, "leg_f": 1.1, "knee_f": 1.5, "leg_b": -0.75, "knee_b": 0.4, "arm_f": 0.75, "elbow_f": 0.0, "arm_b": 0.85, "elbow_b": 0.0, "weapon": 0.75}],
			[0.76, -84.0, {"lean": 0.8, "head": -0.2, "drop": 42.0, "leg_f": 1.1, "knee_f": 1.5, "leg_b": -0.75, "knee_b": 0.4, "arm_f": 0.75, "elbow_f": 0.0, "arm_b": 0.85, "elbow_b": 0.0, "weapon": 0.8}],
			[0.88, -98.0, {"lean": -0.25, "drop": 8.0, "leg_f": 1.1, "knee_f": 1.2, "arm_f": 0.6, "elbow_f": 1.1, "arm_b": 0.5, "elbow_b": 1.0, "weapon": 0.2}],
			[1.0, -104.0, {"arm_f": 0.75, "elbow_f": 2.0, "weapon": -2.3}],
		],
		"enemy": [[0.0, 0.0, DAZED], [0.14, 0.0, {"lean": 0.3, "drop": 26.0, "leg_f": 0.9, "knee_f": 1.6}], [0.24, 0.0, KNEEL], [0.54, 0.0, KNEEL], [0.6, 0.0, {"drop": 62.0, "lean": 1.0, "head": 0.9, "leg_f": 1.5, "knee_f": 2.2, "leg_b": 0.2, "knee_b": 2.0, "arm_f": -0.5, "arm_b": -0.7}], [1.0, 0.0, {"drop": 62.0, "lean": 1.0, "head": 0.9, "leg_f": 1.5, "knee_f": 2.2}]],
	},
	# The first cut opens his guard on the way up. The second goes straight through, and he walks past.
	&"katana_cross": {
		"seconds": 1.15, "beats": [[0.2, &"hit_katana", 0.25], [0.5, &"finish_cross", 0.6]], "kick": 60.0, "cuts": [&"waist"],
		"player": [
			[0.0, -118.0, {"drop": 40.0, "lean": 0.5, "leg_f": 1.1, "knee_f": 1.6, "leg_b": -0.7, "arm_f": -0.5, "elbow_f": 0.2, "arm_b": 0.4, "weapon": 2.0}],
			[0.14, -112.0, {"drop": 44.0, "lean": 0.55, "leg_f": 1.1, "knee_f": 1.7, "leg_b": -0.7, "arm_f": -0.4, "elbow_f": 0.1, "arm_b": 0.4, "weapon": 1.9}],
			[0.22, -100.0, {"drop": -2.0, "lean": -0.2, "leg_f": 0.4, "leg_b": -0.45, "arm_f": 2.7, "elbow_f": 0.1, "arm_b": 2.2, "elbow_b": 0.6, "weapon": -1.4}],
			[0.42, -108.0, {"drop": 24.0, "lean": -0.12, "leg_f": 0.8, "knee_f": 1.0, "leg_b": -0.7, "arm_f": -0.9, "elbow_f": 0.5, "arm_b": 0.5, "elbow_b": 1.4, "weapon": 3.0}],
			[0.5, -20.0, {"drop": 36.0, "lean": 0.42, "leg_f": 1.2, "knee_f": 1.4, "leg_b": -0.95, "arm_f": 1.55, "elbow_f": 0.0, "arm_b": -0.5, "weapon": 0.0}],
			[0.56, 105.0, {"drop": 36.0, "lean": 0.5, "leg_f": 1.25, "knee_f": 1.4, "leg_b": -1.0, "arm_f": 2.1, "elbow_f": 0.1, "arm_b": -0.8, "weapon": -0.5}],
			[0.78, 128.0, {"drop": 30.0, "lean": 0.3, "leg_f": 1.1, "knee_f": 1.2, "leg_b": -0.9, "arm_f": 2.0, "elbow_f": 0.1, "arm_b": -0.6, "weapon": -0.4}],
			[1.0, 132.0, {"drop": 6.0, "arm_f": 0.4, "elbow_f": 0.8, "weapon": 1.1}],
		],
		"enemy": [[0.0, 0.0, DAZED], [0.18, 0.0, DAZED], [0.25, 0.0, {"lean": -0.35, "head": -0.5, "arm_f": 2.4, "elbow_f": 0.4, "arm_b": 2.0, "elbow_b": 0.5, "leg_f": 0.4, "leg_b": -0.4}], [0.5, 0.0, {"lean": -0.15, "head": -0.2, "arm_f": 1.6, "elbow_f": 0.5, "arm_b": 1.3, "elbow_b": 0.6, "leg_f": 0.35, "leg_b": -0.35}], [1.0, 0.0, KNEEL]],
	},
	# Doubled over by the haft, then felled like a tree, from the side and with everything he has.
	&"axe_fell": {
		"seconds": 1.35, "beats": [[0.18, &"impact", 0.35], [0.56, &"finish_fell", 1.0]], "kick": 120.0, "cuts": [&"head", &"waist"],
		"player": [
			[0.0, -104.0, {"lean": 0.0, "arm_f": 0.6, "elbow_f": 1.9, "arm_b": 0.5, "elbow_b": 1.7, "weapon": -2.2, "leg_f": 0.4, "leg_b": -0.4}],
			[0.18, -82.0, {"lean": 0.45, "drop": 22.0, "leg_f": 1.0, "knee_f": 1.0, "leg_b": -0.8, "arm_f": 1.2, "elbow_f": 0.7, "arm_b": 1.2, "elbow_b": 0.5, "weapon": -2.0}],
			[0.36, -104.0, {"lean": -0.28, "head": 0.25, "drop": 20.0, "leg_f": 0.7, "knee_f": 0.8, "leg_b": -0.75, "knee_b": 0.3, "arm_f": -1.2, "elbow_f": 0.4, "arm_b": 0.2, "elbow_b": 1.0, "weapon": 3.3}],
			[0.5, -106.0, {"lean": -0.36, "head": 0.3, "drop": 26.0, "leg_f": 0.75, "knee_f": 1.0, "leg_b": -0.8, "knee_b": 0.4, "arm_f": -1.35, "elbow_f": 0.4, "arm_b": 0.1, "elbow_b": 1.0, "weapon": 3.5}],
			[0.56, -90.0, {"lean": 0.35, "drop": 30.0, "leg_f": 1.1, "knee_f": 1.2, "leg_b": -0.9, "arm_f": 1.5, "elbow_f": 0.0, "arm_b": 1.4, "elbow_b": 0.0, "weapon": 0.05}],
			[0.66, -86.0, {"lean": 0.6, "drop": 34.0, "leg_f": 1.15, "knee_f": 1.35, "leg_b": -0.95, "arm_f": 2.5, "elbow_f": 0.2, "arm_b": 2.2, "elbow_b": 0.3, "weapon": -0.9}],
			[0.82, -90.0, {"lean": 0.5, "drop": 30.0, "leg_f": 1.1, "knee_f": 1.3, "leg_b": -0.9, "arm_f": 2.4, "elbow_f": 0.4, "arm_b": 2.1, "elbow_b": 0.5, "weapon": -1.0}],
			[1.0, -104.0, {"arm_f": 0.75, "elbow_f": 2.0, "weapon": -2.3}],
		],
		"enemy": [[0.0, 0.0, DAZED], [0.16, 0.0, DAZED], [0.22, 0.0, {"lean": 0.7, "head": 0.3, "drop": 24.0, "leg_f": 0.7, "knee_f": 1.0, "arm_f": 0.6, "elbow_f": 1.9, "arm_b": 0.5, "elbow_b": 1.9}], [0.5, 0.0, {"lean": 0.12, "head": -0.1, "drop": 14.0, "leg_f": 0.5, "knee_f": 0.7, "arm_f": 0.5, "elbow_f": 1.2, "arm_b": 0.4, "elbow_b": 1.2}], [1.0, 0.0, KNEEL]],
	},
	# Three quick ones in front, round the back, and both blades down.
	&"knives": {
		"seconds": 1.1, "beats": [[0.1, &"hit_knives", 0.15], [0.2, &"hit_knives", 0.15], [0.3, &"hit_knives", 0.2], [0.68, &"finish_knives", 0.6]], "kick": -140.0,
		"player": [
			[0.0, -88.0, {"drop": 16.0, "lean": 0.3, "arm_f": 0.2, "elbow_f": 1.9, "arm_b": 0.9, "elbow_b": 1.2, "weapon": 0.0}],
			[0.1, -72.0, {"drop": 18.0, "lean": 0.42, "arm_f": 1.35, "elbow_f": 0.1, "arm_b": 0.2, "elbow_b": 1.9, "weapon": 0.1}],
			[0.2, -70.0, {"drop": 18.0, "lean": 0.42, "arm_f": 0.2, "elbow_f": 1.9, "arm_b": 1.35, "elbow_b": 0.1, "weapon": 0.1}],
			[0.3, -70.0, {"drop": 18.0, "lean": 0.46, "arm_f": 1.5, "elbow_f": 0.1, "arm_b": 0.2, "elbow_b": 1.9, "weapon": -0.1}],
			[0.45, 10.0, {"drop": 40.0, "lean": 0.7, "leg_f": 1.2, "knee_f": 1.8, "leg_b": -0.5, "knee_b": 1.2, "arm_f": 0.6, "elbow_f": 1.2, "arm_b": -0.6, "elbow_b": 0.8, "weapon": 0.4}],
			[0.55, 74.0, {"turn": 1.0, "drop": -4.0, "lean": -0.2, "leg_f": 0.3, "leg_b": -0.3, "arm_f": 2.9, "elbow_f": 0.5, "arm_b": 2.7, "elbow_b": 0.6, "weapon": 0.9}],
			[0.61, 72.0, {"turn": 1.0, "drop": -6.0, "lean": -0.25, "leg_f": 0.3, "leg_b": -0.3, "arm_f": 3.0, "elbow_f": 0.5, "arm_b": 2.8, "elbow_b": 0.6, "weapon": 0.9}],
			[0.68, 66.0, {"turn": 1.0, "drop": 12.0, "lean": 0.35, "leg_f": 0.5, "knee_f": 0.6, "leg_b": -0.5, "arm_f": 1.9, "elbow_f": 0.2, "arm_b": 1.7, "elbow_b": 0.2, "weapon": 1.1}],
			[0.84, 68.0, {"turn": 1.0, "drop": 14.0, "lean": 0.35, "arm_f": 1.7, "elbow_f": 0.2, "arm_b": 1.5, "elbow_b": 0.2, "weapon": 1.2}],
			[1.0, 96.0, {"turn": 1.0, "drop": 16.0, "lean": 0.22, "arm_f": 1.0, "elbow_f": 1.0, "arm_b": 1.25, "elbow_b": 0.9, "weapon": -0.2}],
		],
		"enemy": [[0.0, 0.0, DAZED], [0.1, 0.0, {"lean": 0.3, "head": 0.2}], [0.16, 0.0, {"lean": -0.1}], [0.2, 0.0, {"lean": 0.34, "head": 0.2}], [0.26, 0.0, {"lean": -0.1}], [0.3, 0.0, {"lean": 0.4, "head": 0.1, "drop": 14.0}], [0.6, 0.0, {"lean": 0.25, "drop": 12.0, "arm_f": 0.6, "elbow_f": 1.8, "arm_b": 0.6, "elbow_b": 1.8}], [0.7, 0.0, {"lean": -0.35, "head": -0.7, "drop": 30.0, "leg_f": 0.7, "knee_f": 1.1, "arm_f": 0.0, "arm_b": -0.3}], [1.0, 0.0, KNEEL]],
	},
	# Two to the body, one to lift the chin, and a turning kick that ends the argument.
	&"fists": {
		"seconds": 1.2, "beats": [[0.12, &"hit_fists", 0.2], [0.23, &"hit_fists", 0.25], [0.38, &"hit_fists_heavy", 0.4], [0.66, &"finish_fists", 0.8]], "kick": 620.0,
		"player": [
			[0.0, -84.0, {"drop": 22.0, "lean": 0.2, "arm_f": 0.1, "elbow_f": 2.0, "arm_b": 1.0, "elbow_b": 1.8, "leg_f": 0.8, "knee_f": 0.9}],
			[0.12, -72.0, {"drop": 30.0, "lean": 0.5, "arm_f": 1.2, "elbow_f": 0.5, "arm_b": 0.5, "elbow_b": 2.1, "leg_f": 1.0, "knee_f": 1.2}],
			[0.23, -70.0, {"drop": 30.0, "lean": 0.5, "arm_f": 0.2, "elbow_f": 2.1, "arm_b": 1.25, "elbow_b": 0.4, "leg_f": 1.0, "knee_f": 1.2}],
			[0.31, -74.0, {"drop": 44.0, "lean": 0.5, "arm_f": -0.6, "elbow_f": 1.4, "arm_b": 1.0, "elbow_b": 1.8, "leg_f": 1.1, "knee_f": 1.8}],
			[0.38, -70.0, {"drop": -8.0, "root_y": -8.0, "lean": -0.2, "arm_f": 2.8, "elbow_f": 0.3, "arm_b": 0.1, "elbow_b": 1.7, "leg_f": 0.3, "leg_b": -0.4}],
			[0.52, -96.0, {"drop": 26.0, "lean": 0.35, "arm_f": 0.6, "elbow_f": 1.4, "arm_b": -0.5, "elbow_b": 1.2, "leg_b": -0.9, "knee_b": 1.2, "leg_f": 0.6, "knee_f": 0.9}],
			[0.66, -108.0, {"drop": -8.0, "root_y": -22.0, "lean": -0.85, "head": 0.4, "leg_b": 1.95, "knee_b": 0.0, "leg_f": 0.1, "knee_f": 0.6, "arm_f": -0.7, "elbow_f": 0.5, "arm_b": 1.2, "elbow_b": 0.6}],
			[0.78, -110.0, {"drop": 20.0, "lean": 0.1, "leg_f": 0.9, "knee_f": 1.0, "leg_b": -0.7, "arm_f": 0.9, "elbow_f": 1.7, "arm_b": 0.8, "elbow_b": 1.8}],
			[1.0, -112.0, {"drop": 10.0, "arm_f": 0.8, "elbow_f": 1.8, "arm_b": 0.9, "elbow_b": 1.8}],
		],
		"enemy": [[0.0, 0.0, DAZED], [0.13, 0.0, {"lean": 0.5, "head": 0.3, "drop": 14.0}], [0.19, 0.0, {"lean": 0.2}], [0.24, 0.0, {"lean": 0.55, "head": 0.35, "drop": 18.0}], [0.36, 0.0, {"lean": 0.4, "drop": 14.0}], [0.42, 26.0, {"lean": -0.5, "head": -0.7, "arm_f": 0.6, "arm_b": -0.6, "leg_f": 0.4, "leg_b": -0.3}], [0.56, 0.0, DAZED], [0.66, 0.0, DAZED], [1.0, 0.0, DAZED]],
	},
	# The knee, then the end of it, at arm's length.
	&"pistol": {
		"seconds": 1.15, "beats": [[0.24, &"pistol", 0.2], [0.66, &"finish_pistol", 0.6]], "kick": 150.0,
		"player": [
			[0.0, -112.0, {"arm_f": 0.9, "elbow_f": 0.9, "weapon": 0.2, "arm_b": 1.4, "elbow_b": 0.1, "lean": 0.1}],
			[0.2, -114.0, {"arm_f": 0.62, "elbow_f": 0.0, "weapon": 0.95, "arm_b": 1.45, "elbow_b": 0.1, "lean": 0.2, "head": 0.3}],
			[0.27, -120.0, {"arm_f": 0.95, "elbow_f": 0.1, "weapon": 0.55, "arm_b": 1.2, "elbow_b": 0.5, "lean": 0.05}],
			[0.46, -134.0, {"arm_f": 1.2, "elbow_f": 0.0, "weapon": 0.36, "arm_b": 0.2, "elbow_b": 0.5, "lean": -0.04, "drop": 2.0, "leg_f": 0.25, "leg_b": -0.3}],
			[0.65, -134.0, {"arm_f": 1.2, "elbow_f": 0.0, "weapon": 0.36, "arm_b": 0.2, "elbow_b": 0.5, "lean": -0.04, "drop": 2.0, "leg_f": 0.25, "leg_b": -0.3}],
			[0.7, -138.0, {"arm_f": 1.75, "elbow_f": 0.1, "weapon": -0.3, "arm_b": 0.2, "elbow_b": 0.5, "lean": -0.12}],
			[1.0, -138.0, {"arm_f": 0.4, "elbow_f": 0.5, "weapon": 1.0, "arm_b": 0.2, "elbow_b": 0.5}],
		],
		"enemy": [[0.0, 0.0, DAZED], [0.24, 0.0, DAZED], [0.34, 0.0, KNEEL], [0.64, 0.0, {"drop": 52.0, "leg_f": 1.5, "knee_f": 2.0, "leg_b": 0.2, "knee_b": 1.9, "arm_f": 0.7, "elbow_f": 1.8, "arm_b": 0.5, "elbow_b": 1.7, "head": -0.3}], [1.0, 0.0, KNEEL]],
	},
	# The stock across the jaw, a boot on the chest, and a short burst.
	&"rifle": {
		"seconds": 1.35, "beats": [[0.17, &"impact", 0.35], [0.56, &"rifle", 0.25], [0.63, &"rifle", 0.25], [0.7, &"finish_rifle", 0.55]], "kick": 0.0,
		"player": [
			[0.0, -108.0, {"arm_f": 0.75, "elbow_f": 0.75, "weapon": -1.25, "arm_b": 0.9, "elbow_b": 1.0, "lean": -0.15}],
			[0.1, -108.0, {"arm_f": 0.35, "elbow_f": 0.8, "weapon": -2.5, "arm_b": 0.7, "elbow_b": 1.2, "lean": -0.28}],
			[0.17, -84.0, {"arm_f": 1.2, "elbow_f": 0.35, "weapon": -3.05, "arm_b": 1.6, "elbow_b": 0.4, "lean": 0.4, "leg_f": 0.7, "knee_f": 0.6, "leg_b": -0.6}],
			[0.34, -74.0, {"arm_f": 1.0, "elbow_f": 0.8, "weapon": -0.4, "arm_b": 1.1, "elbow_b": 0.6, "lean": 0.05}],
			[0.48, -46.0, {"arm_f": 0.75, "elbow_f": 0.25, "weapon": 1.1, "arm_b": 0.9, "elbow_b": 0.1, "lean": 0.35, "head": 0.3, "leg_f": 1.05, "knee_f": 1.2, "leg_b": -0.2}],
			[0.72, -46.0, {"arm_f": 0.82, "elbow_f": 0.25, "weapon": 1.05, "arm_b": 0.95, "elbow_b": 0.1, "lean": 0.3, "head": 0.3, "leg_f": 1.05, "knee_f": 1.2, "leg_b": -0.2}],
			[1.0, -92.0, {"arm_f": 0.85, "elbow_f": 0.95, "weapon": -0.4, "arm_b": 0.85, "elbow_b": 1.2}],
		],
		"enemy": [[0.0, 0.0, DAZED], [0.17, 0.0, {"lean": -0.3, "head": -0.6}], [0.36, 0.0, {"root": -1.571, "root_y": -18.0, "drop": 0.0, "arm_f": 0.9, "leg_f": 0.5, "knee_f": 0.7, "leg_b": 0.0}], [0.55, 0.0, {"root": -1.571, "root_y": -18.0, "drop": 0.0, "head": 0.3, "arm_f": 1.3, "elbow_f": 0.8, "leg_f": 0.6, "knee_f": 1.0, "leg_b": 0.1}], [0.6, 0.0, {"root": -1.571, "root_y": -24.0, "drop": 0.0, "head": -0.2, "arm_f": 0.7, "leg_f": 0.3}], [1.0, 0.0, {"root": -1.571, "root_y": -18.0, "drop": 0.0, "arm_f": 0.2, "leg_f": 0.3, "knee_f": 0.3, "leg_b": 0.0}]],
	},
	# Nothing but hands, and whatever stands behind him.
	&"wall": {
		"seconds": 1.2, "beats": [[0.34, &"impact", 0.45], [0.68, &"finish_wall", 1.0]], "kick": -60.0,
		"player": [
			[0.0, -84.0, {"drop": 18.0, "lean": 0.35, "leg_f": 0.8, "knee_f": 0.9, "leg_b": -0.5, "arm_f": 1.5, "elbow_f": 0.4, "arm_b": 1.4, "elbow_b": 0.4}],
			[0.18, -66.0, {"drop": 20.0, "lean": 0.4, "leg_f": 1.0, "knee_f": 1.1, "leg_b": -0.8, "arm_f": 1.75, "elbow_f": 0.5, "arm_b": 1.6, "elbow_b": 0.5}],
			[0.34, -72.0, {"drop": 24.0, "lean": 0.6, "leg_f": 1.1, "knee_f": 1.1, "leg_b": -0.9, "arm_f": 1.6, "elbow_f": 0.0, "arm_b": 1.45, "elbow_b": 0.0}],
			[0.54, -74.0, {"drop": 2.0, "lean": -0.32, "leg_f": 0.5, "knee_f": 0.5, "leg_b": -0.5, "arm_f": 2.0, "elbow_f": 1.0, "arm_b": 1.8, "elbow_b": 1.0}],
			[0.68, -70.0, {"drop": 34.0, "lean": 0.85, "leg_f": 1.2, "knee_f": 1.4, "leg_b": -0.9, "arm_f": 1.35, "elbow_f": 0.0, "arm_b": 1.2, "elbow_b": 0.0}],
			[0.82, -74.0, {"drop": 30.0, "lean": 0.7, "leg_f": 1.1, "knee_f": 1.3, "leg_b": -0.8, "arm_f": 1.1, "elbow_f": 0.2, "arm_b": 1.0, "elbow_b": 0.2}],
			[1.0, -100.0, {"drop": 6.0, "arm_f": 0.5, "elbow_f": 0.9}],
		],
		"enemy": [[0.0, 0.0, DAZED], [0.16, 0.0, {"lean": 0.3, "head": 0.3, "leg_f": 0.6, "leg_b": -0.5}], [0.34, 0.0, {"lean": 0.75, "head": 0.5, "drop": 20.0, "leg_f": 0.3, "knee_f": 0.7, "leg_b": -0.5, "arm_f": 1.3, "arm_b": 1.0}], [0.54, 0.0, {"lean": -0.25, "head": -0.5, "drop": 12.0, "leg_f": 0.5, "knee_f": 0.8, "arm_f": 0.4, "arm_b": 0.2}], [0.68, 0.0, {"lean": 0.95, "head": 0.7, "drop": 34.0, "leg_f": 0.5, "knee_f": 1.2, "leg_b": -0.4, "knee_b": 0.8, "arm_f": 0.9, "arm_b": 0.6}], [1.0, 0.0, KNEEL]],
	},
	# Lifted off his feet by the barrel, and sent the rest of the way.
	&"shotgun": {
		"seconds": 1.25, "beats": [[0.16, &"impact", 0.3], [0.52, &"finish_shotgun", 1.0]], "kick": 1050.0,
		"player": [
			[0.0, -124.0, {"arm_f": 0.7, "elbow_f": 0.6, "weapon": 0.1, "arm_b": 1.0, "elbow_b": 0.4, "lean": 0.1, "drop": 20.0}],
			[0.16, -120.0, {"arm_f": 1.0, "elbow_f": 0.3, "weapon": -0.75, "arm_b": 1.4, "elbow_b": 0.1, "lean": 0.3, "drop": 26.0, "leg_f": 0.8, "knee_f": 0.9, "leg_b": -0.6}],
			[0.36, -120.0, {"arm_f": 1.35, "elbow_f": 0.4, "weapon": -1.05, "arm_b": 1.8, "elbow_b": 0.2, "lean": -0.12, "drop": 0.0, "leg_f": 0.35, "leg_b": -0.4}],
			[0.5, -120.0, {"arm_f": 1.38, "elbow_f": 0.4, "weapon": -1.08, "arm_b": 1.85, "elbow_b": 0.2, "lean": -0.14, "drop": 0.0, "leg_f": 0.35, "leg_b": -0.4}],
			[0.55, -120.0, {"arm_f": 1.38, "elbow_f": 0.4, "weapon": -1.08, "arm_b": 1.85, "elbow_b": 0.2, "lean": -0.14, "drop": 0.0, "leg_f": 0.35, "leg_b": -0.4}],
			[0.62, -136.0, {"arm_f": 1.9, "elbow_f": 0.5, "weapon": -1.6, "arm_b": 1.2, "elbow_b": 1.0, "lean": -0.4, "leg_f": 0.5, "leg_b": -0.55, "knee_b": 0.5}],
			[0.76, -132.0, {"arm_f": 2.1, "elbow_f": 0.7, "weapon": -1.9, "arm_b": 0.3, "elbow_b": 0.6, "lean": -0.05}],
			[0.84, -132.0, {"arm_f": 1.1, "elbow_f": 0.7, "weapon": -0.7, "arm_b": 0.3, "elbow_b": 0.6, "lean": 0.12, "drop": 12.0}],
			[1.0, -114.0, {"arm_f": 0.95, "elbow_f": 0.9, "weapon": -0.15, "arm_b": 0.9, "elbow_b": 1.0}],
		],
		"enemy": [[0.0, 0.0, DAZED], [0.16, 0.0, {"lean": 0.25, "drop": 16.0}], [0.36, 74.0, {"lean": -0.1, "head": -0.5, "drop": 0.0, "leg_f": 0.2, "knee_f": 0.5, "leg_b": -0.1, "knee_b": 0.6, "arm_f": 1.0, "elbow_f": 1.7, "arm_b": 0.8, "elbow_b": 1.7}], [0.52, 78.0, {"lean": -0.05, "head": -0.55, "drop": 0.0, "leg_f": 0.5, "knee_f": 0.8, "leg_b": -0.4, "knee_b": 0.8, "arm_f": 1.0, "elbow_f": 1.7, "arm_b": 0.8, "elbow_b": 1.7}], [1.0, 78.0, {}]],
	},
}


## The finisher a weapon uses next, given the last one.
static func pick(weapon: StringName, last: StringName) -> StringName:
	var all: Array = VARIANTS.get(weapon, [weapon])
	return all[(all.find(last) + 1) % all.size()]


## Returns [distance or height, pose, whether he has turned round] at a share of the whole.
static func sample(weapon: StringName, who: String, share: float) -> Array:
	var keys: Array = MOVES[weapon][who]
	var next: int = 1
	while next < keys.size() - 1 and share > keys[next][0]:
		next += 1
	var from: Array = keys[next - 1]
	var to: Array = keys[next]
	var part: float = clampf((share - from[0]) / maxf(to[0] - from[0], 0.001), 0.0, 1.0)
	part = ease(part, 0.55)
	var pose: PackedFloat32Array = Pose.blend(_make(from[2]), _make(to[2]), part)
	return [lerpf(from[1], to[1], part), pose, to[2].has("turn") and (from[2].has("turn") or part > 0.5)]


static func _make(changes: Dictionary) -> PackedFloat32Array:
	var known: Dictionary = changes.duplicate()
	known.erase("turn")
	return Pose.make(known)

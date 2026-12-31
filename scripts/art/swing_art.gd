class_name SwingArt
extends RefCounted
## How Mabullet's body moves in each attack. Every entry is
## [weapon angle at the start, at the end, body at the start, body at the end]. An angle of 0 points forward, negative points up.

const MOVES: Dictionary = {
	# Shared by several weapons.
	&"slash_a": [-2.2, 0.9, {}, {}],
	&"slash_b": [1.1, -1.6, {}, {}],
	&"slash_up": [1.4, -2.0, {"drop": 26.0}, {"drop": 2.0, "lean": -0.05}],
	&"overhead": [-2.9, 1.0, {"lean": -0.25, "drop": 2.0}, {"lean": 0.5, "drop": 24.0}],
	&"thrust": [-0.1, 0.0, {}, {}],
	&"stab_a": [0.15, 0.0, {}, {}],
	&"stab_b": [-0.35, -0.1, {}, {}],
	&"spin": [-1.5, 11.0, {}, {}],
	&"fury": [-1.5, 36.0, {}, {}],
	# Katana: long lines, low and exact.
	&"k_cross": [-2.6, 1.2, {"lean": -0.2, "drop": 6.0}, {"lean": 0.42, "drop": 30.0, "leg_f": 1.05, "knee_f": 1.2}],
	&"k_drag": [0.35, -0.55, {"lean": 0.55, "drop": 38.0, "leg_f": 1.1, "knee_f": 1.4}, {"lean": 0.3, "drop": 24.0, "leg_f": 1.1, "knee_f": 1.0, "leg_b": -1.0}],
	&"k_flurry": [-1.8, 17.5, {"drop": 20.0}, {"drop": 20.0, "lean": 0.3}],
	&"k_iai": [2.7, -0.7, {"lean": 0.6, "drop": 40.0, "leg_f": 1.1, "knee_f": 1.5, "leg_b": -0.9}, {"lean": 0.1, "drop": 14.0, "leg_f": 1.0, "leg_b": -0.9}],
	&"k_rise": [1.9, -2.3, {"lean": 0.5, "drop": 44.0, "leg_f": 1.1, "knee_f": 1.8}, {"lean": -0.35, "drop": -8.0, "leg_f": 0.3, "knee_f": 0.05, "leg_b": -0.35}],
	&"k_low": [-0.6, 1.3, {"lean": 0.5, "drop": 46.0, "leg_f": 1.3, "knee_f": 2.0, "leg_b": -0.6, "knee_b": 1.5}, {"lean": 0.62, "drop": 50.0, "leg_f": 1.3, "knee_f": 2.1, "leg_b": -0.7, "knee_b": 1.6}],
	&"k_back": [2.4, -0.6, {"lean": -0.3, "drop": 18.0}, {"lean": 0.4, "drop": 20.0}],
	&"k_pin": [-1.2, 1.45, {"lean": -0.1, "drop": 0.0, "arm_f": 2.7, "elbow_f": 0.6}, {"lean": 0.55, "drop": 36.0, "arm_f": 0.75, "elbow_f": 0.1, "leg_f": 0.9, "knee_f": 1.2}],
	&"k_air1": [-2.0, 0.8, {"lean": -0.2, "leg_f": 0.9, "knee_f": 1.4, "leg_b": 0.1, "knee_b": 1.6}, {"lean": 0.35, "leg_f": 0.3, "knee_f": 0.6, "leg_b": -0.6, "knee_b": 0.6}],
	&"k_air2": [1.2, -1.9, {"lean": 0.35, "leg_f": 1.2, "knee_f": 1.8, "leg_b": 0.4, "knee_b": 1.7}, {"lean": -0.25, "leg_f": 0.4, "knee_f": 0.4, "leg_b": -0.5}],
	&"k_air3": [-1.5, 11.0, {"leg_f": 1.2, "knee_f": 2.0, "leg_b": 0.8, "knee_b": 2.0}, {"leg_f": 1.2, "knee_f": 2.0, "leg_b": 0.8, "knee_b": 2.0}],
	&"k_slam": [-2.8, 1.25, {"lean": -0.4, "leg_f": 1.3, "knee_f": 2.1, "leg_b": 0.7, "knee_b": 2.1}, {"lean": 0.75, "leg_f": 0.5, "knee_f": 0.4, "leg_b": -0.7, "knee_b": 0.9}],
	&"finish_katana": [-1.5, 11.0, {"drop": 34.0, "leg_f": 1.15, "knee_f": 1.3, "leg_b": -1.0, "knee_b": 0.1, "lean": 0.4}, {"drop": 34.0, "leg_f": 1.15, "knee_f": 1.3, "leg_b": -1.0, "knee_b": 0.1, "lean": 0.4}],
	&"k_sweep": [2.2, -4.0, {"lean": 0.4, "drop": 38.0, "leg_f": 1.2, "knee_f": 1.7}, {"lean": 0.1, "drop": 28.0, "leg_f": 1.2, "knee_f": 1.4, "leg_b": -0.9}],
	&"k_moon": [2.0, -4.2, {"lean": 0.5, "drop": 44.0, "leg_f": 1.1, "knee_f": 1.8}, {"lean": -0.45, "drop": -10.0, "root_y": -26.0, "leg_f": 0.6, "knee_f": 0.9, "leg_b": -0.2}],
	&"master_katana": [-3.0, 1.2, {"lean": -0.3, "drop": 0.0}, {"lean": 0.6, "drop": 32.0}],
	# Blades drawn in the middle of a combo.
	&"s_katana": [2.9, -1.9, {"lean": 0.75, "drop": 44.0, "leg_f": 1.2, "knee_f": 1.7, "leg_b": -1.0}, {"lean": -0.15, "drop": 8.0, "root_y": -10.0, "leg_f": 0.8, "knee_f": 0.5, "leg_b": -0.9}],
	&"s_axe": [-3.3, 1.4, {"lean": -0.5, "root_y": -60.0, "drop": 0.0, "leg_f": 1.1, "knee_f": 1.9, "leg_b": 0.4, "knee_b": 1.9}, {"lean": 0.9, "root_y": 0.0, "drop": 46.0, "leg_f": 1.15, "knee_f": 1.8, "leg_b": -0.6}],
	&"s_knives": [-1.9, 1.1, {"arm_b": 2.9, "elbow_b": 0.3, "lean": -0.15, "drop": 8.0}, {"arm_b": 0.3, "elbow_b": 0.1, "lean": 0.5, "drop": 34.0, "leg_f": 1.2, "knee_f": 1.3, "leg_b": -1.0}],
	# Axe: the weight leads and the body follows.
	&"x_hew": [-2.9, 1.3, {"lean": -0.45, "drop": -4.0, "leg_b": -0.6}, {"lean": 0.7, "drop": 40.0, "leg_f": 1.0, "knee_f": 1.4}],
	&"x_back": [1.5, -2.2, {"lean": 0.55, "drop": 30.0}, {"lean": -0.25, "drop": 4.0}],
	&"x_barge": [-2.4, -2.2, {"lean": 0.2, "arm_f": 0.8, "elbow_f": 2.0}, {"lean": 0.8, "drop": 26.0, "arm_f": 0.9, "elbow_f": 2.0, "arm_b": 0.2, "elbow_b": 1.9, "leg_f": 1.1, "knee_f": 0.9, "leg_b": -1.0}],
	&"x_wind": [-1.5, 11.0, {"lean": 0.15, "drop": 22.0}, {"lean": 0.25, "drop": 22.0}],
	&"x_quake": [-3.2, 1.5, {"lean": -0.5, "drop": -8.0, "root_y": -30.0, "leg_f": 1.0, "knee_f": 1.6}, {"lean": 0.95, "drop": 52.0, "leg_f": 1.2, "knee_f": 1.9}],
	&"x_rise": [2.3, -2.6, {"lean": 0.7, "drop": 42.0, "leg_f": 1.0, "knee_f": 1.6}, {"lean": -0.5, "drop": -8.0, "leg_f": 0.4, "leg_b": -0.5}],
	&"x_low": [-1.0, 1.5, {"lean": 0.5, "drop": 44.0, "leg_f": 1.2, "knee_f": 1.9}, {"lean": 0.7, "drop": 48.0, "leg_f": 1.2, "knee_f": 2.0, "leg_b": -0.7}],
	&"x_butt": [-2.8, -3.3, {"lean": 0.3, "arm_f": 1.2, "elbow_f": 1.7}, {"lean": 0.1, "arm_f": 1.7, "elbow_f": 0.2, "leg_f": 0.7}],
	&"x_split": [-3.0, 1.4, {"lean": -0.35, "drop": -4.0}, {"lean": 0.9, "drop": 46.0, "leg_f": 1.1, "knee_f": 1.7}],
	&"x_air1": [-2.6, 1.0, {"lean": -0.35, "leg_f": 1.0, "knee_f": 1.6, "leg_b": 0.3, "knee_b": 1.8}, {"lean": 0.6, "leg_f": 0.3, "knee_f": 0.7, "leg_b": -0.5, "knee_b": 0.8}],
	&"x_air2": [-1.5, 5.0, {"leg_f": 1.1, "knee_f": 1.9, "leg_b": 0.6, "knee_b": 1.9}, {"leg_f": 1.1, "knee_f": 1.9, "leg_b": 0.6, "knee_b": 1.9}],
	&"x_slam": [-3.2, 1.4, {"lean": -0.6, "leg_f": 1.2, "knee_f": 2.0, "leg_b": 0.8, "knee_b": 2.2}, {"lean": 1.0, "leg_f": 0.7, "knee_f": 0.6, "leg_b": -0.4, "knee_b": 1.2}],
	&"finish_axe": [1.9, -2.4, {"drop": 44.0, "leg_f": 1.2, "knee_f": 1.7, "lean": 0.75}, {"drop": -6.0, "leg_f": 0.3, "knee_f": 0.1, "lean": -0.3}],
	&"x_sweep": [-3.4, 3.2, {"lean": 0.1, "drop": 24.0, "leg_f": 1.0, "knee_f": 1.1, "leg_b": -0.8}, {"lean": 0.35, "drop": 34.0, "leg_f": 1.1, "knee_f": 1.4, "leg_b": -0.9}],
	&"x_meteor": [-3.6, 1.5, {"lean": -0.6, "root_y": -70.0, "drop": 0.0, "leg_f": 1.1, "knee_f": 1.9, "leg_b": 0.5, "knee_b": 1.9}, {"lean": 1.0, "root_y": 0.0, "drop": 54.0, "leg_f": 1.2, "knee_f": 2.0}],
	&"master_axe": [-3.1, 1.3, {"lean": -0.45, "drop": 0.0}, {"lean": 0.85, "drop": 44.0}],
	# Knives: close, quick, with elbows, knees and feet in between.
	&"n_cross": [-0.9, 0.7, {"arm_b": 2.4, "elbow_b": 0.4, "lean": -0.05}, {"arm_b": 0.7, "elbow_b": 0.1, "lean": 0.4, "drop": 22.0}],
	&"n_upper": [0.9, -1.5, {"drop": 34.0, "lean": 0.45, "arm_b": -0.4}, {"drop": 0.0, "lean": -0.1, "arm_b": 0.4, "elbow_b": 1.6}],
	&"n_elbow": [1.6, 1.9, {"arm_f": 0.4, "elbow_f": 2.2, "lean": 0.0}, {"arm_f": 1.5, "elbow_f": 2.2, "lean": 0.42, "drop": 20.0, "leg_f": 0.9, "knee_f": 0.9}],
	&"n_kick": [0.6, 0.9, {"lean": 0.1, "leg_f": 1.3, "knee_f": 2.0, "arm_f": 0.7, "elbow_f": 1.6}, {"lean": -0.55, "head": 0.4, "leg_f": 1.72, "knee_f": 0.0, "leg_b": -0.1, "knee_b": 0.2, "arm_f": -0.3, "elbow_f": 1.2, "arm_b": 0.9, "elbow_b": 1.2, "drop": 2.0}],
	&"n_flurry": [-0.3, 0.3, {"drop": 20.0, "lean": 0.42}, {"drop": 20.0, "lean": 0.42}],
	&"n_rise": [1.4, -1.4, {}, {}],
	&"n_low": [0.5, 0.4, {"drop": 52.0, "lean": -0.3, "leg_f": 1.4, "knee_f": 1.6}, {"drop": 62.0, "lean": -0.75, "head": 0.6, "leg_f": 1.55, "knee_f": 0.0, "leg_b": 0.7, "knee_b": 2.2, "arm_b": -0.9, "elbow_b": 0.2}],
	&"n_back": [2.9, 2.6, {"arm_f": 0.9, "elbow_f": 1.4, "lean": 0.1}, {"arm_f": 1.3, "elbow_f": 0.1, "lean": 0.35, "drop": 20.0, "arm_b": 1.0, "elbow_b": 0.2}],
	&"n_pin": [0.9, 1.4, {"lean": 0.1, "drop": 10.0, "arm_f": 2.6, "elbow_f": 0.4, "arm_b": 2.4, "elbow_b": 0.4}, {"lean": 0.85, "drop": 58.0, "leg_f": 1.4, "knee_f": 2.3, "leg_b": 0.0, "knee_b": 2.0, "arm_f": 0.7, "elbow_f": 0.1, "arm_b": 0.9, "elbow_b": 0.1}],
	&"n_air1": [0.2, 0.0, {"leg_f": 1.1, "knee_f": 1.8, "leg_b": 0.4, "knee_b": 1.8, "arm_f": 0.4, "elbow_f": 1.8}, {"leg_f": 0.5, "knee_f": 0.9, "leg_b": -0.4, "arm_f": 1.6, "elbow_f": 0.0}],
	&"n_air2": [-0.3, -0.1, {"leg_f": 1.1, "knee_f": 1.8, "leg_b": 0.4, "arm_b": 0.3, "elbow_b": 1.8}, {"leg_f": 0.6, "knee_f": 1.0, "leg_b": -0.4, "arm_f": 0.3, "elbow_f": 1.7, "arm_b": 1.7, "elbow_b": 0.0}],
	&"n_air3": [0.5, 0.8, {"lean": 0.2, "leg_f": 1.3, "knee_f": 2.0}, {"lean": -0.7, "leg_f": 1.75, "knee_f": 0.0, "leg_b": 0.3, "knee_b": 1.6}],
	&"n_air4": [-1.5, 17.3, {"leg_f": 1.2, "knee_f": 2.1, "leg_b": 0.9, "knee_b": 2.1}, {"leg_f": 1.2, "knee_f": 2.1, "leg_b": 0.9, "knee_b": 2.1}],
	&"n_dive": [1.2, 1.3, {"lean": -0.2, "leg_f": 1.2, "knee_f": 2.0, "arm_f": 2.8, "arm_b": 2.7}, {"root": 0.5, "lean": 0.9, "leg_f": 0.1, "knee_f": 0.5, "leg_b": -0.4, "knee_b": 0.8, "arm_f": 1.2, "elbow_f": 0.0, "arm_b": 1.1, "elbow_b": 0.0}],
	&"finish_knives": [-1.5, 17.3, {"root_y": -20.0, "leg_f": 0.7, "knee_f": 1.5, "leg_b": -0.2, "knee_b": 1.6, "lean": 0.0}, {"root_y": 0.0, "leg_f": 0.7, "knee_f": 1.0, "leg_b": -0.3, "knee_b": 1.0, "lean": 0.1}],
	&"n_bloom": [-2.4, 0.9, {"arm_b": 3.2, "elbow_b": 0.2, "lean": -0.3, "drop": 0.0}, {"arm_b": -0.9, "elbow_b": 0.1, "lean": 0.35, "drop": 30.0, "leg_f": 1.1, "knee_f": 1.2, "leg_b": -0.9}],
	&"n_scissor": [1.0, -1.2, {"drop": 46.0, "lean": 0.5, "arm_b": -0.2, "elbow_b": 0.2}, {"drop": -6.0, "root_y": -34.0, "lean": -0.35, "arm_b": 2.6, "elbow_b": 0.0, "leg_f": 1.2, "knee_f": 1.8, "leg_b": 0.0}],
	&"master_knives": [-2.9, 1.0, {"lean": -0.3, "drop": 0.0}, {"lean": 0.6, "drop": 32.0}],
	# Out of a run. Light goes through, heavy comes down from above.
	&"k_dash": [2.7, -0.2, {"lean": 0.7, "drop": 46.0, "leg_f": 1.2, "knee_f": 1.7, "leg_b": -1.0}, {"lean": 0.42, "drop": 40.0, "leg_f": 1.35, "knee_f": 1.3, "leg_b": -1.15}],
	&"k_leap": [-3.0, 1.2, {"lean": -0.35, "root_y": -74.0, "drop": 0.0, "leg_f": 1.3, "knee_f": 2.0, "leg_b": 0.5, "knee_b": 1.9}, {"lean": 0.7, "root_y": 0.0, "drop": 44.0, "leg_f": 1.2, "knee_f": 1.7, "leg_b": -0.8}],
	&"x_dash": [2.4, -1.9, {"lean": 0.75, "drop": 40.0, "leg_f": 1.2, "knee_f": 1.5, "leg_b": -1.0}, {"lean": 0.15, "drop": 26.0, "leg_f": 1.2, "knee_f": 1.1, "leg_b": -1.0}],
	&"x_leap": [-3.5, 1.5, {"lean": -0.55, "root_y": -86.0, "drop": 0.0, "leg_f": 1.2, "knee_f": 2.0, "leg_b": 0.6, "knee_b": 2.0}, {"lean": 1.0, "root_y": 0.0, "drop": 54.0, "leg_f": 1.25, "knee_f": 2.0, "leg_b": -0.6}],
	&"n_dash": [0.3, 0.0, {"drop": 54.0, "lean": 0.2, "leg_f": 1.5, "knee_f": 1.4, "leg_b": 0.4, "knee_b": 2.2, "arm_f": 0.4, "elbow_f": 1.8, "arm_b": 0.2, "elbow_b": 1.9}, {"drop": 60.0, "lean": 0.1, "leg_f": 1.62, "knee_f": 0.1, "leg_b": 0.5, "knee_b": 2.4, "arm_f": 1.6, "elbow_f": 0.0, "arm_b": 1.35, "elbow_b": 0.1}],
	&"n_leap": [-1.4, 1.2, {"lean": -0.2, "root_y": -78.0, "leg_f": 1.3, "knee_f": 2.1, "leg_b": 0.7, "knee_b": 2.0, "arm_f": 2.9, "elbow_f": 0.4, "arm_b": 2.8, "elbow_b": 0.4}, {"lean": 0.75, "root_y": 0.0, "drop": 46.0, "leg_f": 1.2, "knee_f": 1.8, "leg_b": -0.6, "arm_f": 0.7, "elbow_f": 0.0, "arm_b": 0.85, "elbow_b": 0.0}],
	# Fists: everything a body has. Straight lines from the hip, the other hand always up.
	&"f_jab": [0.0, 0.0, {"lean": 0.05, "drop": 14.0, "arm_f": 0.6, "elbow_f": 2.2, "arm_b": 1.05, "elbow_b": 1.7}, {"lean": 0.26, "drop": 16.0, "arm_f": 1.6, "elbow_f": 0.0, "arm_b": 0.8, "elbow_b": 2.0, "leg_f": 0.85}],
	&"f_cross": [0.0, 0.0, {"lean": -0.08, "drop": 16.0, "arm_b": 0.1, "elbow_b": 2.1, "arm_f": 1.0, "elbow_f": 1.7}, {"lean": 0.45, "drop": 20.0, "arm_b": 1.62, "elbow_b": 0.0, "arm_f": 0.5, "elbow_f": 2.2, "leg_f": 1.0, "knee_f": 0.9, "leg_b": -0.9}],
	&"f_body": [0.0, 0.0, {"lean": 0.2, "drop": 34.0, "arm_f": -0.5, "elbow_f": 1.7, "arm_b": 1.05, "elbow_b": 1.7, "leg_f": 0.9, "knee_f": 1.4}, {"lean": 0.55, "drop": 38.0, "arm_f": 1.05, "elbow_f": 0.75, "arm_b": 0.9, "elbow_b": 2.0, "leg_f": 1.1, "knee_f": 1.5}],
	&"f_hook": [0.0, 0.0, {"lean": -0.2, "drop": 14.0, "arm_f": -0.7, "elbow_f": 1.6, "arm_b": 1.05, "elbow_b": 1.7}, {"lean": 0.3, "drop": 14.0, "arm_f": 1.8, "elbow_f": 0.95, "arm_b": 0.7, "elbow_b": 2.1, "leg_f": 0.8, "leg_b": -0.8}],
	&"f_knee": [0.0, 0.0, {"lean": 0.1, "arm_f": 1.6, "elbow_f": 0.4, "arm_b": 1.5, "elbow_b": 0.5, "leg_b": -0.8, "knee_b": 1.0}, {"lean": -0.1, "drop": -6.0, "arm_f": 0.6, "elbow_f": 1.1, "arm_b": 0.5, "elbow_b": 1.2, "leg_b": 1.75, "knee_b": 2.2, "leg_f": -0.05, "knee_f": 0.1}],
	&"f_round": [0.0, 0.0, {"lean": 0.15, "arm_f": 1.2, "elbow_f": 1.4, "arm_b": -0.4, "elbow_b": 1.0, "leg_b": -1.0, "knee_b": 1.4}, {"lean": -0.8, "head": 0.45, "arm_f": -0.6, "elbow_f": 0.6, "arm_b": 1.2, "elbow_b": 0.8, "leg_b": 2.1, "knee_b": 0.0, "leg_f": -0.1, "knee_f": 0.15, "drop": 2.0}],
	&"f_flurry": [0.0, 0.0, {"drop": 24.0, "lean": 0.42, "leg_f": 0.95, "knee_f": 1.0, "leg_b": -0.85}, {"drop": 24.0, "lean": 0.42, "leg_f": 0.95, "knee_f": 1.0, "leg_b": -0.85}],
	&"f_double": [0.0, 0.0, {"lean": -0.25, "drop": 26.0, "arm_f": 0.0, "elbow_f": 1.9, "arm_b": 0.0, "elbow_b": 1.9, "leg_f": 0.7, "knee_f": 1.0}, {"lean": 0.5, "drop": 26.0, "arm_f": 1.55, "elbow_f": 0.0, "arm_b": 1.5, "elbow_b": 0.0, "leg_f": 1.15, "knee_f": 1.1, "leg_b": -1.05}],
	&"f_over": [0.0, 0.0, {"lean": -0.4, "drop": 6.0, "arm_f": 3.3, "elbow_f": 0.8, "arm_b": 1.05, "elbow_b": 1.7, "leg_b": -0.6}, {"lean": 0.75, "drop": 34.0, "arm_f": 1.0, "elbow_f": 0.1, "arm_b": -0.4, "elbow_b": 1.4, "leg_f": 1.05, "knee_f": 1.3}],
	&"f_side": [0.0, 0.0, {"lean": -0.05, "leg_f": 1.6, "knee_f": 2.3, "arm_f": 0.9, "elbow_f": 1.7, "arm_b": 1.05, "elbow_b": 1.7}, {"lean": -0.75, "head": 0.4, "leg_f": 1.65, "knee_f": 0.0, "leg_b": -0.15, "knee_b": 0.1, "arm_f": -0.4, "elbow_f": 0.8, "arm_b": 1.1, "elbow_b": 1.4, "drop": 2.0}],
	&"finish_fists": [-1.5, 11.0, {"drop": 10.0, "lean": 0.1, "leg_f": 0.3, "arm_f": 0.8, "elbow_f": 1.6, "arm_b": 0.8, "elbow_b": 1.6}, {"drop": -14.0, "root_y": -34.0, "lean": -0.6, "leg_b": 1.95, "knee_b": 0.0, "leg_f": 0.5, "knee_f": 1.7, "arm_f": -0.6, "elbow_f": 0.5, "arm_b": 1.4, "elbow_b": 0.4}],
	&"f_dragon": [0.0, 0.0, {"drop": 50.0, "lean": 0.5, "arm_f": -0.4, "elbow_f": 1.3, "arm_b": 1.05, "elbow_b": 1.7, "leg_f": 1.1, "knee_f": 1.9}, {"drop": -14.0, "root_y": -58.0, "lean": -0.25, "head": -0.35, "arm_f": 3.0, "elbow_f": 0.05, "arm_b": 0.1, "elbow_b": 1.6, "leg_f": 1.4, "knee_f": 2.1, "leg_b": -0.1, "knee_b": 0.4}],
	&"f_rise": [0.0, 0.0, {}, {}],
	&"f_low": [0.0, 0.0, {"drop": 54.0, "lean": 0.2, "leg_f": 1.5, "knee_f": 2.2, "leg_b": -0.3, "knee_b": 1.9, "arm_f": 0.6, "elbow_f": 0.8, "arm_b": -0.3, "elbow_b": 0.3}, {"drop": 62.0, "lean": -0.45, "head": 0.4, "leg_f": 1.55, "knee_f": 0.0, "leg_b": 0.5, "knee_b": 2.3, "arm_f": -0.5, "elbow_f": 0.2, "arm_b": -0.7, "elbow_b": 0.2}],
	&"f_stomp": [0.0, 0.0, {"lean": -0.1, "head": 0.4, "leg_f": 1.7, "knee_f": 2.1, "arm_f": 0.9, "elbow_f": 1.5, "arm_b": 0.7, "elbow_b": 1.5, "drop": -4.0}, {"lean": 0.25, "head": 0.3, "leg_f": 0.6, "knee_f": 0.1, "leg_b": -0.3, "knee_b": 0.8, "arm_f": -0.4, "elbow_f": 0.7, "arm_b": 0.3, "elbow_b": 1.2, "drop": 16.0}],
	&"f_back": [0.0, 0.0, {"lean": 0.25, "arm_f": 1.2, "elbow_f": 2.2, "arm_b": 1.05, "elbow_b": 1.7}, {"lean": 0.12, "arm_f": 1.75, "elbow_f": 0.0, "arm_b": -0.6, "elbow_b": 1.3, "drop": 18.0, "leg_f": 0.95, "knee_f": 0.9}],
	&"s_fists": [0.0, 0.0, {"lean": -0.2, "root_y": -34.0, "arm_f": -0.6, "elbow_f": 1.6, "arm_b": 1.05, "elbow_b": 1.7, "leg_f": 1.4, "knee_f": 2.0, "leg_b": 0.2, "knee_b": 1.7}, {"lean": 0.65, "root_y": 0.0, "drop": 28.0, "arm_f": 1.65, "elbow_f": 0.0, "arm_b": -0.7, "elbow_b": 1.0, "leg_f": 1.1, "knee_f": 1.0, "leg_b": -1.15}],
	&"f_dash": [0.0, 0.0, {"lean": 0.3, "root_y": -20.0, "arm_f": 1.3, "elbow_f": 0.6, "arm_b": 1.2, "elbow_b": 0.6, "leg_f": 0.9, "knee_f": 1.4, "leg_b": -0.7, "knee_b": 0.8}, {"lean": -0.15, "root_y": -30.0, "drop": -4.0, "arm_f": 0.5, "elbow_f": 1.3, "arm_b": -0.4, "elbow_b": 1.2, "leg_f": 1.85, "knee_f": 2.35, "leg_b": -0.6, "knee_b": 0.6}],
	&"f_leap": [0.0, 0.0, {"lean": -0.2, "root_y": -60.0, "leg_f": 1.6, "knee_f": 2.2, "leg_b": 1.4, "knee_b": 2.2, "arm_f": 0.9, "elbow_f": 1.4, "arm_b": 0.8, "elbow_b": 1.4}, {"lean": -1.05, "root_y": -40.0, "head": 0.6, "leg_f": 1.7, "knee_f": 0.0, "leg_b": 1.55, "knee_b": 0.05, "arm_f": -0.8, "elbow_f": 0.3, "arm_b": -1.0, "elbow_b": 0.3}],
	&"f_air1": [0.0, 0.0, {"lean": 0.0, "leg_f": 1.1, "knee_f": 1.8, "leg_b": 0.4, "knee_b": 1.8, "arm_f": 0.3, "elbow_f": 2.1, "arm_b": 1.0, "elbow_b": 1.6}, {"lean": 0.3, "leg_f": 0.5, "knee_f": 1.0, "leg_b": -0.4, "knee_b": 1.0, "arm_f": 1.7, "elbow_f": 0.0, "arm_b": 0.5, "elbow_b": 2.0}],
	&"f_air2": [0.0, 0.0, {"lean": -0.1, "leg_f": 1.2, "knee_f": 1.9, "leg_b": 0.5, "knee_b": 1.8, "arm_b": 0.1, "elbow_b": 2.1, "arm_f": 1.0, "elbow_f": 1.6}, {"lean": 0.4, "leg_f": 0.6, "knee_f": 1.1, "leg_b": -0.5, "knee_b": 1.0, "arm_b": 1.75, "elbow_b": 0.0, "arm_f": 0.4, "elbow_f": 2.0}],
	&"f_air3": [0.0, 0.0, {"leg_f": 1.2, "knee_f": 2.0, "leg_b": 0.8, "knee_b": 2.0, "lean": 0.4}, {"leg_f": 1.2, "knee_f": 2.0, "leg_b": 0.8, "knee_b": 2.0, "lean": 0.4}],
	&"f_air4": [-1.5, 11.0, {"leg_f": 0.4, "knee_f": 1.4, "leg_b": 1.2, "knee_b": 0.6, "arm_f": 0.6, "elbow_f": 1.4, "arm_b": 0.6, "elbow_b": 1.4}, {"lean": -0.5, "leg_b": 1.9, "knee_b": 0.0, "leg_f": 0.4, "knee_f": 1.6, "arm_f": -0.4, "elbow_f": 0.6, "arm_b": 1.2, "elbow_b": 0.6}],
	&"f_slam": [0.0, 0.0, {"lean": -0.5, "arm_f": 3.2, "elbow_f": 0.4, "arm_b": 3.1, "elbow_b": 0.4, "leg_f": 1.2, "knee_f": 2.0, "leg_b": 0.7, "knee_b": 2.1}, {"lean": 0.85, "arm_f": 0.8, "elbow_f": 0.0, "arm_b": 0.9, "elbow_b": 0.0, "leg_f": 0.6, "knee_f": 0.6, "leg_b": -0.6, "knee_b": 0.9}],
	&"master_fists": [0.0, 0.0, {"lean": -0.4, "arm_f": 3.4, "elbow_f": 0.6, "arm_b": 3.3, "elbow_b": 0.6}, {"lean": 0.7, "drop": 40.0, "arm_f": 1.1, "elbow_f": 0.0, "arm_b": 1.0, "elbow_b": 0.0}],
}
## Moves that turn all the way round, so they are not eased.
const TURNING: Array[StringName] = [&"spin", &"fury", &"finish_katana", &"finish_knives", &"k_flurry", &"k_air3", &"x_wind", &"n_air4", &"k_sweep", &"k_moon", &"x_air2", &"x_sweep", &"finish_fists", &"f_air4"]
const THRUSTS: Array[StringName] = [&"thrust", &"stab_a", &"stab_b", &"n_air1", &"n_air2"]
## Moves in which the arms do something of their own instead of carrying the weapon along its arc.
const FREE_ARMS: Array[StringName] = [&"k_pin", &"x_barge", &"x_butt", &"n_elbow", &"n_kick", &"n_flurry", &"n_low", &"n_back", &"n_pin", &"n_air1", &"n_air2", &"n_air3", &"n_dive", &"n_dash", &"n_leap"]
## Moves told in more than two pictures: [share of the whole move, body]. The knife follows the forearm; "wrist" turns it further.
const KEYED: Dictionary = {
	# The chop: he heaves the axe up onto his toes, lets it hang, throws his whole weight after it, and has to wrench it free.
	&"x_hew": [
		[0.0, {"drop": 10.0, "lean": -0.1, "leg_f": 0.5, "knee_f": 0.4, "leg_b": -0.5, "arm_f": 2.7, "elbow_f": 0.3, "wrist": 0.0}],
		[0.16, {"drop": -6.0, "lean": -0.46, "head": 0.2, "leg_f": 0.3, "knee_f": 0.1, "leg_b": -0.55, "arm_f": 3.7, "elbow_f": 0.55, "wrist": 0.2}],
		[0.23, {"drop": -4.0, "lean": -0.34, "head": 0.15, "leg_f": 0.45, "knee_f": 0.3, "leg_b": -0.55, "arm_f": 3.3, "elbow_f": 0.4, "wrist": 0.2}],
		[0.3, {"drop": 16.0, "lean": 0.3, "leg_f": 0.85, "knee_f": 0.9, "leg_b": -0.7, "arm_f": 1.6, "elbow_f": 0.0, "wrist": 0.0}],
		[0.39, {"drop": 42.0, "lean": 0.74, "head": -0.2, "leg_f": 1.05, "knee_f": 1.5, "leg_b": -0.75, "knee_b": 0.35, "arm_f": 0.55, "elbow_f": 0.0, "wrist": -0.1}],
		[0.66, {"drop": 46.0, "lean": 0.8, "head": -0.2, "leg_f": 1.05, "knee_f": 1.6, "leg_b": -0.75, "knee_b": 0.4, "arm_f": 0.42, "elbow_f": 0.0, "wrist": -0.1}],
		[0.8, {"drop": 20.0, "lean": 0.1, "leg_f": 0.95, "knee_f": 0.9, "leg_b": -0.6, "arm_f": 0.7, "elbow_f": 0.7, "wrist": 0.1}],
		[1.0, {"drop": 12.0, "lean": 0.08, "leg_f": 0.6, "knee_f": 0.5, "leg_b": -0.5, "arm_f": 0.75, "elbow_f": 1.4, "wrist": 0.6}],
	],
	# The same, down to someone at his feet.
	&"x_split": [
		[0.0, {"drop": 12.0, "lean": 0.0, "leg_f": 0.5, "knee_f": 0.5, "leg_b": -0.5, "arm_f": 2.6, "elbow_f": 0.3, "wrist": 0.0}],
		[0.17, {"drop": -8.0, "lean": -0.42, "head": 0.4, "leg_f": 0.25, "knee_f": 0.05, "leg_b": -0.5, "arm_f": 3.6, "elbow_f": 0.5, "wrist": 0.2}],
		[0.25, {"drop": 2.0, "lean": -0.1, "head": 0.4, "leg_f": 0.6, "knee_f": 0.6, "leg_b": -0.55, "arm_f": 2.8, "elbow_f": 0.2, "wrist": 0.1}],
		[0.34, {"drop": 48.0, "lean": 0.9, "leg_f": 1.1, "knee_f": 1.7, "leg_b": -0.6, "knee_b": 0.6, "arm_f": 0.5, "elbow_f": 0.0, "wrist": -0.1}],
		[0.66, {"drop": 52.0, "lean": 0.94, "leg_f": 1.1, "knee_f": 1.8, "leg_b": -0.6, "knee_b": 0.7, "arm_f": 0.35, "elbow_f": 0.0, "wrist": -0.1}],
		[1.0, {"drop": 14.0, "lean": 0.1, "leg_f": 0.6, "knee_f": 0.6, "leg_b": -0.5, "arm_f": 0.75, "elbow_f": 1.3, "wrist": 0.5}],
	],
	# The uppercut with a bare fist: a dip to the side, the whole leg behind it, and a hand that opens at the top.
	&"f_rise": [
		[0.0, {"drop": 22.0, "lean": 0.2, "leg_f": 0.8, "knee_f": 1.0, "leg_b": -0.5, "arm_f": 0.3, "elbow_f": 1.6, "arm_b": 1.1, "elbow_b": 1.7}],
		[0.24, {"drop": 52.0, "lean": 0.62, "head": -0.3, "leg_f": 1.15, "knee_f": 1.95, "leg_b": -0.35, "knee_b": 1.4, "arm_f": -0.75, "elbow_f": 1.35, "arm_b": 1.3, "elbow_b": 1.6}],
		[0.38, {"drop": 8.0, "lean": 0.1, "leg_f": 0.6, "knee_f": 0.6, "leg_b": -0.55, "arm_f": 1.5, "elbow_f": 1.35, "arm_b": 0.4, "elbow_b": 1.9}],
		[0.52, {"drop": -12.0, "root_y": -14.0, "lean": -0.3, "head": -0.35, "leg_f": 0.25, "knee_f": 0.05, "leg_b": -0.45, "knee_b": 0.05, "arm_f": 2.95, "elbow_f": 0.25, "arm_b": -0.4, "elbow_b": 1.7}],
		[0.72, {"drop": -8.0, "root_y": -8.0, "lean": -0.26, "head": -0.3, "leg_f": 0.3, "knee_f": 0.1, "leg_b": -0.45, "arm_f": 3.05, "elbow_f": 0.15, "arm_b": -0.45, "elbow_b": 1.6}],
		[1.0, {"drop": 14.0, "lean": 0.1, "leg_f": 0.6, "knee_f": 0.6, "leg_b": -0.5, "arm_f": 1.1, "elbow_f": 1.7, "arm_b": 0.8, "elbow_b": 1.8}],
	],
	# The knife uppercut: he sinks with the knife low behind him, drives up from the legs, and ends on his toes with the arm overhead.
	&"n_rise": [
		[0.0, {"drop": 26.0, "lean": 0.35, "leg_f": 0.75, "knee_f": 1.1, "leg_b": -0.35, "knee_b": 0.7, "arm_f": -0.3, "elbow_f": 0.7, "arm_b": 0.9, "elbow_b": 1.4, "wrist": 0.3}],
		[0.19, {"drop": 46.0, "lean": 0.55, "head": -0.2, "leg_f": 1.05, "knee_f": 1.75, "leg_b": -0.25, "knee_b": 1.25, "arm_f": -0.55, "elbow_f": 0.55, "arm_b": 1.2, "elbow_b": 1.2, "wrist": 0.35}],
		[0.29, {"drop": 16.0, "lean": 0.2, "head": -0.15, "leg_f": 0.75, "knee_f": 0.8, "leg_b": -0.5, "knee_b": 0.35, "arm_f": 0.95, "elbow_f": 1.2, "arm_b": 0.1, "elbow_b": 1.7, "wrist": 0.1}],
		[0.46, {"drop": -8.0, "root_y": -8.0, "lean": -0.18, "head": -0.25, "leg_f": 0.3, "knee_f": 0.12, "leg_b": -0.4, "knee_b": 0.1, "arm_f": 2.75, "elbow_f": 0.12, "arm_b": -0.5, "elbow_b": 1.6, "wrist": 0.0}],
		[0.66, {"drop": -6.0, "root_y": -5.0, "lean": -0.22, "head": -0.3, "leg_f": 0.3, "knee_f": 0.12, "leg_b": -0.42, "knee_b": 0.12, "arm_f": 2.95, "elbow_f": 0.1, "arm_b": -0.55, "elbow_b": 1.5, "wrist": 0.1}],
		[1.0, {"drop": 14.0, "lean": 0.1, "leg_f": 0.5, "knee_f": 0.5, "leg_b": -0.45, "knee_b": 0.35, "arm_f": 1.5, "elbow_f": 1.0, "arm_b": 0.8, "elbow_b": 1.2, "wrist": -0.2}],
	],
}


static func has_move(animation: StringName) -> bool:
	return MOVES.has(animation)


static func get_angle(animation: StringName, share: float) -> float:
	return lerpf(MOVES[animation][0], MOVES[animation][1], ease(share, 0.3))


static func get_pose(animation: StringName, share: float) -> PackedFloat32Array:
	if KEYED.has(animation):
		return _get_keyed_pose(animation, share)
	var move: Array = MOVES[animation]
	var angle: float = get_angle(animation, share)
	var reach: float = sin(share * PI)
	var base: Dictionary = {
		"arm_f": PI * 0.5 - angle, "elbow_f": 0.0, "weapon": angle, "lean": 0.22, "leg_f": 0.75, "knee_f": 0.7, "leg_b": -0.75, "knee_b": 0.15,
		"arm_b": -0.6, "elbow_b": 0.9, "drop": 14.0,
	}
	if animation in THRUSTS:
		base.merge({"elbow_f": (1.0 - reach) * 1.4, "arm_f": PI * 0.5 - angle - (1.0 - reach) * 1.0, "lean": 0.12 + reach * 0.25}, true)
	elif animation in TURNING:
		base.merge({"lean": sin(angle) * 0.2, "leg_f": 0.6, "leg_b": -0.6}, true)
	elif animation in [&"f_flurry", &"f_air3"]:
		# Fists so fast that they blur, from the shoulder and from the hip in turn.
		var beat: float = sin(share * PI * (11.0 if animation == &"f_flurry" else 7.0))
		base.merge({"arm_f": 1.0 + beat * 0.72, "elbow_f": 1.05 - beat * 1.05, "arm_b": 1.0 - beat * 0.72, "elbow_b": 1.05 + beat * 1.05}, true)
	elif animation == &"n_flurry":
		var beat: float = sin(share * PI * 9.0)
		base.merge({"arm_f": 0.9 + beat * 0.7, "elbow_f": 0.9 - beat * 0.9, "arm_b": 0.9 - beat * 0.7, "elbow_b": 0.9 + beat * 0.9}, true)
	if String(animation).begins_with("master_"):
		base.merge({"root_y": -64.0 * reach, "leg_f": 1.0, "knee_f": 1.3 * reach, "leg_b": -0.8}, true)
	var from: PackedFloat32Array = Pose.make(base.merged(move[2], true))
	var to: PackedFloat32Array = Pose.make(base.merged(move[3], true))
	return Pose.blend(from, to, ease(share, 0.35))


static func _get_keyed_pose(animation: StringName, share: float) -> PackedFloat32Array:
	var keys: Array = KEYED[animation]
	var next: int = 1
	while next < keys.size() - 1 and share > keys[next][0]:
		next += 1
	var from: Array = keys[next - 1]
	var to: Array = keys[next]
	var way: float = clampf((share - from[0]) / (to[0] - from[0]), 0.0, 1.0)
	return Pose.blend(_make_key(from[1]), _make_key(to[1]), way)


static func _make_key(body: Dictionary) -> PackedFloat32Array:
	var joints: Dictionary = body.duplicate()
	joints.erase("wrist")
	var pose: PackedFloat32Array = Pose.make(joints)
	pose[Pose.WEAPON] = PI * 0.5 - pose[Pose.ARM_F] - pose[Pose.ELBOW_F] - body.get("wrist", 0.0)
	return pose

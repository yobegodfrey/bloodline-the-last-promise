extends SceneTree
## Makes all sound effects from scratch, without samples. Run from the project folder:
## Godot --headless --path . --script res://tools/generate_effects.gd -- <effect> ...    (without names: all)
##
## Each layer is [kind, start, seconds, a, b, volume, extra]:
## boom   a drum-like body falling from pitch a to b, `extra` is how hard it is driven
## noise  hiss between a and b hertz, dying away
## swish  hiss sweeping from a to b hertz that swells and fades, `extra` is how narrow it is
## metal  a ringing piece of steel at pitch a, `extra` is how fast it dies
## wet    irregular tearing between a and b hertz
## voice  a throat gliding from pitch a to b, `extra` picks the vowel
## tone   a clean glide from pitch a to b        grit  the same, overdriven

const Synth: GDScript = preload("res://tools/audio_synth.gd")
const World: GDScript = preload("res://tools/world_sounds.gd")
## Resonances of the mouth for "uh", "ah", "oh", "eh".
const VOWELS: Array = [[600.0, 1050.0, 2400.0], [760.0, 1250.0, 2600.0], [480.0, 850.0, 2400.0], [560.0, 1750.0, 2500.0]]
## Sounds heard again and again come in three takes.
const TAKES: Array[String] = [
	"swing_katana", "swing_katana_heavy", "swing_axe", "swing_axe_heavy", "swing_knives", "swing_knives_heavy", "swing_enemy", "hit_katana", "hit_katana_heavy", "hit_axe", "hit_axe_heavy", "hit_knives",
	"hit_knives_heavy", "hit_pistol", "hit_rifle", "hit_shotgun", "hit_armour", "sever_katana", "sever_axe", "limb_land", "body", "shell", "ricochet", "grunt", "grunt_heavy", "shout", "effort", "hurt", "step", "step_metal",
	"bullet_by", "wood_break", "step_wood", "step_soft", "block", "fall", "pistol", "rifle", "shotgun", "enemy_shot",
]
## Interface sounds stay below the fight.
const QUIET: Dictionary = {
	"sever_katana": 0.8, "limb_land": 0.6, "grunt": 0.62, "grunt_heavy": 0.68, "shout": 0.55, "effort": 0.5, "hurt": 0.85, "fall": 0.75, "swing_katana": 0.62, "swing_katana_heavy": 0.74, "swing_axe": 0.72, "swing_axe_heavy": 0.85, "swing_knives": 0.5, "swing_knives_heavy": 0.62, "swing_enemy": 0.6, "shell": 0.28, "ricochet": 0.4, "tier": 0.6, "tier_up_2": 0.55, "tier_up_3": 0.6, "tier_up_4": 0.7, "milestone": 0.55, "combo_end": 0.55, "combo_break": 0.6, "switch_blade": 0.6, "lift": 0.5, "aim_raise": 0.4, "aim_lock": 0.55, "bullet_by": 0.6, "perfect": 0.7, "note_open": 0.55, "body": 0.8, "stinger": 0.8, "evade": 0.7,
	"ui_move": 0.35, "ui_accept": 0.45, "blip": 0.3, "page": 0.5, "pickup": 0.6, "checkpoint": 0.7, "warning": 0.5, "alert": 0.6, "denied": 0.45, "steam": 0.7, "alarm": 0.6,
}
## Size of the room around a sound, and how much of it is heard.
const ROOMS: Dictionary = {
	"finish_katana": [0.8, 0.6], "finish_cut": [0.7, 0.5], "finish_axe": [0.8, 0.6], "finish_cross": [0.8, 0.6], "finish_fell": [0.8, 0.6], "sever_katana": [0.7, 0.45], "sever_axe": [0.6, 0.4], "finish_knives": [0.6, 0.45], "finish_wall": [0.7, 0.5], "finish_pistol": [1.0, 0.8], "finish_rifle": [0.9, 0.7], "finish_shotgun": [1.0, 0.9], "slam_body": [0.7, 0.45], "launch": [0.4, 0.2], "ricochet": [0.6, 0.5],
	"pistol": [0.8, 0.55], "rifle": [0.7, 0.5], "shotgun": [0.9, 0.7], "enemy_shot": [0.8, 0.45], "explosion": [1.0, 0.8], "slam": [0.8, 0.5], "crash": [0.8, 0.6], "roar": [0.8, 0.6],
	"milestone": [0.8, 0.5], "tier_up_4": [0.9, 0.6], "perfect": [0.9, 0.7], "drum_hit": [0.6, 0.4], "wood_break": [0.5, 0.3],
	"boss_fall": [0.9, 0.7], "stinger": [0.9, 0.7], "fury": [0.8, 0.6], "impact": [0.7, 0.45], "door": [0.7, 0.5], "train": [0.8, 0.4], "guard_break": [0.6, 0.4], "shout": [0.5, 0.25], "zap": [0.5, 0.3],
}
const SOUNDS: Dictionary = {
	# Air. Steel sings, the axe groans, knives only whisper.
	"swing_katana": [["swish", 0.0, 0.16, 1300, 5200, 1.0, 1.8], ["metal", 0.02, 0.14, 2900, 0, 0.05, 18.0]],
	"swing_katana_heavy": [["swish", 0.0, 0.26, 700, 4600, 1.0, 1.7], ["metal", 0.03, 0.3, 2300, 0, 0.09, 11.0]],
	"swing_axe": [["swish", 0.0, 0.26, 260, 1300, 1.0, 1.2], ["boom", 0.02, 0.16, 120, 70, 0.3, 1.4]],
	"swing_axe_heavy": [["swish", 0.0, 0.38, 170, 1050, 1.0, 1.1], ["swish", 0.05, 0.28, 900, 2300, 0.3, 1.5], ["boom", 0.04, 0.26, 105, 52, 0.45, 1.6]],
	"swing_knives": [["swish", 0.0, 0.08, 2400, 7600, 1.0, 2.0]],
	"swing_knives_heavy": [["swish", 0.0, 0.08, 2000, 7000, 1.0, 1.9], ["swish", 0.06, 0.1, 2600, 8200, 0.9, 1.9]],
	"swing_enemy": [["swish", 0.0, 0.2, 500, 2200, 1.0, 1.2]],
	"hit_katana_heavy": [["noise", 0.0, 0.08, 2400, 14000, 1.6, 0], ["wet", 0.01, 0.34, 600, 5200, 1.0, 0], ["metal", 0.0, 0.7, 1420, 0, 0.24, 5.5], ["boom", 0.0, 0.34, 210, 46, 1.3, 3.2]],
	"hit_axe_heavy": [["noise", 0.0, 0.09, 700, 9000, 1.6, 0], ["wet", 0.01, 0.42, 200, 2600, 1.2, 0], ["noise", 0.05, 0.05, 1300, 5000, 0.8, 0], ["noise", 0.09, 0.04, 1500, 5000, 0.5, 0], ["boom", 0.0, 0.6, 170, 32, 1.6, 4.4]],
	"hit_knives_heavy": [["noise", 0.0, 0.04, 3000, 14000, 1.4, 0], ["wet", 0.0, 0.16, 900, 6000, 0.9, 0], ["noise", 0.07, 0.04, 3000, 14000, 1.2, 0], ["wet", 0.07, 0.2, 800, 5000, 1.0, 0], ["boom", 0.0, 0.22, 260, 70, 1.0, 2.6]],
	"hit_pistol": [["noise", 0.0, 0.03, 1800, 10000, 0.9, 0], ["wet", 0.0, 0.14, 600, 3600, 0.8, 0], ["boom", 0.0, 0.18, 250, 66, 1.0, 2.4]],
	"hit_rifle": [["noise", 0.0, 0.025, 2200, 12000, 1.0, 0], ["wet", 0.0, 0.1, 900, 4600, 0.8, 0], ["boom", 0.0, 0.12, 290, 90, 0.8, 2.2]],
	"hit_shotgun": [["noise", 0.0, 0.06, 900, 9000, 1.3, 0], ["wet", 0.0, 0.36, 250, 4200, 1.2, 0], ["boom", 0.0, 0.42, 190, 38, 1.4, 3.8]],
	"hit_armour": [["metal", 0.0, 0.5, 640, 0, 0.8, 7.5], ["noise", 0.0, 0.04, 2000, 11000, 1.0, 0], ["boom", 0.0, 0.18, 210, 84, 0.7, 2.2]],
	"ricochet": [["metal", 0.0, 0.3, 2700, 0, 0.5, 12.0], ["tone", 0.01, 0.34, 3100, 1500, 0.25, 0], ["noise", 0.0, 0.02, 3000, 12000, 0.7, 0]],
	"shell": [["metal", 0.0, 0.1, 3400, 0, 0.7, 30.0], ["metal", 0.13, 0.1, 3700, 0, 0.45, 34.0], ["metal", 0.22, 0.08, 3550, 0, 0.3, 38.0]],
	# In the air and back down.
	"launch": [["boom", 0.0, 0.34, 70, 210, 1.0, 2.4], ["swish", 0.0, 0.4, 400, 3600, 0.8, 1.2], ["noise", 0.0, 0.05, 1000, 8000, 0.8, 0]],
	"body": [["boom", 0.0, 0.26, 140, 44, 1.1, 2.6], ["noise", 0.0, 0.14, 180, 2200, 0.7, 0], ["noise", 0.09, 0.1, 200, 1800, 0.35, 0]],
	"slam_body": [["boom", 0.0, 0.8, 160, 28, 1.6, 4.6], ["noise", 0.0, 0.16, 250, 9000, 1.2, 0], ["wet", 0.02, 0.4, 200, 2800, 0.7, 0], ["noise", 0.1, 0.4, 100, 1400, 0.6, 0]],
	"tier": [["grit", 0.0, 0.4, 146.8, 146.8, 0.5, 0], ["grit", 0.0, 0.4, 220.0, 220.0, 0.4, 0], ["noise", 0.0, 0.25, 4000, 14000, 0.3, 0]],
	# The string of hits: higher chords, a round number, a good end and a bad one.
	"tier_up_2": [["grit", 0.05, 0.5, 293.7, 293.7, 0.4, 0], ["grit", 0.05, 0.5, 440.0, 440.0, 0.3, 0]],
	"tier_up_3": [["grit", 0.05, 0.6, 349.2, 349.2, 0.4, 0], ["grit", 0.05, 0.6, 523.3, 523.3, 0.35, 0], ["boom", 0.0, 0.4, 140, 40, 0.8, 3.0]],
	"tier_up_4": [["grit", 0.05, 0.9, 440.0, 440.0, 0.4, 0], ["grit", 0.05, 0.9, 659.3, 659.3, 0.35, 0], ["grit", 0.17, 0.8, 880.0, 880.0, 0.25, 0], ["boom", 0.0, 0.7, 130, 32, 1.1, 4.0], ["noise", 0.0, 0.5, 5000, 15000, 0.4, 0]],
	"milestone": [["metal", 0.0, 0.6, 1175, 0, 0.4, 6.0], ["metal", 0.09, 0.8, 1568, 0, 0.4, 5.0], ["boom", 0.0, 0.3, 160, 50, 0.7, 2.4]],
	"combo_end": [["grit", 0.0, 0.26, 293.7, 293.7, 0.35, 0], ["grit", 0.12, 0.5, 220.0, 220.0, 0.4, 0], ["boom", 0.12, 0.3, 120, 48, 0.8, 2.6]],
	"combo_break": [["wet", 0.0, 0.3, 2500, 12000, 0.6, 0], ["grit", 0.0, 0.5, 196.0, 82.0, 0.4, 0], ["boom", 0.0, 0.3, 200, 44, 0.8, 2.4]],
	"switch_blade": [["metal", 0.0, 0.32, 2600, 0, 0.35, 9.0], ["swish", 0.0, 0.14, 1800, 6400, 0.8, 1.9]],
	# Things that are thrown, dropped and broken.
	"lift": [["swish", 0.0, 0.2, 300, 1300, 0.7, 1.2], ["boom", 0.0, 0.1, 180, 110, 0.5, 1.6]],
	"throw": [["swish", 0.0, 0.3, 280, 1900, 1.0, 1.2], ["voice", 0.0, 0.16, 150, 120, 0.4, 0]],
	"wood_break": [["noise", 0.0, 0.05, 900, 9000, 1.4, 0], ["wet", 0.0, 0.45, 700, 5200, 1.1, 0], ["boom", 0.0, 0.3, 230, 60, 1.1, 2.8], ["noise", 0.1, 0.05, 1200, 6000, 0.6, 0]],
	"drum_hit": [["metal", 0.0, 0.7, 260, 0, 0.7, 5.5], ["metal", 0.0, 0.4, 610, 0, 0.35, 9.0], ["boom", 0.0, 0.4, 150, 52, 1.1, 2.8]],
	"rope_snap": [["noise", 0.0, 0.03, 1500, 11000, 1.2, 0], ["swish", 0.03, 0.35, 2600, 500, 0.6, 1.4]],
	# A gun that has found its aim, and a bullet that has not found him.
	"aim_raise": [["noise", 0.0, 0.03, 1500, 7000, 0.5, 0], ["metal", 0.0, 0.1, 1750, 0, 0.4, 26.0]],
	"aim_lock": [["tone", 0.0, 0.07, 1480, 1480, 0.45, 0], ["tone", 0.09, 0.1, 1980, 1980, 0.45, 0], ["metal", 0.0, 0.08, 2300, 0, 0.3, 30.0]],
	"bullet_by": [["swish", 0.0, 0.2, 7000, 1500, 1.0, 2.4], ["tone", 0.0, 0.16, 2600, 1300, 0.12, 0]],
	"perfect": [["tone", 0.0, 0.5, 1174.7, 1174.7, 0.25, 0], ["tone", 0.06, 0.6, 1760.0, 1760.0, 0.22, 0], ["swish", 0.0, 0.5, 500, 3800, 0.8, 1.3]],
	"note_open": [["swish", 0.0, 0.3, 900, 4200, 0.9, 1.1], ["noise", 0.24, 0.05, 500, 4000, 0.6, 0], ["boom", 0.24, 0.14, 180, 80, 0.5, 1.8]],
	# One finisher for each weapon.
	"finish_katana": [["swish", 0.0, 0.34, 900, 7200, 1.0, 2.2], ["metal", 0.04, 1.3, 2050, 0, 0.4, 2.6], ["boom", 0.0, 0.2, 200, 80, 0.6, 2.0]],
	"finish_cut": [["noise", 0.0, 0.08, 2400, 14000, 1.6, 0], ["wet", 0.0, 0.6, 500, 6000, 1.3, 0], ["boom", 0.02, 0.6, 180, 36, 1.4, 3.8]],
	"finish_axe": [["noise", 0.0, 0.1, 600, 9000, 1.8, 0], ["wet", 0.0, 0.6, 160, 2400, 1.5, 0], ["noise", 0.05, 0.04, 1400, 6000, 1.0, 0], ["noise", 0.1, 0.05, 1200, 5000, 0.8, 0], ["boom", 0.0, 1.0, 150, 26, 1.9, 5.4]],
	"finish_cross": [["swish", 0.0, 0.2, 1200, 8200, 0.9, 2.2], ["noise", 0.02, 0.06, 2600, 14000, 1.5, 0], ["wet", 0.03, 0.55, 450, 5600, 1.3, 0], ["metal", 0.02, 1.1, 1740, 0, 0.32, 3.0], ["boom", 0.03, 0.6, 165, 34, 1.4, 3.8]],
	"finish_fell": [["swish", 0.0, 0.14, 200, 1500, 0.6, 1.1], ["noise", 0.02, 0.09, 500, 8000, 1.8, 0], ["wet", 0.02, 0.7, 140, 2200, 1.6, 0], ["noise", 0.08, 0.05, 1200, 5200, 1.0, 0], ["noise", 0.15, 0.05, 1000, 4600, 0.7, 0], ["boom", 0.02, 1.1, 135, 24, 2.0, 5.6]],
	# Something comes off: the sword leaves a ringing edge and a moment of silence, the axe goes through bone.
	"sever_katana": [["noise", 0.0, 0.035, 4200, 15000, 1.4, 0], ["metal", 0.0, 0.9, 2480, 0, 0.34, 3.6], ["swish", 0.0, 0.16, 2400, 8600, 0.8, 2.3], ["wet", 0.1, 0.34, 700, 6200, 0.9, 0]],
	"sever_axe": [["noise", 0.0, 0.08, 500, 7000, 1.6, 0], ["noise", 0.035, 0.03, 1700, 6500, 1.3, 0], ["noise", 0.075, 0.035, 1400, 5600, 1.1, 0], ["noise", 0.12, 0.03, 1900, 6000, 0.7, 0], ["wet", 0.03, 0.5, 180, 2400, 1.4, 0], ["boom", 0.0, 0.55, 150, 30, 1.7, 4.6]],
	"limb_land": [["boom", 0.0, 0.16, 170, 62, 1.0, 2.2], ["wet", 0.0, 0.16, 250, 2400, 0.7, 0], ["noise", 0.05, 0.07, 250, 1800, 0.4, 0]],
	"finish_knives": [["noise", 0.0, 0.04, 3000, 14000, 1.5, 0], ["wet", 0.0, 0.3, 700, 6500, 1.3, 0], ["metal", 0.0, 0.5, 2600, 0, 0.25, 6.0], ["wet", 0.22, 0.4, 400, 3600, 0.8, 0], ["boom", 0.0, 0.4, 220, 48, 1.2, 3.2]],
	"finish_wall": [["noise", 0.0, 0.07, 700, 8000, 1.7, 0], ["wet", 0.0, 0.5, 300, 3200, 1.2, 0], ["noise", 0.05, 0.05, 1100, 5200, 0.9, 0], ["boom", 0.0, 0.9, 170, 30, 1.8, 4.8], ["metal", 0.02, 0.4, 310, 0, 0.2, 8.0]],
	"finish_pistol": [["noise", 0.0, 0.035, 1200, 15000, 1.7, 0], ["boom", 0.0, 0.5, 300, 40, 1.5, 4.6], ["noise", 0.01, 0.9, 120, 2400, 0.8, 0], ["wet", 0.02, 0.4, 500, 4200, 0.8, 0]],
	"finish_rifle": [["noise", 0.0, 0.03, 1600, 15000, 1.6, 0], ["boom", 0.0, 0.34, 340, 52, 1.3, 4.2], ["noise", 0.01, 0.7, 180, 3200, 0.8, 0], ["wet", 0.02, 0.34, 600, 4600, 0.9, 0]],
	"finish_shotgun": [["noise", 0.0, 0.09, 500, 15000, 1.8, 0], ["boom", 0.0, 1.2, 180, 24, 2.0, 6.0], ["noise", 0.01, 1.4, 60, 1800, 1.2, 0], ["wet", 0.03, 0.7, 250, 4200, 1.3, 0]],
	# Blades and blows: air, contact, body, and something that gives way.
	"hit_katana": [["noise", 0.0, 0.06, 2800, 14000, 1.5, 0], ["wet", 0.01, 0.2, 700, 4200, 0.6, 0], ["metal", 0.0, 0.4, 1650, 0, 0.16, 9.0], ["boom", 0.0, 0.22, 230, 62, 1.0, 2.4]],
	"hit_axe": [["noise", 0.0, 0.07, 1200, 9000, 1.4, 0], ["wet", 0.015, 0.26, 250, 2200, 0.8, 0], ["noise", 0.04, 0.05, 1500, 4000, 0.45, 0], ["boom", 0.0, 0.38, 190, 42, 1.3, 3.2]],
	"hit_knives": [["noise", 0.0, 0.045, 3000, 14000, 1.4, 0], ["wet", 0.005, 0.12, 900, 5200, 0.7, 0], ["boom", 0.0, 0.14, 290, 90, 0.85, 2.2]],
	"hit_fury": [["noise", 0.0, 0.16, 1200, 12000, 0.7, 0], ["tone", 0.0, 0.5, 880, 220, 0.35, 0], ["metal", 0.0, 0.7, 980, 0, 0.3, 5.0], ["boom", 0.0, 0.4, 240, 44, 1.2, 3.4]],
	# Under every blow that sends someone flying.
	"impact": [["boom", 0.0, 0.62, 170, 33, 1.3, 3.8], ["noise", 0.0, 0.1, 500, 6000, 0.6, 0], ["noise", 0.05, 0.4, 120, 900, 0.45, 0]],
	"block": [["metal", 0.0, 0.45, 890, 0, 0.7, 7.0], ["noise", 0.0, 0.04, 2500, 12000, 0.7, 0], ["boom", 0.0, 0.14, 260, 110, 0.6, 2.0]],
	"guard_break": [["metal", 0.0, 0.8, 520, 0, 0.7, 4.0], ["noise", 0.0, 0.3, 900, 9000, 0.7, 0], ["boom", 0.0, 0.42, 210, 45, 1.1, 3.0]],
	"evade": [["swish", 0.0, 0.3, 600, 5200, 0.9, 1.5], ["tone", 0.03, 0.34, 880, 1320, 0.16, 0]],
	"stamp": [["boom", 0.0, 0.3, 180, 52, 1.0, 2.6], ["noise", 0.0, 0.06, 700, 5000, 0.5, 0]],
	# Guns: crack, body, and the street answering.
	"pistol": [["noise", 0.0, 0.035, 1200, 15000, 1.5, 0], ["boom", 0.0, 0.3, 340, 46, 1.35, 4.2], ["noise", 0.01, 0.55, 160, 2600, 0.7, 0], ["metal", 0.06, 0.09, 1900, 0, 0.12, 30.0], ["noise", 0.07, 0.03, 1800, 8000, 0.25, 0]],
	"rifle": [["noise", 0.0, 0.028, 1700, 15000, 1.5, 0], ["boom", 0.0, 0.22, 420, 58, 1.2, 4.0], ["noise", 0.008, 0.4, 200, 3600, 0.7, 0], ["metal", 0.04, 0.06, 2400, 0, 0.09, 40.0]],
	"shotgun": [["noise", 0.0, 0.06, 700, 14000, 1.4, 0], ["boom", 0.0, 0.5, 210, 34, 1.4, 4.4], ["noise", 0.01, 0.8, 90, 1700, 0.8, 0], ["metal", 0.44, 0.09, 1300, 0, 0.16, 30.0], ["noise", 0.44, 0.05, 1200, 7000, 0.3, 0], ["metal", 0.56, 0.1, 950, 0, 0.2, 26.0], ["noise", 0.56, 0.06, 900, 6000, 0.35, 0]],
	"enemy_shot": [["noise", 0.0, 0.03, 1200, 12000, 1.1, 0], ["boom", 0.0, 0.18, 270, 56, 1.0, 3.0], ["noise", 0.01, 0.36, 200, 2000, 0.5, 0]],
	"empty": [["metal", 0.0, 0.07, 2100, 0, 0.6, 40.0], ["noise", 0.0, 0.015, 2500, 9000, 0.4, 0]],
	"reload": [["noise", 0.0, 0.05, 900, 5000, 0.5, 0], ["metal", 0.0, 0.1, 1150, 0, 0.4, 30.0], ["swish", 0.08, 0.12, 900, 2400, 0.3, 1.5], ["metal", 0.22, 0.12, 1700, 0, 0.55, 26.0], ["noise", 0.22, 0.04, 1500, 8000, 0.7, 0], ["boom", 0.22, 0.07, 300, 160, 0.5, 1.6]],
	"explosion": [["noise", 0.0, 0.14, 300, 13000, 1.3, 0], ["boom", 0.0, 1.3, 130, 24, 1.6, 5.0], ["noise", 0.02, 1.7, 40, 900, 1.2, 0], ["wet", 0.25, 1.1, 500, 5000, 0.3, 0]],
	# Throats.
	"grunt": [["voice", 0.0, 0.22, 175, 118, 1.0, 0], ["noise", 0.0, 0.1, 400, 2600, 0.18, 0]],
	"grunt_heavy": [["voice", 0.0, 0.34, 108, 70, 1.0, 2], ["noise", 0.0, 0.16, 300, 1800, 0.2, 0]],
	"shout": [["voice", 0.0, 0.26, 165, 235, 1.0, 1], ["noise", 0.0, 0.14, 700, 3600, 0.16, 0]],
	"effort": [["voice", 0.0, 0.2, 128, 98, 0.9, 0], ["noise", 0.0, 0.16, 600, 3200, 0.3, 0]],
	"hurt": [["voice", 0.0, 0.28, 152, 92, 0.8, 1], ["boom", 0.0, 0.2, 200, 60, 1.0, 2.4], ["noise", 0.0, 0.04, 800, 6000, 0.5, 0]],
	"fall": [["voice", 0.0, 0.42, 172, 82, 0.8, 2], ["boom", 0.3, 0.24, 130, 46, 1.0, 2.4], ["noise", 0.3, 0.12, 200, 2400, 0.6, 0]],
	"roar": [["voice", 0.0, 1.15, 84, 56, 1.0, 1], ["voice", 0.02, 1.1, 126, 80, 0.6, 2], ["grit", 0.0, 1.0, 62, 44, 0.35, 0], ["noise", 0.0, 0.9, 250, 2600, 0.25, 0]],
	"boss_fall": [["voice", 0.0, 0.9, 118, 48, 0.9, 1], ["boom", 0.66, 1.1, 120, 26, 1.5, 4.2], ["noise", 0.66, 0.6, 60, 1500, 0.8, 0], ["metal", 0.66, 1.6, 196, 0, 0.25, 2.0]],
	# Weight.
	"slam": [["boom", 0.0, 0.8, 140, 28, 1.5, 4.4], ["noise", 0.0, 0.5, 60, 1600, 0.9, 0], ["wet", 0.06, 0.4, 600, 4000, 0.35, 0]],
	"step": [["boom", 0.0, 0.07, 180, 85, 0.6, 1.4], ["noise", 0.0, 0.05, 500, 3800, 0.5, 0], ["noise", 0.035, 0.05, 900, 5000, 0.25, 0]],
	"step_metal": [["metal", 0.0, 0.22, 430, 0, 0.5, 16.0], ["noise", 0.0, 0.04, 900, 6000, 0.5, 0], ["boom", 0.0, 0.07, 200, 110, 0.5, 1.4]],
	"step_wood": [["boom", 0.0, 0.1, 270, 135, 0.9, 1.6], ["noise", 0.0, 0.04, 500, 3000, 0.4, 0]],
	"step_soft": [["noise", 0.0, 0.09, 200, 1500, 0.6, 0], ["boom", 0.0, 0.07, 120, 70, 0.5, 1.2]],
	"land": [["boom", 0.0, 0.2, 170, 52, 1.0, 2.2], ["noise", 0.0, 0.12, 250, 3000, 0.6, 0]],
	# Fury.
	"fury_ready": [["metal", 0.0, 1.0, 440, 0, 0.35, 3.0], ["tone", 0.0, 0.5, 440, 440, 0.25, 0], ["tone", 0.1, 0.5, 660, 660, 0.25, 0], ["tone", 0.2, 0.9, 880, 880, 0.3, 0], ["swish", 0.0, 0.7, 700, 6000, 0.3, 1.2]],
	"fury": [["boom", 0.0, 1.1, 190, 28, 1.4, 4.0], ["swish", 0.0, 1.0, 300, 6500, 0.8, 1.0], ["voice", 0.05, 0.8, 112, 150, 0.7, 1], ["metal", 0.0, 1.2, 660, 0, 0.25, 2.5], ["grit", 0.0, 0.9, 60, 240, 0.25, 0]],
	"denied": [["grit", 0.0, 0.09, 150, 140, 0.4, 0], ["grit", 0.11, 0.1, 118, 108, 0.4, 0]],
	# A guitar slammed into the ground at the start of a fight.
	"stinger": [["boom", 0.0, 0.9, 150, 36, 1.2, 3.6], ["grit", 0.0, 1.3, 73.4, 73.0, 0.4, 0], ["grit", 0.0, 1.3, 110.0, 109.5, 0.35, 0], ["grit", 0.01, 1.2, 146.8, 146.0, 0.22, 0], ["noise", 0.0, 1.0, 3000, 14000, 0.4, 0]],
	# Signals.
	"alert": [["tone", 0.0, 0.1, 500, 520, 0.4, 0], ["tone", 0.09, 0.16, 760, 780, 0.4, 0]],
	"warning": [["tone", 0.0, 0.13, 1050, 1000, 0.4, 0], ["metal", 0.0, 0.14, 1575, 0, 0.12, 18.0]],
	"pickup": [["tone", 0.0, 0.12, 660, 660, 0.4, 0], ["tone", 0.08, 0.24, 990, 990, 0.4, 0], ["metal", 0.0, 0.3, 1320, 0, 0.12, 9.0]],
	"checkpoint": [["tone", 0.0, 0.5, 294, 294, 0.3, 0], ["tone", 0.12, 0.5, 440, 440, 0.3, 0], ["tone", 0.24, 0.9, 587, 587, 0.3, 0], ["metal", 0.24, 1.0, 587, 0, 0.12, 3.0]],
	"ui_move": [["boom", 0.0, 0.05, 620, 430, 0.6, 1.2]],
	"ui_accept": [["boom", 0.0, 0.1, 430, 200, 0.8, 1.8], ["metal", 0.0, 0.16, 1250, 0, 0.2, 18.0]],
	"blip": [["boom", 0.0, 0.035, 380, 300, 0.5, 1.2]],
	"page": [["swish", 0.0, 0.24, 1800, 5200, 0.9, 1.1]],
	"alarm": [["grit", 0.0, 0.32, 720, 980, 0.25, 0], ["grit", 0.36, 0.32, 720, 980, 0.25, 0], ["grit", 0.72, 0.4, 720, 980, 0.25, 0]],
	# Things.
	"door": [["boom", 0.0, 0.5, 170, 40, 1.3, 3.4], ["noise", 0.0, 0.1, 700, 7000, 0.9, 0], ["wet", 0.03, 0.4, 500, 4500, 0.7, 0], ["metal", 0.14, 0.4, 420, 0, 0.25, 8.0]],
	"knock": [["boom", 0.0, 0.12, 210, 120, 1.0, 2.0], ["boom", 0.25, 0.12, 210, 120, 1.0, 2.0], ["boom", 0.5, 0.13, 195, 108, 1.1, 2.0], ["noise", 0.0, 0.02, 600, 3000, 0.3, 0], ["noise", 0.25, 0.02, 600, 3000, 0.3, 0], ["noise", 0.5, 0.02, 600, 3000, 0.3, 0]],
	"power_down": [["grit", 0.0, 1.0, 180, 28, 0.4, 0], ["boom", 0.0, 0.2, 240, 60, 0.7, 2.0]],
	"unlock": [["metal", 0.0, 0.12, 1050, 0, 0.6, 24.0], ["metal", 0.18, 0.3, 560, 0, 0.7, 12.0], ["boom", 0.18, 0.2, 180, 70, 0.7, 2.0]],
	"tyres": [["swish", 0.0, 0.9, 1100, 1700, 0.9, 3.0], ["grit", 0.0, 0.8, 760, 520, 0.12, 0], ["noise", 0.0, 0.7, 300, 2000, 0.3, 0]],
	"crash": [["boom", 0.0, 0.7, 150, 32, 1.4, 4.0], ["noise", 0.0, 0.4, 500, 11000, 0.9, 0], ["metal", 0.02, 0.9, 340, 0, 0.45, 5.0], ["wet", 0.12, 0.8, 2500, 12000, 0.45, 0]],
	"steam": [["noise", 0.0, 1.0, 2200, 12000, 0.9, 0], ["swish", 0.0, 0.8, 3000, 5000, 0.4, 1.0]],
	"zap": [["wet", 0.0, 0.5, 1500, 12000, 0.9, 0], ["grit", 0.0, 0.42, 900, 130, 0.3, 0], ["boom", 0.0, 0.16, 300, 70, 0.7, 2.6]],
	"splash": [["noise", 0.0, 0.7, 300, 6000, 0.8, 0], ["boom", 0.0, 0.3, 240, 60, 0.9, 2.0], ["wet", 0.12, 0.7, 1200, 7000, 0.6, 0]],
	"wheel": [["metal", 0.0, 0.07, 1500, 0, 0.5, 34.0], ["metal", 0.1, 0.07, 1500, 0, 0.5, 34.0], ["metal", 0.22, 0.07, 1500, 0, 0.5, 34.0], ["metal", 0.36, 0.07, 1500, 0, 0.5, 34.0], ["metal", 0.54, 0.07, 1500, 0, 0.5, 34.0], ["metal", 0.78, 0.07, 1500, 0, 0.5, 34.0], ["metal", 1.1, 0.2, 1800, 0, 0.7, 14.0]],
	"train": [["noise", 0.0, 2.6, 40, 700, 1.2, 0], ["grit", 0.0, 2.4, 58, 44, 0.3, 0], ["metal", 0.5, 0.3, 410, 0, 0.35, 12.0], ["metal", 0.72, 0.3, 410, 0, 0.35, 12.0], ["metal", 1.3, 0.3, 410, 0, 0.35, 12.0], ["metal", 1.52, 0.3, 410, 0, 0.35, 12.0], ["swish", 0.0, 2.5, 500, 2200, 0.5, 1.2]],
	"whoosh": [["swish", 0.0, 0.42, 250, 2600, 1.0, 1.1], ["boom", 0.22, 0.22, 120, 50, 0.6, 2.0]],
}
const LOOPS: Array[String] = ["rain", "crowd", "fire", "water", "hum", "engine"]

var s: RefCounted = Synth.new()


func _initialize() -> void:
	s.rate = 44100
	var wanted: PackedStringArray = OS.get_cmdline_user_args()
	var recipes: Dictionary = SOUNDS.merged(World.SOUNDS)
	for id: String in recipes:
		if wanted.is_empty() or id in wanted:
			for take: int in 3 if id in TAKES or id in World.TAKES else 1:
				s.rng.seed = hash(id) + take * 977
				_make(id, take)
	s.rate = 32000
	for id: String in LOOPS:
		if wanted.is_empty() or id in wanted:
			s.rng.seed = hash(id)
			_make_loop(id)
	for id: String in World.BEDS:
		if wanted.is_empty() or id in wanted:
			s.rng.seed = hash(id)
			_make_loop(id)
	quit()


func _make(id: String, take: int) -> void:
	var layers: Array = SOUNDS.get(id, World.SOUNDS.get(id, []))
	var rooms: Dictionary = ROOMS.merged(World.ROOMS)
	if id.ends_with("_far") or id in ["foghorn", "gull", "crow", "bird_call", "rubble"] or id.begins_with("sign_"):
		rooms[id] = World.FAR_ROOM if not id.begins_with("sign_") else [0.9, 0.7]
	var seconds: float = 0.0
	for layer: Array in layers:
		seconds = maxf(seconds, layer[1] + layer[2])
	var room: Array = rooms.get(id, [0.25, 0.14])
	s.begin_seconds(seconds + (0.7 * room[0] if rooms.has(id) else 0.06))
	s.beat = 1.0
	# Other takes are a little higher or lower and not quite as long.
	var shift: float = [1.0, 0.93, 1.07][take]
	for layer: Array in layers:
		s.mix(_get_layer(layer, shift), layer[1] * lerpf(1.0, shift, 0.4), layer[5] * (1.0 if take == 0 else s.rng.randf_range(0.8, 1.15)), 0.0)
	if rooms.has(id):
		s.add_room(room[1], room[0], false)
	var loudest: float = 0.0001
	for value: float in s.left:
		loudest = maxf(loudest, absf(value))
	# Pushed into a soft ceiling: short sounds need body, not just a tall first peak.
	var peak: float = 0.94 * float(QUIET.get(id, World.QUIET.get(id, 1.0)))
	for i: int in s.frames:
		s.left[i] = tanh(s.left[i] / loudest * 1.9) / tanh(1.9) * peak * minf((s.frames - i) / 400.0, 1.0)
	s.save("res://assets/sound_effects/%s%s.res" % [id, "" if take == 0 else "_%d" % (take + 1)], false, false)


func _get_layer(layer: Array, shift: float) -> PackedFloat32Array:
	var seconds: float = layer[2]
	var a: float = layer[3] * shift
	var b: float = layer[4] * shift
	match layer[0]:
		"boom":
			return s._sweep(seconds, a, b, 9.0 / seconds, 5.0 / seconds, layer[6])
		"noise":
			return s._noise(seconds, a, b, 5.0 / seconds)
		"metal":
			return s._bell(seconds, a, layer[6])
		"swish":
			return _swish(seconds, a, b, layer[6])
		"wet":
			return _tear(seconds, a, b)
		"voice":
			return _voice(seconds, a, b, VOWELS[int(layer[6])], shift)
	var result: PackedFloat32Array = []
	result.resize(int(seconds * s.rate))
	var phase: float = 0.0
	for i: int in result.size():
		var share: float = float(i) / result.size()
		phase += TAU * lerpf(a, b, sqrt(share)) / s.rate
		result[i] = (sin(phase) if layer[0] == "tone" else tanh(3.0 * sin(phase) + sin(phase * 0.5))) * minf(i / 60.0, 1.0) * pow(1.0 - share, 1.7)
	return result


## Hiss through a moving, resonant filter, louder in the middle.
func _swish(seconds: float, from: float, to: float, narrow: float) -> PackedFloat32Array:
	var result: PackedFloat32Array = []
	result.resize(int(seconds * s.rate))
	var low: float = 0.0
	var band: float = 0.0
	for i: int in result.size():
		var share: float = float(i) / result.size()
		var tune: float = 2.0 * sin(PI * minf(from * pow(to / from, sin(share * PI * 0.75)), s.rate * 0.16) / s.rate)
		low += tune * band
		var high: float = s.rng.randf_range(-1.0, 1.0) - low - band / narrow
		band += tune * high
		result[i] = band * pow(sin(share * PI), 1.6)
	return s._level(result, 0.95)


## Many tiny bursts, as when cloth, flesh or wood gives way.
func _tear(seconds: float, low: float, high: float) -> PackedFloat32Array:
	var result: PackedFloat32Array = []
	result.resize(int(seconds * s.rate))
	var force: float = 1.0
	for i: int in result.size():
		if s.rng.randf() < 130.0 / s.rate:
			force = s.rng.randf_range(0.3, 1.0)
		force *= 1.0 - 210.0 / s.rate
		result[i] = s.rng.randf_range(-1.0, 1.0) * force
	s._low_pass(result, high)
	s._high_pass(result, low)
	for i: int in result.size():
		result[i] *= pow(1.0 - float(i) / result.size(), 1.5)
	return s._level(result, 0.95)


## Pulses from the vocal cords, shaped by three resonances of the mouth.
func _voice(seconds: float, from: float, to: float, vowel: Array, shift: float) -> PackedFloat32Array:
	var result: PackedFloat32Array = []
	result.resize(int(seconds * s.rate))
	var lows: PackedFloat32Array = [0.0, 0.0, 0.0]
	var bands: PackedFloat32Array = [0.0, 0.0, 0.0]
	var tunes: PackedFloat32Array = []
	for k: int in 3:
		tunes.append(2.0 * sin(PI * vowel[k] * lerpf(1.0, shift, 0.6) / s.rate))
	var phase: float = 0.0
	var roughness: float = 0.0
	for i: int in result.size():
		var share: float = float(i) / result.size()
		roughness += (s.rng.randf_range(-1.0, 1.0) - roughness) * 0.02
		phase = fposmod(phase + lerpf(from, to, share) * (1.0 + roughness * 0.9) / s.rate, 1.0)
		var source: float = pow(1.0 - phase, 3.0) * 2.0 - 0.5 + s.rng.randf_range(-0.22, 0.22)
		var value: float = 0.0
		for k: int in 3:
			lows[k] += tunes[k] * bands[k]
			bands[k] += tunes[k] * (source - lows[k] - bands[k] * 0.16)
			value += bands[k] * [1.0, 0.7, 0.35][k]
		result[i] = tanh(value * 0.9) * minf(share / 0.08, 1.0) * pow(1.0 - share, 0.8)
	return s._level(result, 0.95)


# --- Ambience. The end is blended into the start.

func _make_loop(id: String) -> void:
	var seconds: float = World.BEDS[id][0] if World.BEDS.has(id) else {"rain": 6.0, "crowd": 8.0, "fire": 6.0, "water": 6.0, "hum": 4.0, "engine": 4.0}[id]
	var total: int = int(seconds * s.rate)
	var seam: int = int(total * 0.12)
	var sides: Array[PackedFloat32Array] = []
	for side: int in 2:
		var raw: PackedFloat32Array = _get_ambience(id, float(total + seam) / s.rate, side)
		raw.resize(total + seam)
		var line: PackedFloat32Array = raw.slice(0, total)
		for i: int in seam:
			var blend: float = float(i) / seam
			line[i] = raw[i] * sqrt(blend) + raw[total + i] * sqrt(1.0 - blend)
		sides.append(line)
	s.begin_seconds(seconds)
	s.left = sides[0]
	s.right = sides[1]
	s.master(-20.0, 0.8)
	s.save("res://assets/sound_effects/%s.res" % id, true, true)


func _get_ambience(id: String, seconds: float, side: int) -> PackedFloat32Array:
	if World.BEDS.has(id):
		return _get_bed(World.BEDS[id], seconds, side)
	var bed: PackedFloat32Array = {
		"rain": func() -> PackedFloat32Array: return s._noise(seconds, 1200.0, 9000.0, 0.0), "crowd": func() -> PackedFloat32Array: return s._noise(seconds, 250.0, 1300.0, 0.0),
		"fire": func() -> PackedFloat32Array: return s._noise(seconds, 50.0, 600.0, 0.0), "water": func() -> PackedFloat32Array: return s._noise(seconds, 120.0, 1600.0, 0.0),
		"hum": func() -> PackedFloat32Array: return s._noise(seconds, 60.0, 400.0, 0.0), "engine": func() -> PackedFloat32Array: return s._noise(seconds, 60.0, 700.0, 0.0),
	}[id].call()
	for i: int in bed.size():
		var time: float = float(i) / s.rate
		match id:
			"water":
				bed[i] *= 0.55 + 0.45 * sin(TAU * time / 3.0 + side)
			"crowd":
				bed[i] *= 0.35 + 0.12 * sin(TAU * time / 4.0 + side)
			"hum":
				bed[i] = bed[i] * 0.2 + 0.4 * sin(TAU * 60.0 * time) + 0.22 * sin(TAU * 120.0 * time) + 0.1 * sin(TAU * 240.25 * time)
			"engine":
				bed[i] = tanh(bed[i] * 0.5 + 0.9 * sin(TAU * 46.0 * time) + 0.6 * sin(TAU * 23.0 * time) + 0.4 * sin(TAU * 92.0 * time))
			"rain", "fire":
				bed[i] *= 0.3
	# Single events on top: drops, crackles, voices.
	var events: int = {"rain": 260, "fire": 70, "crowd": 46}.get(id, 0)
	for n: int in events:
		var spot: Array = {"rain": ["noise", 0, 0.03, 2500, 12000, 0, 0], "fire": ["noise", 0, 0.02, 1200, 9000, 0, 0]}.get(id, ["voice", 0, s.rng.randf_range(0.25, 0.7), s.rng.randf_range(110, 210), s.rng.randf_range(120, 280), 0, s.rng.randi() % 4])
		var sound: PackedFloat32Array = _get_layer(spot, 1.0)
		var at: int = s.rng.randi() % maxi(bed.size() - sound.size(), 1)
		var volume: float = s.rng.randf_range(0.05, 0.3 if id != "crowd" else 0.16)
		for i: int in sound.size():
			bed[at + i] += sound[i] * volume
	return bed


## A place from its recipe in world_sounds.gd. Swells and tones fit the loop, so the seam cannot be heard.
func _get_bed(recipe: Array, seconds: float, side: int) -> PackedFloat32Array:
	var bed: PackedFloat32Array = []
	bed.resize(int(seconds * s.rate))
	for layer: Array in recipe[1]:
		var hiss: PackedFloat32Array = s._noise(seconds, layer[0], layer[1], 0.0)
		for i: int in mini(hiss.size(), bed.size()):
			bed[i] += hiss[i] * layer[2] * (0.72 + 0.28 * sin(TAU * i / s.rate / layer[3] + side * 1.3))
	for tone: Array in recipe[2]:
		for i: int in bed.size():
			bed[i] += tone[1] * sin(TAU * tone[0] * i / s.rate)
	for event: Array in recipe[3]:
		for n: int in event[0]:
			var sound: PackedFloat32Array = _get_layer(event[1], s.rng.randf_range(0.8, 1.25))
			var at: int = s.rng.randi() % maxi(bed.size() - sound.size(), 1)
			var volume: float = s.rng.randf_range(event[2], event[3])
			for i: int in mini(sound.size(), bed.size() - at):
				bed[at + i] += sound[i] * volume
	return bed

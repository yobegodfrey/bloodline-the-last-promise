class_name IdleArt
extends RefCounted
## Small things people do while nothing happens. Each act is a list of [share of its time, joints that change].

## Seconds an act takes.
const TIMES: Dictionary = {
	&"roll_neck": 1.5, &"beckon": 1.3, &"crack_knuckles": 1.4, &"tap_weapon": 1.2, &"point": 1.2, &"spit": 1.0, &"shift": 1.6, &"wipe_blade": 1.9, &"stretch": 1.8, &"look_round": 2.2, &"check_gun": 1.6, &"touch_wrist": 2.2,
	&"laugh": 1.5, &"bounce": 1.4,
}
const ACTS: Dictionary = {
	&"roll_neck": [[0.25, {"head": -0.45, "lean": -0.04}], [0.55, {"head": 0.4, "lean": 0.06}], [0.8, {"head": -0.15}]],
	&"beckon": [[0.2, {"arm_b": 1.45, "elbow_b": 0.2}], [0.4, {"arm_b": 1.45, "elbow_b": 1.3}], [0.6, {"arm_b": 1.45, "elbow_b": 0.2}], [0.8, {"arm_b": 1.45, "elbow_b": 1.3}]],
	&"crack_knuckles": [[0.3, {"arm_f": 0.9, "elbow_f": 1.9, "arm_b": 0.9, "elbow_b": 1.9, "head": 0.2}], [0.55, {"arm_f": 1.0, "elbow_f": 1.5, "arm_b": 1.0, "elbow_b": 1.5, "head": 0.25}], [0.8, {"arm_f": 0.9, "elbow_f": 1.9, "arm_b": 0.9, "elbow_b": 1.9}]],
	&"tap_weapon": [[0.2, {"arm_f": 0.9, "elbow_f": 1.5, "weapon": -1.1}], [0.4, {"arm_f": 0.8, "elbow_f": 1.4, "weapon": -0.6}], [0.6, {"arm_f": 0.9, "elbow_f": 1.5, "weapon": -1.1}], [0.8, {"arm_f": 0.8, "elbow_f": 1.4, "weapon": -0.6}]],
	&"point": [[0.3, {"arm_f": 1.6, "elbow_f": 0.0, "lean": 0.18, "head": 0.1, "weapon": 0.0}], [0.75, {"arm_f": 1.65, "elbow_f": 0.0, "lean": 0.2, "head": 0.1, "weapon": 0.0}]],
	&"spit": [[0.4, {"head": -0.25, "lean": -0.06}], [0.6, {"head": 0.45, "lean": 0.2}]],
	&"shift": [[0.3, {"leg_f": 0.12, "knee_f": 0.05, "leg_b": -0.3, "lean": -0.06, "drop": 3.0}], [0.75, {"leg_f": 0.4, "leg_b": -0.1, "knee_b": 0.05, "lean": 0.08, "drop": 3.0}]],
	&"wipe_blade": [[0.2, {"arm_f": 0.9, "elbow_f": 1.4, "weapon": -0.35, "arm_b": 1.0, "elbow_b": 1.4, "head": 0.3}], [0.5, {"arm_f": 0.9, "elbow_f": 1.4, "weapon": -0.35, "arm_b": 1.45, "elbow_b": 0.4, "head": 0.25}], [0.8, {"arm_f": 0.8, "elbow_f": 1.1, "weapon": 0.4, "arm_b": 0.6, "elbow_b": 1.2, "head": 0.1}]],
	&"stretch": [[0.35, {"arm_b": 2.8, "elbow_b": 0.5, "lean": -0.16, "head": -0.3}], [0.6, {"arm_b": 2.9, "elbow_b": 0.3, "lean": -0.2, "head": -0.35}]],
	&"look_round": [[0.25, {"head": -0.4, "lean": 0.0}], [0.45, {"head": -0.42}], [0.65, {"head": 0.22, "lean": 0.1}], [0.85, {"head": 0.2}]],
	&"check_gun": [[0.3, {"arm_f": 0.9, "elbow_f": 1.4, "head": 0.32, "weapon": -0.9, "arm_b": 1.0, "elbow_b": 1.5}], [0.7, {"arm_f": 0.95, "elbow_f": 1.4, "head": 0.32, "weapon": -0.7, "arm_b": 0.9, "elbow_b": 1.6}]],
	# The thread on his wrist.
	&"touch_wrist": [[0.3, {"arm_b": 0.85, "elbow_b": 1.5, "head": 0.4, "lean": 0.1}], [0.75, {"arm_b": 0.9, "elbow_b": 1.6, "head": 0.44, "lean": 0.1}]],
	&"laugh": [[0.2, {"head": -0.4, "lean": -0.16}], [0.35, {"head": -0.3, "lean": -0.08}], [0.5, {"head": -0.4, "lean": -0.16}], [0.65, {"head": -0.3, "lean": -0.08}], [0.8, {"head": -0.35, "lean": -0.12}]],
	&"bounce": [[0.15, {"drop": -6.0}], [0.3, {"drop": 16.0}], [0.45, {"drop": -6.0}], [0.6, {"drop": 16.0}], [0.75, {"drop": -6.0}], [0.9, {"drop": 14.0}]],
}


## Lays the act over a pose. `share` runs from 0 to 1 and the act fades in and out at both ends.
static func apply(pose: PackedFloat32Array, act: StringName, share: float) -> PackedFloat32Array:
	if not ACTS.has(act):
		return pose
	var keys: Array = ACTS[act]
	var from: Array = keys[0]
	var to: Array = keys[-1]
	for i: int in keys.size():
		if share <= keys[i][0]:
			to = keys[i]
			from = keys[maxi(i - 1, 0)]
			break
		from = keys[i]
	var span: float = to[0] - from[0]
	var weight: float = smoothstep(0.0, 1.0, (share - from[0]) / span) if span > 0.0 else 1.0
	var strength: float = smoothstep(0.0, 0.15, share) * (1.0 - smoothstep(0.85, 1.0, share))
	var result: PackedFloat32Array = pose.duplicate()
	for joint: String in from[1].merged(to[1]):
		var index: int = Pose.NAMES[joint]
		var a: float = from[1].get(joint, pose[index])
		var b: float = to[1].get(joint, pose[index])
		result[index] = lerpf(pose[index], lerpf(a, b, weight), strength)
	return result

class_name Pose
extends RefCounted
## Joint angles of a figure, in radians. Limbs hang down at 0 and swing forward when positive.

enum { LEAN, HEAD, HIP_DROP, LEG_F, KNEE_F, LEG_B, KNEE_B, ARM_F, ELBOW_F, ARM_B, ELBOW_B, WEAPON, ROOT, ROOT_Y, COUNT }

const NAMES: Dictionary = {
	"lean": LEAN, "head": HEAD, "drop": HIP_DROP, "leg_f": LEG_F, "knee_f": KNEE_F, "leg_b": LEG_B, "knee_b": KNEE_B,
	"arm_f": ARM_F, "elbow_f": ELBOW_F, "arm_b": ARM_B, "elbow_b": ELBOW_B, "weapon": WEAPON, "root": ROOT, "root_y": ROOT_Y,
}


## Starts from a relaxed fighting stance and changes the named joints.
static func make(changes: Dictionary = {}) -> PackedFloat32Array:
	var pose: PackedFloat32Array = [0.06, 0.0, 6.0, 0.32, 0.22, -0.3, 0.2, 0.55, 1.1, 0.25, 1.3, 0.9, 0.0, 0.0]
	for key: String in changes:
		pose[NAMES[key]] = changes[key]
	return pose


static func blend(from: PackedFloat32Array, to: PackedFloat32Array, weight: float) -> PackedFloat32Array:
	var result: PackedFloat32Array = from.duplicate()
	for i: int in COUNT:
		result[i] = lerpf(from[i], to[i], weight)
	return result


## One step of walking or running. `phase` advances with distance; `stride` is how far the legs swing.
static func stride(phase: float, reach: float, lean: float) -> PackedFloat32Array:
	var swing: float = sin(phase)
	var lift: float = cos(phase)
	return make({
		"lean": lean, "drop": 5.0 + absf(lift) * 5.0 * reach, "leg_f": swing * reach, "leg_b": -swing * reach,
		"knee_f": 0.15 + maxf(lift, 0.0) * reach * 1.3, "knee_b": 0.15 + maxf(-lift, 0.0) * reach * 1.3,
		"arm_f": -swing * reach * 0.9, "arm_b": swing * reach * 0.9, "elbow_f": 0.5 + reach * 0.7, "elbow_b": 0.5 + reach * 0.7,
		"weapon": 0.5,
	})

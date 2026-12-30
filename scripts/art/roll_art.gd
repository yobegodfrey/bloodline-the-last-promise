class_name RollArt
extends RefCounted
## The combat roll of Mabullet and of enemies who roll: he ducks, goes down over the shoulder and the back, and comes up on his feet.
## The body turns around its own middle, and whatever part is lowest rests on the ground.

const CROUCH: Dictionary = {
	"drop": 52.0, "lean": 1.0, "head": 0.45, "leg_f": 1.35, "knee_f": 2.1, "leg_b": 0.25, "knee_b": 1.5,
	"arm_f": 1.0, "elbow_f": 0.35, "arm_b": 1.25, "elbow_b": 0.3,
}
const BALL: Dictionary = {
	"drop": 52.0, "lean": 1.0, "head": 0.95, "leg_f": 2.15, "knee_f": 2.35, "leg_b": 1.8, "knee_b": 2.45,
	"arm_f": 0.85, "elbow_f": 1.35, "arm_b": 1.15, "elbow_b": 1.3,
}
## One foot is already under him, and the front arm pushes him up.
const RISE: Dictionary = {
	"drop": 52.0, "lean": 1.1, "head": 0.0, "leg_f": 1.4, "knee_f": 1.95, "leg_b": -0.05, "knee_b": 1.75,
	"arm_f": 0.35, "elbow_f": 0.5, "arm_b": -0.35, "elbow_b": 0.9,
}
## Nearly up: the last step of the roll becomes the first step of a run.
const UP: Dictionary = {
	"drop": 20.0, "lean": 0.34, "head": 0.0, "leg_f": 0.75, "knee_f": 0.85, "leg_b": -0.45, "knee_b": 0.6,
	"arm_f": 0.5, "elbow_f": 0.9, "arm_b": -0.2, "elbow_b": 1.1,
}
## Long blades stay level while the body goes over them. Angles are seen from outside, not from the body.
const BLADE_ANGLES: Dictionary = {&"katana": 0.08, &"axe": -2.95, &"knives": 0.2}
## How thick the body is around each joint.
## Soles of a standing figure are this far below its origin.
const GROUND: float = 10.0
const HEAD: float = 25.0
const SHOULDER: float = 20.0
const HIP: float = 18.0
const KNEE: float = 14.0
const FOOT: float = 11.0
const HAND: float = 9.0


## `turn` runs from 0 to 1 over one full roll, `up` from 0 to 1 while he gets up afterwards.
static func get_pose(turn: float, up: float, blade: StringName) -> PackedFloat32Array:
	var pose: PackedFloat32Array = Pose.make(CROUCH)
	if turn > 0.0:
		pose = Pose.blend(pose, Pose.make(BALL), smoothstep(0.0, 0.2, turn))
		pose = Pose.blend(pose, Pose.make(RISE), smoothstep(0.68, 0.95, turn))
		pose = Pose.blend(pose, Pose.make(UP), up)
	pose[Pose.WEAPON] = BLADE_ANGLES.get(blade, 0.9)
	return pose


## Where the figure has to be drawn so that it turns about its middle and touches the ground.
static func get_place(pose: PackedFloat32Array, turn: float) -> Transform2D:
	if turn <= 0.0 or turn >= 1.0:
		return Transform2D.IDENTITY
	var joints: Array[Vector3] = get_joints(pose)
	var middle: Vector2 = Vector2.ZERO
	for joint: Vector3 in joints:
		middle += Vector2(joint.x, joint.y) / joints.size()
	var spin: Transform2D = Transform2D(TAU * turn, middle) * Transform2D(0.0, -middle)
	# Standing poses do not touch the ground to the pixel, so contact fades in and out.
	var contact: float = smoothstep(0.0, 0.1, turn) * (1.0 - smoothstep(0.9, 1.0, turn))
	spin.origin.y += (GROUND - get_lowest(joints, spin)) * contact
	return spin


static func get_lowest(joints: Array[Vector3], place: Transform2D) -> float:
	var lowest: float = -INF
	for joint: Vector3 in joints:
		lowest = maxf(lowest, (place * Vector2(joint.x, joint.y)).y + joint.z)
	return lowest


## Position and thickness of the parts that can touch the ground.
static func get_joints(pose: PackedFloat32Array) -> Array[Vector3]:
	var hip: Vector2 = Vector2(0.0, -FigureArt.HIP_HEIGHT + pose[Pose.HIP_DROP])
	var up: Vector2 = Vector2.UP.rotated(pose[Pose.LEAN])
	var shoulder: Vector2 = hip + up * FigureArt.TORSO
	var head: Vector2 = shoulder + up * 6.0 + up.rotated(pose[Pose.HEAD]) * 27.0
	var knee_f: Vector2 = hip + _down(pose[Pose.LEG_F]) * FigureArt.THIGH
	var knee_b: Vector2 = hip + _down(pose[Pose.LEG_B]) * FigureArt.THIGH
	return [
		_joint(head, HEAD), _joint(shoulder, SHOULDER), _joint(hip, HIP), _joint(knee_f, KNEE), _joint(knee_b, KNEE),
		_joint(knee_f + _down(pose[Pose.LEG_F] - pose[Pose.KNEE_F]) * FigureArt.SHIN, FOOT),
		_joint(knee_b + _down(pose[Pose.LEG_B] - pose[Pose.KNEE_B]) * FigureArt.SHIN, FOOT),
		_joint(FigureArt.get_hand(pose), HAND),
	]


static func _joint(at: Vector2, thickness: float) -> Vector3:
	return Vector3(at.x, at.y, thickness)


static func _down(angle: float) -> Vector2:
	return Vector2.DOWN.rotated(-angle)

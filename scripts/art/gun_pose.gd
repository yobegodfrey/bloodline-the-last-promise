class_name GunPose
extends RefCounted
## How people hold, raise, fire and load a gun. Arms are bent so that the hands meet the points in WeaponGrip, and the
## barrel always lies on the line the shot takes. Mabullet and his enemies share this.

## Drop of the relaxed stance, which the height of the barrel is measured from.
const STANCE: float = 6.0
## Where a weapon waits when it is not in the hand: the hip, or the back.
const STOWED: Dictionary = {
	&"hip": {"arm_f": -0.35, "elbow_f": 0.75, "weapon": 1.75},
	&"back": {"arm_f": 2.7, "elbow_f": 2.15, "weapon": -2.2},
}
## The gun is held here, seen from the near shoulder, while it is loaded.
const LOADING_AT: Vector2 = Vector2(46, 26)
const LOADING_TURN: float = -0.32
## The belt, seen from the hips.
const BELT: Vector2 = Vector2(4, -4)
const SHELLS: int = 4
## The part of loading a shotgun that is spent on shells. The pump follows.
const SHELLS_SHARE: float = 0.8


## Lays the barrel on the line that starts `line` above the ground and leaves at `angle`. `kick` is 1 just after a shot.
static func aim(pose: PackedFloat32Array, bulk: float, id: StringName, angle: float, line: float, kick: float = 0.0) -> void:
	var grip: Dictionary = WeaponGrip.get_grip(id)
	var at: Vector2 = Vector2(0.0, -line) + Vector2.from_angle(angle) * (_get_out(grip, angle) - kick * grip.push) - Vector2(0.0, grip.muzzle.y).rotated(angle)
	pose[Pose.WEAPON] = angle - kick * grip.climb
	FigureArt.reach(pose, bulk, at)


## Where the barrel ends when the gun is aimed like that.
static func get_muzzle(id: StringName, angle: float, line: float) -> Vector2:
	var grip: Dictionary = WeaponGrip.get_grip(id)
	return Vector2(0.0, -line) + Vector2.from_angle(angle) * (_get_out(grip, angle) + grip.muzzle.x)


## Aiming up, he pulls the gun in a little, because the line starts lower than his arms.
static func _get_out(grip: Dictionary, angle: float) -> float:
	return grip.out - 20.0 * maxf(-angle, 0.0)


## 0 at the shot, 1 a moment later, and then slowly back to 0. The gun stays in place while the flash is at its brightest.
static func get_kick(seconds: float) -> float:
	return smoothstep(0.025, 0.075, seconds) * exp(-maxf(seconds - 0.075, 0.0) * 13.0)


## How far the slide or pump has gone back, `seconds` after a shot.
static func get_action(id: StringName, seconds: float) -> float:
	if WeaponGrip.get_grip(id).has("slides"):
		return smoothstep(0.2, 0.32, seconds) * (1.0 - smoothstep(0.38, 0.5, seconds))
	return 1.0 - smoothstep(0.03, 0.09, seconds)


## A long gun on the move or at rest: across the body, both hands on it.
static func carry(pose: PackedFloat32Array, bulk: float, id: StringName, is_running: bool, sway: float = 0.0) -> void:
	var at: Vector2 = Vector2(13, 45)
	var turn: float = 0.24
	if is_running:
		at = Vector2(26, 46)
		turn = -0.62
	elif id == &"machine_gun":
		at = Vector2(16, 58)
		turn = 0.16
	pose[Pose.WEAPON] = turn + sway * 0.05
	FigureArt.reach(pose, bulk, FigureArt.get_near_shoulder(pose, bulk) + (at + Vector2(0.0, sway * 2.0)).rotated(pose[Pose.LEAN] * 0.5))


## Loading. Returns what the hands and the gun look like meanwhile: see FigureArt.draw().
static func load_up(pose: PackedFloat32Array, bulk: float, id: StringName, share: float) -> Dictionary:
	var grip: Dictionary = WeaponGrip.get_grip(id)
	var is_shotgun: bool = grip.has("slides")
	var jolt: float = 0.0
	var action: float = 0.0
	var held: StringName = &""
	var is_loaded: bool = true
	# Places the other hand goes to, on the gun unless it is the belt.
	var support: Vector2 = grip.support
	var spot: Vector2 = support
	var belt: float = 0.0
	if is_shotgun and share < SHELLS_SHARE:
		var step: float = fmod(share / SHELLS_SHARE * SHELLS, 1.0)
		belt = 1.0 - smoothstep(0.12, 0.45, step) + smoothstep(0.72, 1.0, step)
		spot = grip.well + Vector2(-13.0 + 12.0 * smoothstep(0.45, 0.62, step), 8)
		held = &"shell" if step > 0.05 and step < 0.6 else &""
		jolt = _bump(step, 0.6, 0.1) * 0.5
	elif is_shotgun:
		var pull: float = (share - SHELLS_SHARE) / (1.0 - SHELLS_SHARE)
		belt = 1.0 - smoothstep(0.0, 0.25, pull)
		action = smoothstep(0.3, 0.5, pull) * (1.0 - smoothstep(0.6, 0.78, pull))
		spot = WeaponGrip.get_support(id, action)
		jolt = action * 0.6
	else:
		# The old magazine out, a new one from the belt, a slap, and the slide back.
		var out: float = smoothstep(0.08, 0.16, share)
		var home: float = smoothstep(0.5, 0.6, share)
		is_loaded = share < 0.1 or share > 0.6
		held = StringName("mag_" + String(id)) if not is_loaded and (share < 0.2 or share > 0.4) else &""
		belt = smoothstep(0.16, 0.3, share) * (1.0 - smoothstep(0.36, 0.5, share))
		spot = support.lerp(grip.well, smoothstep(0.0, 0.08, share)) + Vector2(-3, 26) * (out if share < 0.35 else 1.0 - home)
		if share > 0.62:
			action = smoothstep(0.74, 0.82, share) * (1.0 - smoothstep(0.84, 0.88, share))
			spot = grip.well.lerp(grip.rack, smoothstep(0.64, 0.74, share)) + Vector2(-11.0 * action, 0)
			spot = spot.lerp(support, smoothstep(0.88, 0.98, share))
		jolt = _bump(share, 0.6, 0.05) + action * 0.4
	pose[Pose.WEAPON] = LOADING_TURN - jolt * 0.12
	var at: Vector2 = FigureArt.get_near_shoulder(pose, bulk) + (LOADING_AT if not WeaponGrip.is_long(id) else LOADING_AT + Vector2(-14, 8)) + Vector2(0, -4.0 * jolt)
	FigureArt.reach(pose, bulk, at)
	at = FigureArt.get_hand(pose, bulk)
	var goal: Vector2 = (at + spot.rotated(pose[Pose.WEAPON])).lerp(Vector2(0.0, -FigureArt.HIP_HEIGHT + pose[Pose.HIP_DROP]) + BELT, clampf(belt, 0.0, 1.0))
	FigureArt.reach(pose, bulk, goal, true)
	var is_racking: bool = not is_shotgun and share > 0.7 and share < 0.9
	return {"action": action, "is_loaded": is_loaded, "held": held, "over": &"top" if is_racking else &""}


static func _bump(at: float, middle: float, width: float) -> float:
	return maxf(1.0 - absf(at - middle) / width, 0.0)

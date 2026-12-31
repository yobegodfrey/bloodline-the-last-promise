class_name WeaponGrip
extends RefCounted
## Where hands hold each weapon, and where its barrel ends. This is the only place for such numbers: poses, hands, muzzle
## flashes and spent cases all read them, so a weapon stays in the hand in every animation.
##
## Points are in the weapon's own space: the gripping hand is at (0, 0), +x runs along the weapon, +y is down.
##   hold     how the gripping hand closes: see HandArt
##   support  where the other hand goes, and `over` how its fingers show on this side
##   steady   the other hand helps even when the weapon is only carried
##   muzzle   end of the barrel; `eject` where cases leave; `well` where the magazine goes in; `rack` what is pulled to load
##   line     height of the barrel above the ground when Mabullet aims; `out` how far in front of him the grip is
##   push, climb   how far a shot drives the gun back, and how far it turns up
##   stow     where it is carried when it is not in the hand

const GRIPS: Dictionary = {
	&"katana": {"hold": &"bar", "support": Vector2(-20, 0), "over": &"bar", "stow": &"hip"},
	&"axe": {"hold": &"bar", "support": Vector2(30, 0), "over": &"bar", "stow": &"back"},
	&"knives": {"hold": &"bar", "stow": &"hip"},
	&"knife": {"hold": &"bar", "stow": &"hip"},
	&"pipe": {"hold": &"bar"}, &"machete": {"hold": &"bar"}, &"cleaver": {"hold": &"bar"}, &"hook": {"hold": &"bar"},
	&"sledge": {"hold": &"bar", "support": Vector2(34, 0), "over": &"bar", "steady": true},
	&"twin_sticks": {"hold": &"bar"}, &"baton": {"hold": &"bar"}, &"cane": {"hold": &"bar"}, &"chain": {"hold": &"bar"},
	&"charge": {"hold": &"ball"},
	&"pistol": {
		"hold": &"pistol", "support": Vector2(4, 5), "over": &"aid", "muzzle": Vector2(51, -20), "eject": Vector2(17, -26), "well": Vector2(-7, 18), "rack": Vector2(37, -21),
		"line": 187.0, "out": 52.0, "push": 9.0, "climb": 0.34, "stow": &"hip",
	},
	&"revolver": {
		"hold": &"pistol", "support": Vector2(4, 5), "over": &"aid", "muzzle": Vector2(69, -20), "line": 187.0, "out": 50.0, "push": 8.0, "climb": 0.5, "stow": &"hip",
	},
	&"hand_cannon": {
		"hold": &"pistol", "support": Vector2(4, 5), "over": &"aid", "muzzle": Vector2(70, -22), "eject": Vector2(18, -30), "line": 187.0, "out": 50.0, "push": 12.0, "climb": 0.5, "stow": &"hip",
	},
	&"smg": {
		"hold": &"pistol", "support": Vector2(33, 3), "over": &"upright", "steady": true, "muzzle": Vector2(78, -16), "eject": Vector2(8, -22), "line": 180.0, "out": 30.0, "push": 5.0, "climb": 0.1, "stow": &"hip",
	},
	&"rifle": {
		"hold": &"pistol", "support": Vector2(50, -4), "over": &"under", "steady": true, "muzzle": Vector2(104, -16), "eject": Vector2(16, -20), "well": Vector2(20, 14), "rack": Vector2(43, -20),
		"line": 180.0, "out": 30.0, "push": 7.0, "climb": 0.07, "stow": &"back",
	},
	&"battle_rifle": {
		"hold": &"pistol", "support": Vector2(47, -4), "over": &"under", "steady": true, "muzzle": Vector2(103, -15), "eject": Vector2(12, -20), "line": 180.0, "out": 30.0, "push": 9.0, "climb": 0.12, "stow": &"back",
	},
	&"shotgun": {
		"hold": &"pistol", "support": Vector2(54, -3), "over": &"under", "steady": true, "muzzle": Vector2(108, -19), "eject": Vector2(16, -18), "well": Vector2(14, -2), "slides": true,
		"line": 180.0, "out": 29.0, "push": 13.0, "climb": 0.24, "stow": &"back",
	},
	&"machine_gun": {
		"hold": &"pistol", "support": Vector2(50, 1), "over": &"under", "steady": true, "muzzle": Vector2(119, -15), "eject": Vector2(14, -14), "line": 170.0, "out": 26.0, "push": 6.0, "climb": 0.05, "stow": &"back",
	},
	# A gun on a tripod. The grip is at its end, the other hand on the handle under the housing. See MountedGun.
	&"mounted": {
		"hold": &"pistol", "support": Vector2(44, 9), "over": &"upright", "steady": true, "muzzle": Vector2(216, -17), "eject": Vector2(52, -26), "line": 137.0, "out": 36.0, "push": 6.0, "climb": 0.018,
	},
}
const NOTHING: Dictionary = {"hold": &""}
## How far the pump travels.
const PUMP: float = 15.0
## The other hand lets go when the weapon is further away than its arm is long.
const SLIP: float = 2.5


static func get_grip(id: StringName) -> Dictionary:
	return GRIPS.get(id, NOTHING)


static func is_gun(id: StringName) -> bool:
	return get_grip(id).has("muzzle")


static func is_long(id: StringName) -> bool:
	return is_gun(id) and get_grip(id).has("steady")


## Puts the other hand on the weapon. `weight` below 1 is a hand on its way there. Returns false if it cannot reach.
static func attach(pose: PackedFloat32Array, bulk: float, id: StringName, weight: float = 1.0, action: float = 0.0) -> bool:
	var grip: Dictionary = get_grip(id)
	if not grip.has("support") or weight <= 0.0:
		return false
	var arm: float = pose[Pose.ARM_B]
	var elbow: float = pose[Pose.ELBOW_B]
	var gap: float = FigureArt.support(pose, bulk, get_support(id, action))
	if gap > SLIP:
		pose[Pose.ARM_B] = arm
		pose[Pose.ELBOW_B] = elbow
		return false
	pose[Pose.ARM_B] = lerpf(arm, pose[Pose.ARM_B], weight)
	pose[Pose.ELBOW_B] = lerpf(elbow, pose[Pose.ELBOW_B], weight)
	return weight > 0.9


static func get_support(id: StringName, action: float = 0.0) -> Vector2:
	var grip: Dictionary = get_grip(id)
	return grip.support - Vector2(PUMP * action if grip.has("slides") else 0.0, 0.0)

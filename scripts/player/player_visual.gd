class_name PlayerVisual
extends Node2D
## Draws Mabullet. States call play(); poses blend, so every move flows into the next.

signal landed

const FURY_GLOW: Color = Color(0.45, 0.85, 1.0)
## How quickly the body reaches a new pose. Attacks snap; everything else eases.
const EASE: float = 16.0
const SNAP: float = 34.0
## Weapon angle at the start and end of each swing. 0 points forward, negative points up.
const SWINGS: Dictionary = {
	&"slash_a": Vector2(-2.2, 0.9), &"slash_b": Vector2(1.1, -1.6), &"slash_up": Vector2(1.4, -2.0),
	&"overhead": Vector2(-2.9, 1.0), &"thrust": Vector2(-0.1, 0.0), &"stab_a": Vector2(0.15, 0.0),
	&"stab_b": Vector2(-0.35, -0.1), &"spin": Vector2(-1.5, 11.0), &"fury": Vector2(-1.5, 36.0),
	&"finish_katana": Vector2(-1.5, 11.0), &"finish_axe": Vector2(1.9, -2.4), &"finish_knives": Vector2(-1.5, 17.3),
	&"master_katana": Vector2(-3.0, 1.2), &"master_axe": Vector2(-3.1, 1.3), &"master_knives": Vector2(-2.9, 1.0),
}
const TRAIL_LENGTHS: Dictionary = {&"katana": 130.0, &"axe": 105.0, &"knives": 62.0}
const GUN_ANIMATIONS: Array[StringName] = [&"aim", &"shoot", &"reload"]
## Moves that turn all the way round, so they are not eased.
const TURNING: Array[StringName] = [&"spin", &"fury", &"finish_katana", &"finish_knives"]
const LANDINGS: Array[StringName] = [&"land", &"dodge"]

var ink: InkBatch = InkBatch.new()

var animation: StringName = &"idle"
## Set by the owner whenever the loadout changes.
var melee: MeleeWeaponData
var ranged: RangedWeaponData
## Off during the peaceful opening, when he carries nothing.
var shows_weapon: bool = true
var mood: StringName = &"determined"

var _time: float = 0.0
var _duration: float = 1.0
var _phase: float = 0.0
var _flash: float = 0.0
var _pose: PackedFloat32Array = Pose.make()
var _look: FigureLook = Cast.get_look(&"mabullet")


## Starts an animation. Asking for the one already playing does nothing unless `restart` is set.
func play(anim: StringName, duration: float = 1.0, restart: bool = false) -> void:
	if anim == animation and not restart:
		return
	animation = anim
	_duration = maxf(duration, 0.01)
	_time = 0.0
	if anim == &"hurt":
		_flash = 0.8
	if anim in LANDINGS and is_inside_tree():
		ImpactEffect.spawn(get_parent().get_parent(), get_parent().global_position, ImpactEffect.Style.DUST, Color(0.8, 0.78, 0.8), 52.0)
		if anim == &"land":
			landed.emit()


func _process(delta: float) -> void:
	_time += delta
	_phase += delta * (17.0 if animation == &"run" else 10.5)
	_flash = maxf(_flash - delta * 6.0, 0.0)
	var target: PackedFloat32Array = _get_pose(clampf(_time / _duration, 0.0, 1.0))
	var speed: float = SNAP if SWINGS.has(animation) or animation in [&"shoot", &"parry", &"hurt"] else EASE
	# Rolling and spinning turn all the way round, so they are not eased.
	var root: float = target[Pose.ROOT]
	_pose = Pose.blend(_pose, target, 1.0 - exp(-speed * delta))
	if animation == &"dodge" or animation in TURNING or absf(_pose[Pose.ROOT]) > PI:
		_pose[Pose.ROOT] = root
	queue_redraw()


func _get_pose(progress: float) -> PackedFloat32Array:
	var pose: PackedFloat32Array = _get_swing(progress) if SWINGS.has(animation) else _get_body_pose(progress)
	if shows_weapon and melee != null and not animation in GUN_ANIMATIONS:
		_apply_grip(pose)
	return pose


## Each blade is carried in its own way: two hands on the katana, the axe on the shoulder, knives low and wide.
func _apply_grip(pose: PackedFloat32Array) -> void:
	var is_swing: bool = SWINGS.has(animation)
	var is_resting: bool = animation in [&"idle", &"walk"]
	match melee.id:
		&"katana":
			if is_swing or is_resting:
				FigureArt.hold_with_both(pose, _look.bulk, -13.0)
		&"axe":
			if is_resting:
				pose[Pose.ARM_F] = 0.75
				pose[Pose.ELBOW_F] = 2.0
				pose[Pose.WEAPON] = -2.3
				pose[Pose.LEAN] -= 0.05
			elif is_swing:
				pose[Pose.LEAN] *= 1.5
				pose[Pose.HIP_DROP] += 8.0
				FigureArt.hold_with_both(pose, _look.bulk, 30.0)
		&"knives":
			if is_resting:
				pose[Pose.HIP_DROP] += 11.0
				pose[Pose.LEAN] += 0.16
				pose[Pose.ARM_F] = 1.0
				pose[Pose.ELBOW_F] = 1.0
				pose[Pose.ARM_B] = 1.25
				pose[Pose.ELBOW_B] = 0.9
				pose[Pose.WEAPON] = -0.2
			elif animation == &"stab_b":
				# The other hand strikes.
				var arm: float = pose[Pose.ARM_F]
				pose[Pose.ARM_F] = 0.3
				pose[Pose.ELBOW_F] = 1.7
				pose[Pose.ARM_B] = arm
				pose[Pose.ELBOW_B] = 0.0
			elif animation in TURNING:
				pose[Pose.ARM_B] = pose[Pose.ARM_F] + PI
				pose[Pose.ELBOW_B] = 0.0


func _get_body_pose(progress: float) -> PackedFloat32Array:
	match animation:
		&"walk":
			return Pose.stride(_phase, 0.5, 0.05)
		&"run":
			return Pose.stride(_phase, 0.95, 0.3)
		&"jump":
			return Pose.make({"leg_f": 1.1, "knee_f": 1.5, "leg_b": -0.2, "knee_b": 1.0, "arm_f": 1.9, "elbow_f": 0.5, "arm_b": -0.7, "lean": 0.12, "weapon": -0.6})
		&"fall":
			return Pose.make({"leg_f": 0.6, "knee_f": 0.7, "leg_b": -0.4, "knee_b": 0.5, "arm_f": 2.2, "elbow_f": 0.3, "arm_b": 1.7, "weapon": -0.9})
		&"land", &"recover":
			return Pose.make({"drop": 38.0, "leg_f": 1.05, "knee_f": 1.75, "leg_b": -0.1, "knee_b": 1.35, "lean": 0.45, "arm_f": 0.2, "elbow_f": 0.5})
		&"dodge":
			return Pose.make({
				"drop": 46.0, "leg_f": 1.6, "knee_f": 2.3, "leg_b": 1.1, "knee_b": 2.3, "lean": 0.8, "arm_f": 1.2, "elbow_f": 1.4,
				"root": TAU * progress, "root_y": 0.0,
			})
		&"aim", &"shoot", &"reload":
			var kick: float = (1.0 - progress) * 0.28 if animation == &"shoot" else 0.0
			var pose: Dictionary = {"arm_f": PI * 0.5 + kick, "elbow_f": 0.0, "weapon": -kick, "leg_f": 0.45, "leg_b": -0.4, "arm_b": 1.1, "elbow_b": 0.7, "lean": 0.04 - kick * 0.4}
			if ranged != null and ranged.id != &"pistol":
				# Long guns rest at the shoulder, with the other hand under the barrel.
				pose.merge({"arm_f": 1.25 + kick, "elbow_f": 0.35, "weapon": -kick * 0.7, "arm_b": 1.45 + kick, "elbow_b": 0.1, "lean": 0.12 - kick * 0.5}, true)
			if animation == &"reload":
				pose.merge(_get_reload(progress), true)
			var result: PackedFloat32Array = Pose.make(pose)
			if animation != &"reload":
				FigureArt.hold_with_both(result, _look.bulk, -3.0 if ranged == null or ranged.id == &"pistol" else 42.0)
			return result
		&"parry":
			return Pose.make({"lean": -0.14, "arm_f": 1.7, "elbow_f": 0.9, "weapon": -1.25, "arm_b": 1.6, "elbow_b": 1.0, "leg_b": -0.55, "leg_f": 0.5})
		&"hurt":
			return Pose.make({"lean": -0.42, "head": -0.35, "arm_f": -0.3, "elbow_f": 0.6, "arm_b": -0.7, "leg_f": 0.5, "knee_f": 0.6})
		&"dead":
			# To his knees first, then down.
			if _time < 0.45:
				return Pose.make({"drop": 50.0, "leg_f": 1.5, "knee_f": 2.0, "leg_b": 0.2, "knee_b": 1.9, "lean": 0.35, "head": 0.5, "arm_f": 0.1, "elbow_f": 0.1, "arm_b": 0.0, "elbow_b": 0.1})
			return Pose.make({"root": PI * 0.46, "root_y": -20.0, "lean": 0.1, "head": 0.2, "arm_f": 2.4, "elbow_f": 0.3, "arm_b": 0.4, "leg_f": 0.2, "knee_f": 0.3, "leg_b": -0.1, "drop": 0.0})
		&"knockdown":
			return Pose.make({"root": -PI * 0.5, "root_y": -20.0, "lean": 0.0, "arm_f": -0.6, "elbow_f": 0.3, "arm_b": 0.8, "elbow_b": 0.4, "leg_f": 0.4, "knee_f": 0.6, "leg_b": 0.0, "drop": 0.0})
		&"victory":
			return Pose.make({"lean": -0.05, "head": -0.1, "arm_f": 0.15, "elbow_f": 0.35, "arm_b": 0.1, "elbow_b": 0.3, "leg_f": 0.15, "leg_b": -0.2, "weapon": 1.2, "drop": 2.0})
	var breath: float = sin(_time * 2.6)
	# Now and then he looks round.
	var look: float = 0.22 * smoothstep(0.0, 0.5, sin(_time * 0.7) - 0.75)
	if not shows_weapon:
		return Pose.make({"drop": 1.0, "arm_f": 0.08, "elbow_f": 0.2 + breath * 0.03, "arm_b": -0.05, "elbow_b": 0.2, "leg_f": 0.1, "knee_f": 0.05, "leg_b": -0.12, "knee_b": 0.05, "lean": breath * 0.012})
	return Pose.make({"drop": 6.0 + breath * 1.6, "arm_f": 0.55 + breath * 0.05, "elbow_b": 1.3 + breath * 0.06, "lean": 0.06 + breath * 0.01, "head": -look + breath * 0.02})


## The hands do what the gun needs: change a magazine, or feed shells one by one.
func _get_reload(progress: float) -> Dictionary:
	if ranged != null and ranged.id == &"shotgun":
		var push: float = absf(sin(progress * PI * 4.0))
		return {"arm_f": 0.95, "elbow_f": 0.9, "weapon": -0.15, "arm_b": 0.75 + push * 0.3, "elbow_b": 1.35 - push * 0.35, "head": 0.3, "lean": 0.14}
	var pull: float = sin(minf(progress * 2.0, 1.0) * PI)
	var slap: float = smoothstep(0.72, 0.8, progress) * (1.0 - smoothstep(0.84, 0.95, progress))
	return {"arm_f": 0.85, "elbow_f": 0.95, "weapon": -0.25 + slap * 0.2, "arm_b": 0.85 - pull * 0.75, "elbow_b": 1.2 - pull * 0.7, "head": 0.28, "lean": 0.1}


func _get_swing(progress: float) -> PackedFloat32Array:
	var arc: Vector2 = SWINGS[animation]
	var angle: float = lerpf(arc.x, arc.y, ease(progress, 0.35))
	var thrusting: bool = animation in [&"thrust", &"stab_a", &"stab_b"]
	var reach: float = sin(progress * PI)
	var pose: Dictionary = {
		"arm_f": PI * 0.5 - angle, "elbow_f": 0.0, "weapon": angle, "lean": 0.22, "leg_f": 0.75, "knee_f": 0.7, "leg_b": -0.75, "knee_b": 0.15,
		"arm_b": -0.6, "elbow_b": 0.9, "drop": 14.0,
	}
	if thrusting:
		pose.merge({"elbow_f": (1.0 - reach) * 1.4, "arm_f": PI * 0.5 - angle - (1.0 - reach) * 1.0, "weapon": angle, "lean": 0.12 + reach * 0.25}, true)
	elif animation in TURNING:
		pose.merge({"lean": sin(angle) * 0.2, "leg_f": 0.6, "leg_b": -0.6}, true)
	pose.merge(_get_finisher(progress, reach), true)
	return Pose.make(pose)


## What the whole body does in the big moves. Empty for ordinary swings.
func _get_finisher(progress: float, reach: float) -> Dictionary:
	match animation:
		&"finish_katana":
			return {"drop": 34.0, "leg_f": 1.15, "knee_f": 1.3, "leg_b": -1.0, "knee_b": 0.1, "lean": 0.4}
		&"finish_axe":
			return {"drop": lerpf(44.0, -6.0, ease(progress, 0.4)), "leg_f": lerpf(1.2, 0.3, progress), "knee_f": lerpf(1.7, 0.1, progress), "lean": lerpf(0.75, -0.3, progress)}
		&"finish_knives":
			return {"root_y": -46.0 * reach, "leg_f": 0.7, "knee_f": 1.5, "leg_b": -0.2, "knee_b": 1.6, "lean": 0.0}
		&"master_katana", &"master_knives":
			return {"root_y": -70.0 * reach, "leg_f": 1.0, "knee_f": 1.3 * reach, "leg_b": -0.8, "drop": lerpf(0.0, 32.0, progress), "lean": lerpf(-0.3, 0.6, progress)}
		&"master_axe":
			return {"root_y": -52.0 * reach, "leg_f": 0.9, "knee_f": 1.4, "leg_b": -0.7, "drop": lerpf(0.0, 44.0, progress), "lean": lerpf(-0.45, 0.85, progress)}
	return {}


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	if animation == &"fury":
		_draw_fury()
	elif String(animation).begins_with("master_"):
		_draw_ghosts(2, 46.0, melee.color)
	if SWINGS.has(animation):
		_draw_trail()
	var weapon: StringName = &""
	if animation in GUN_ANIMATIONS:
		weapon = ranged.id if ranged != null else &""
	elif shows_weapon and melee != null:
		weapon = melee.id
	var off_hand: StringName = &"knife" if weapon == &"knives" else &""
	FigureArt.draw(ink, Transform2D.IDENTITY, _look, _pose, weapon, _flash, &"angry" if SWINGS.has(animation) else mood, off_hand)


## One signature power, shown in the manner of the blade in his hand.
func _draw_fury() -> void:
	InkArt.glow(ink, Vector2(0, -110), 210.0 + sin(_time * 30.0) * 14.0, Color(FURY_GLOW, 0.5))
	_draw_ghosts(3, 120.0, FURY_GLOW)
	match melee.id if melee != null else &"":
		&"katana":
			# Wide crescents.
			for i: int in 3:
				var turn: float = _time * 15.0 + i * TAU / 3.0
				ink.draw_set_transform(Vector2(0, -110), 0.0, Vector2(1.0, 0.55))
				ink.draw_arc(Vector2.ZERO, 215.0 + i * 24.0, turn, turn + 1.5, 14, Color(FURY_GLOW, 0.85), 13.0)
		&"axe":
			# Shocks along the ground.
			for i: int in 3:
				var share: float = fmod(_time * 2.4 + i / 3.0, 1.0)
				ink.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.32))
				ink.draw_arc(Vector2.ZERO, 60.0 + share * 260.0, 0.0, TAU, 32, Color(FURY_GLOW, 1.0 - share), 24.0 * (1.0 - share) + 3.0)
		&"knives":
			# A storm of thin cuts.
			for i: int in 12:
				var at: Vector2 = Vector2(sin(i * 5.3 + floorf(_time * 26.0) * 2.1) * 190.0, -120.0 + cos(i * 3.1 + floorf(_time * 26.0)) * 95.0)
				var way: Vector2 = Vector2.from_angle(-0.5 + sin(i * 9.1)) * 62.0
				ink.draw_line(at - way, at + way, Color(FURY_GLOW.lightened(0.4), 0.85), 4.5)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


## Ghosts of himself, striking at once.
func _draw_ghosts(count: int, spread: float, color: Color) -> void:
	for i: int in count:
		ink.draw_set_transform_matrix(Transform2D(0.0, Vector2(sin(_time * 21.0 + i * 2.1) * spread, 0.0)))
		ink.draw_colored_polygon(PackedVector2Array([
			Vector2(-22, 0), Vector2(-30, -150), Vector2(-14, -212), Vector2(16, -212), Vector2(32, -150), Vector2(22, 0),
		]), Color(color, 0.22))
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


## The bright crescent a blade leaves behind.
func _draw_trail() -> void:
	var arc: Vector2 = SWINGS[animation]
	var progress: float = clampf(_time / _duration, 0.0, 1.0)
	if progress > 0.75 or melee == null or absf(arc.y - arc.x) < 0.5:
		return
	var now: float = lerpf(arc.x, arc.y, ease(progress, 0.35))
	var sweep: float = clampf(now - arc.x, -2.2, 2.2)
	var centre: Vector2 = Vector2(8, -176)
	var outer: float = 72.0 + TRAIL_LENGTHS.get(melee.id, 80.0)
	var color: Color = FURY_GLOW if animation == &"fury" else melee.color
	var points: PackedVector2Array = []
	for i: int in 11:
		points.append(centre + Vector2.from_angle(now - sweep * i / 10.0) * outer)
	for i: int in 10:
		points.append(centre + Vector2.from_angle(now - sweep * (9 - i) / 10.0) * lerpf(outer * 0.55, outer * 0.96, (9 - i) / 10.0))
	if absf(sweep) > 0.15:
		ink.draw_colored_polygon(points, Color(color, 0.55 * (1.0 - progress)))

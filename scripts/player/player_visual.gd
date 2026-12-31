class_name PlayerVisual
extends Node2D
## Draws Mabullet. States call play(); poses blend, so every move flows into the next.

signal landed
## A foot touches the ground while he runs.
signal stepped

const FURY_GLOW: Color = Color(0.45, 0.85, 1.0)
## How quickly the body reaches a new pose. Attacks snap; everything else eases.
const EASE: float = 16.0
const SNAP: float = 34.0
const TRAIL_LENGTHS: Dictionary = {&"katana": 130.0, &"axe": 105.0, &"knives": 62.0}
const GUN_ANIMATIONS: Array[StringName] = [&"aim", &"shoot", &"reload"]
## Both hands are busy with something else.
const CARRYING: Array[StringName] = [&"lift", &"carry", &"throw"]
## Pictures of the blade's way kept for the trail.
const TRAIL_STEPS: int = 12
const LANDINGS: Array[StringName] = [&"land", &"dodge"]
## Ground covered by one step, so that his feet keep pace with the street: running, and with his hands full.
const RUN_STEP: float = 158.0
const BUSY_STEP: float = 92.0
const IDLE_PAUSE: Vector2 = Vector2(3.0, 7.0)
const GROUND_MOVES: Array[StringName] = [&"idle", &"run"]
## What he does with a free moment for changing weapons where it can be seen.
const CALM: Array[StringName] = [&"idle", &"run", &"aim", &"mount"]
const SWAP_TIME: float = 0.24
## Share of the change at which one weapon is away and the other comes out.
const SWAP_POINT: float = 0.4
## Small habits that need the other hand.
const HANDY_ACTS: Array[StringName] = [&"wipe_blade", &"touch_wrist", &"stretch"]
const LITTER_TIME: float = 1.1
## What strikes in each blow without a weapon, for the streak behind it: [joint, whether it is on the far side].
const LIMBS: Dictionary = {
	&"f_jab": [&"hand", false], &"f_cross": [&"hand", true], &"f_body": [&"hand", false], &"f_hook": [&"hand", false], &"f_knee": [&"knee", true], &"f_round": [&"ankle", true], &"f_double": [&"hand", false],
	&"f_over": [&"hand", false], &"f_side": [&"ankle", false], &"finish_fists": [&"ankle", true], &"f_dragon": [&"hand", false], &"f_rise": [&"hand", false], &"f_low": [&"ankle", false], &"f_stomp": [&"ankle", false],
	&"f_back": [&"hand", false], &"s_fists": [&"hand", false], &"f_dash": [&"knee", false], &"f_leap": [&"ankle", false], &"f_air1": [&"hand", false], &"f_air2": [&"hand", true], &"f_air4": [&"ankle", true], &"f_slam": [&"hand", false],
	&"master_fists": [&"hand", false], &"spin": [&"hand", false],
}
## Attacks that leave pictures of him behind, how many, and the time between two.
const BLURRED: Array[StringName] = [&"k_dash", &"k_leap", &"x_dash", &"x_leap", &"n_dash", &"n_leap", &"f_dash", &"f_leap", &"k_iai", &"k_drag", &"f_dragon", &"f_double"]
const MOST_ECHOES: int = 3
const ECHO_STEP: float = 0.035
const ECHO_LIFE: float = 0.16

var ink: InkBatch = InkBatch.new()

var animation: StringName = &"idle"
## Set by the owner whenever the loadout changes.
var melee: MeleeWeaponData
var ranged: RangedWeaponData
## Off during the peaceful opening, when he carries nothing.
var shows_weapon: bool = true
var mood: StringName = &"determined"
## How much of a roll is done, from 0 to 1. Set by the dodge state, so picture and movement cannot drift apart.
var roll_turn: float = 0.0
## The blade stays in his other hand while he fires out of a string of blows.
var keeps_blade: bool = false
## Which way he aims, in radians. Negative is up. Set by the shoot state.
var aim_angle: float = 0.0

var _blinker: Blinker = Blinker.new()

var _time: float = 0.0
var _duration: float = 1.0
var _phase: float = 0.0
var _flash: float = 0.0
var _pose: PackedFloat32Array = Pose.make()
var _look: FigureLook = Cast.get_look(&"mabullet")
## Something small he does when he stands still for a while.
var _act: StringName = &""
var _act_time: float = 0.0
var _act_wait: float = 3.5
## Weight thrown forward or back when he starts, stops or turns.
var _sway: float = 0.0
var _last_speed: float = 0.0
## Seconds since the last shot.
var _shot_age: float = 9.0
## The weapon in his hand, the one before it, and how far the change has come.
var _held: StringName = &""
var _held_before: StringName = &""
var _swap: float = 1.0
## How firmly the other hand is on the weapon, from 0 to 1.
var _support: float = 0.0
## Magazine, slide and hands: see FigureArt.draw().
var _detail: Dictionary = {}
## An empty magazine on its way to the ground.
var _litter: Dictionary = {}
## The kick of a mounted gun in his arms.
var _jolt: float = 0.0
## Pictures of where he just was: [place in the world, pose, facing, age].
var _echoes: Array[Array] = []
var _echo_wait: float = 0.0
## Seconds for which he is only a blur.
var _blur: float = 0.0


## Starts an animation. Asking for the one already playing does nothing unless `restart` is set.
func play(anim: StringName, duration: float = 1.0, restart: bool = false) -> void:
	if anim == animation and not restart:
		return
	animation = anim
	_duration = maxf(duration, 0.01)
	_time = 0.0
	if anim == &"hurt":
		_flash = 0.8
	elif anim == &"shoot":
		_shot_age = 0.0
		_support = 1.0
		_swap = 1.0
	if anim in LANDINGS and is_inside_tree():
		ImpactEffect.spawn(get_parent().get_parent(), get_parent().global_position, ImpactEffect.Style.DUST, Color(0.8, 0.78, 0.8), 52.0)
		if anim == &"land":
			landed.emit()


func _process(delta: float) -> void:
	_time += delta
	_shot_age += delta
	_jolt = maxf(_jolt - delta * 10.0, 0.0)
	_blinker.update(delta)
	_step_on(delta)
	_flash = maxf(_flash - delta * 6.0, 0.0)
	_update_weapon(delta)
	_detail = {}
	var target: PackedFloat32Array = _get_pose(clampf(_time / _duration, 0.0, 1.0))
	_update_rest(delta)
	if _act != &"":
		target = IdleArt.apply(target, _act, _act_time / IdleArt.TIMES[_act])
	if animation in GROUND_MOVES:
		target[Pose.LEAN] += _sway
		target[Pose.HIP_DROP] += absf(_sway) * 34.0
	_reach_for_weapon(target)
	var speed: float = SNAP if SwingArt.has_move(animation) or animation in [&"shoot", &"parry", &"hurt", &"execute", &"climb", &"dodge", &"throw", &"aim", &"reload"] else EASE
	# Spins turn all the way round, so they are not eased.
	var root: float = target[Pose.ROOT]
	_pose = Pose.blend(_pose, target, 1.0 - exp(-speed * delta))
	if is_on_gun():
		# The gun stands still, so his hands do as well.
		_pose = target
	if animation == &"shoot":
		# The flash is already there, so the gun has to be as well.
		for joint: int in [Pose.LEAN, Pose.HIP_DROP, Pose.ARM_F, Pose.ELBOW_F, Pose.WEAPON]:
			_pose[joint] = target[joint]
	if animation in SwingArt.TURNING or absf(_pose[Pose.ROOT]) > PI:
		_pose[Pose.ROOT] = root
	_update_support(delta)
	_update_litter(delta)
	_update_echoes(delta)
	queue_redraw()


## He moves too fast to be seen for a moment.
func blur(seconds: float) -> void:
	_blur = seconds


func _update_echoes(delta: float) -> void:
	_blur = maxf(_blur - delta, 0.0)
	for echo: Array in _echoes:
		echo[3] += delta
	_echoes = _echoes.filter(func(echo: Array) -> bool: return echo[3] < ECHO_LIFE)
	_echo_wait -= delta
	var is_fast: bool = _blur > 0.0 or animation in BLURRED and _time < _duration * 0.6
	if is_fast and _echo_wait <= 0.0 and not SettingsManager.get_value(&"reduced_effects"):
		_echo_wait = ECHO_STEP
		_echoes.append([global_position, _pose.duplicate(), signf(global_transform.x.x), 0.0])
		if _echoes.size() > MOST_ECHOES:
			_echoes.pop_front()


func _draw_echoes() -> void:
	var tint: Color = melee.color if melee != null else FURY_GLOW
	for echo: Array in _echoes:
		var mark: int = ink.get_mark()
		var place: Transform2D = global_transform.affine_inverse() * Transform2D(0.0, Vector2(echo[2], 1.0), 0.0, echo[0])
		FigureArt.draw(ink, place, _look, echo[1], &"", 0.625, &"angry", &"", NAN, {"is_mirrored": global_transform.determinant() < 0.0, "near": &"fist", "far": &"fist"})
		ink.tint_since(mark, tint, 0.55, 0.42 * (1.0 - echo[3] / ECHO_LIFE))


func shake_arms() -> void:
	_jolt = 1.0


## His steps follow the ground he covers, not the clock.
func _step_on(delta: float) -> void:
	var owner_: Player = get_parent() as Player
	var speed: float = absf(owner_.velocity.x) if owner_ != null else 0.0
	var before: float = _phase
	_phase += speed * delta / (RUN_STEP if animation == &"run" else BUSY_STEP) * PI
	# Each foot is set down half a turn after the other, at the front of its swing.
	if speed > 0.0 and floorf(before / PI - 0.5) != floorf(_phase / PI - 0.5):
		stepped.emit()


## The weapon that belongs in his hand now, or empty.
func _get_weapon() -> StringName:
	if animation == &"execute":
		return get_parent().state_machine.get_node(^"Execute").weapon
	if animation == &"mount":
		return &"mounted"
	if animation in GUN_ANIMATIONS:
		return ranged.id if ranged != null else &""
	return melee.id if shows_weapon and melee != null and not animation in CARRYING else &""


func _get_shown() -> StringName:
	return _held_before if _swap < SWAP_POINT else _held


## True once both hands are on the mounted gun, which is then drawn with him.
func is_on_gun() -> bool:
	return animation == &"mount" and _get_shown() == &"mounted"


## Everything he carries and does not hold hangs on him: see StowedArt. The scabbard stays at his belt when the sword is out.
func get_stowed() -> Array[StringName]:
	var list: Array[StringName] = []
	if not shows_weapon:
		return list
	var shown: StringName = _get_shown()
	for weapon: Resource in [ranged, melee]:
		if weapon != null and weapon.id != shown and not (weapon == melee and keeps_blade and animation in GUN_ANIMATIONS) and StowedArt.can_stow(weapon.id):
			list.append(weapon.id)
	if melee != null and melee.id == &"katana" and not &"katana" in list:
		list.append(&"scabbard")
	return list


## Changing weapons shows when he has a moment for it. In the middle of a fight the new one is simply there.
func _update_weapon(delta: float) -> void:
	_swap = minf(_swap + delta / SWAP_TIME, 1.0) if animation in CALM else 1.0
	var wanted: StringName = _get_weapon()
	if wanted == _held:
		return
	_held_before = _get_shown()
	_held = wanted
	_swap = 0.0 if animation in CALM and wanted != &"" and _held_before != &"" else 1.0
	if _held_before == &"mounted" and _swap < 1.0:
		# He cannot take that one along: his hand goes straight to his own.
		_swap = SWAP_POINT
	_support = 0.0


## The hand goes to the hip or over the shoulder, and comes back with the other weapon.
func _reach_for_weapon(target: PackedFloat32Array) -> void:
	if _swap >= 1.0:
		return
	var stowed: Dictionary = GunPose.STOWED[WeaponGrip.get_grip(_get_shown()).get("stow", &"hip")]
	var weight: float = smoothstep(0.0, SWAP_POINT, _swap) if _swap < SWAP_POINT else 1.0 - smoothstep(SWAP_POINT, 1.0, _swap)
	for joint: String in stowed:
		target[Pose.NAMES[joint]] = lerpf(target[Pose.NAMES[joint]], stowed[joint], weight)
	if _swap >= SWAP_POINT and _pose[Pose.WEAPON] != stowed.weapon and weight > 0.9:
		_pose[Pose.WEAPON] = stowed.weapon


## The other hand is put on the weapon after everything else, so it stays there while poses flow into each other.
func _update_support(delta: float) -> void:
	_support = move_toward(_support, float(_wants_both_hands()), delta * 14.0)
	if animation != &"reload":
		WeaponGrip.attach(_pose, _look.bulk, _get_shown(), smoothstep(0.0, 1.0, _support), _detail.get("action", 0.0))


func _wants_both_hands() -> bool:
	if _swap < 0.8 or _act in HANDY_ACTS:
		return false
	var is_swing: bool = SwingArt.has_move(animation)
	match _get_shown():
		&"katana":
			return is_swing and not animation in SwingArt.TURNING or animation == &"idle"
		&"axe":
			return is_swing and not animation in SwingArt.FREE_ARMS
		&"rifle", &"shotgun":
			# The shotgun is turned round in one hand after the last shot of its finisher.
			if animation == &"execute":
				return _get_execution().get_share() < 0.58 or _held == &"rifle"
			return not keeps_blade
		&"pistol":
			return animation in [&"aim", &"shoot"] and not keeps_blade
		&"mounted":
			return true
	return false


func _get_execution() -> PlayerExecuteState:
	return get_parent().state_machine.get_node(^"Execute")


## The end of the barrel on the screen when he fires in `direction`. The drawn gun is there in the same frame.
func get_muzzle(direction: Vector2) -> Vector2:
	var side: float = -1.0 if direction.x < 0.0 else 1.0
	aim_angle = atan2(direction.y, absf(direction.x))
	var at: Vector2 = GunPose.get_muzzle(ranged.id, aim_angle, _get_line())
	return global_position + Vector2(at.x * side, at.y)


## The end of the barrel as it is drawn at this moment, and the way it points.
func get_drawn_muzzle() -> Transform2D:
	var grip: Dictionary = WeaponGrip.get_grip(_get_shown())
	var place: Transform2D = global_transform * Transform2D(_pose[Pose.ROOT], Vector2(0.0, _pose[Pose.ROOT_Y])) * Transform2D(_pose[Pose.WEAPON], FigureArt.get_hand(_pose, _look.bulk))
	var at: Vector2 = place * (grip.get("muzzle", Vector2.ZERO) as Vector2)
	return Transform2D(place.x.angle(), at)


## Height of the barrel. It sinks with him when he crouches.
func _get_line() -> float:
	return WeaponGrip.get_grip(ranged.id).line - (14.0 if keeps_blade else 0.0)


func _update_litter(delta: float) -> void:
	if _litter.is_empty():
		return
	_litter.age += delta
	if _litter.age > LITTER_TIME:
		_litter = {}
		return
	if _litter.at.y < _litter.floor:
		_litter.speed += 1500.0 * delta
		_litter.at.y = minf(_litter.at.y + _litter.speed * delta, _litter.floor)
		_litter.turn += 7.0 * delta


func _drop_magazine(id: StringName) -> void:
	var hand: Vector2 = FigureArt.get_hand(_pose, _look.bulk) + Vector2(12, 26)
	_litter = {"id": id, "at": to_global(hand), "speed": 40.0, "turn": 0.2, "age": 0.0, "floor": global_position.y - 6.0}


func _draw_litter() -> void:
	if not _litter.is_empty() and _litter.age < LITTER_TIME:
		WeaponArt.draw(ink, Transform2D(_litter.turn, to_local(_litter.at)), _litter.id)


## Weight and small habits. Nothing here changes how he moves, only how it looks.
func _update_rest(delta: float) -> void:
	var owner_: Player = get_parent() as Player
	if owner_ == null:
		return
	var speed: float = owner_.velocity.x * owner_.facing
	var push: float = clampf((speed - _last_speed) * 0.0016 / maxf(delta * 60.0, 0.2), -0.34, 0.24)
	_last_speed = speed
	_sway = lerpf(_sway, push, 1.0 - exp(-(20.0 if absf(push) > absf(_sway) else 6.0) * delta))
	if animation != &"idle":
		_act = &""
		_act_wait = randf_range(IDLE_PAUSE.x, IDLE_PAUSE.y)
		return
	if _act != &"":
		_act_time += delta
		if _act_time >= IdleArt.TIMES[_act]:
			_act = &""
		return
	_act_wait -= delta
	if _act_wait <= 0.0:
		_act_wait = randf_range(IDLE_PAUSE.x, IDLE_PAUSE.y)
		_act_time = 0.0
		_act = _choose_act()


func _choose_act() -> StringName:
	if not shows_weapon:
		return [&"look_round", &"shift", &"touch_wrist"].pick_random()
	var own: Dictionary = {&"katana": &"wipe_blade", &"axe": &"stretch", &"knives": &"bounce"}
	return [&"look_round", &"roll_neck", &"touch_wrist", &"shift", own.get(melee.id if melee != null else &"", &"stretch")].pick_random()


## 0 fresh, 1 at the end of his strength.
func _get_weariness() -> float:
	var owner_: Player = get_parent() as Player
	if owner_ == null or owner_.combat == null or owner_.combat.health == null:
		return 0.0
	return 1.0 - smoothstep(0.12, 0.42, owner_.combat.health.current / owner_.combat.health.maximum)


func _get_pose(progress: float) -> PackedFloat32Array:
	var pose: PackedFloat32Array = SwingArt.get_pose(animation, progress) if SwingArt.has_move(animation) else _get_body_pose(progress)
	if shows_weapon and melee != null and not animation in GUN_ANIMATIONS and not animation in [&"execute", &"climb", &"dodge"] and not animation in CARRYING:
		_apply_grip(pose)
	return pose


## Each blade is carried in its own way: the axe on the shoulder, knives low and wide. Where both hands
## are on the weapon, _update_support() puts the second one there.
func _apply_grip(pose: PackedFloat32Array) -> void:
	var is_resting: bool = animation == &"idle"
	match melee.id:
		&"axe":
			if is_resting:
				pose[Pose.ARM_F] = 0.75
				pose[Pose.ELBOW_F] = 2.0
				pose[Pose.WEAPON] = -2.3
				pose[Pose.LEAN] -= 0.05
		&"fists":
			if is_resting:
				# Up on his toes, hands before his face.
				var bounce: float = absf(sin(_time * 4.4))
				pose[Pose.HIP_DROP] += 12.0 - bounce * 7.0
				pose[Pose.LEAN] += 0.12
				pose[Pose.ARM_F] = 0.72 + bounce * 0.05
				pose[Pose.ELBOW_F] = 1.95
				pose[Pose.ARM_B] = 1.1 + bounce * 0.05
				pose[Pose.ELBOW_B] = 1.6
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
			elif animation in SwingArt.TURNING:
				pose[Pose.ARM_B] = pose[Pose.ARM_F] + PI
				pose[Pose.ELBOW_B] = 0.0


func _get_body_pose(progress: float) -> PackedFloat32Array:
	match animation:
		&"climb":
			var pull: float = sin(progress * PI)
			return Pose.make({"lean": 0.3 + progress * 0.4, "arm_f": 2.9 - progress * 2.3, "elbow_f": 0.3 + pull * 0.9, "arm_b": 2.7 - progress * 2.2, "elbow_b": 0.4 + pull * 0.9, "leg_f": 0.5 + pull * 1.3, "knee_f": 0.6 + pull * 1.5, "leg_b": -0.1, "knee_b": 0.8, "weapon": 1.8})
		&"execute":
			return _get_finisher_pose()
		&"lift":
			return Pose.blend(Pose.make({"drop": 46.0, "lean": 0.8, "leg_f": 1.1, "knee_f": 1.7, "leg_b": -0.1, "knee_b": 1.2, "arm_f": 0.6, "elbow_f": 0.2, "arm_b": 0.7, "elbow_b": 0.2}), _get_carry_pose(), smoothstep(0.35, 1.0, progress))
		&"carry":
			return _get_carry_pose()
		&"mount":
			return _get_mount_pose()
		&"throw":
			if progress < 0.33:
				return Pose.make({"lean": -0.4, "drop": 4.0, "head": 0.2, "leg_f": 0.6, "knee_f": 0.8, "leg_b": -0.4, "arm_f": 3.5, "elbow_f": 0.4, "arm_b": 3.3, "elbow_b": 0.4})
			return Pose.make({"lean": 0.62, "drop": 22.0, "leg_f": 1.0, "knee_f": 1.0, "leg_b": -0.85, "arm_f": 1.35, "elbow_f": 0.0, "arm_b": 1.2, "elbow_b": 0.0})
		&"run":
			return Pose.sprint(_phase)
		&"jump":
			return Pose.make({"leg_f": 1.1, "knee_f": 1.5, "leg_b": -0.2, "knee_b": 1.0, "arm_f": 1.9, "elbow_f": 0.5, "arm_b": -0.7, "lean": 0.12, "weapon": -0.6})
		&"fall":
			return Pose.make({"leg_f": 0.6, "knee_f": 0.7, "leg_b": -0.4, "knee_b": 0.5, "arm_f": 2.2, "elbow_f": 0.3, "arm_b": 1.7, "weapon": -0.9})
		&"land", &"recover":
			return Pose.make({"drop": 38.0, "leg_f": 1.05, "knee_f": 1.75, "leg_b": -0.1, "knee_b": 1.35, "lean": 0.45, "arm_f": 0.2, "elbow_f": 0.5})
		&"dodge":
			return RollArt.get_pose(roll_turn, smoothstep(0.75, 1.0, progress) if roll_turn >= 1.0 else 0.0, melee.id if melee != null else &"")
		&"aim", &"shoot", &"reload":
			return _get_gun_pose(progress)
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
	var tired: float = _get_weariness()
	var breath: float = sin(_time * lerpf(2.6, 5.2, tired)) * lerpf(1.0, 2.4, tired)
	# Now and then he looks round.
	var look: float = 0.22 * smoothstep(0.0, 0.5, sin(_time * 0.7) - 0.75)
	if not shows_weapon:
		return Pose.make({"drop": 1.0, "arm_f": 0.08, "elbow_f": 0.2 + breath * 0.03, "arm_b": -0.05, "elbow_b": 0.2, "leg_f": 0.1, "knee_f": 0.05, "leg_b": -0.12, "knee_b": 0.05, "lean": breath * 0.012})
	return Pose.make({"drop": 6.0 + breath * 1.6 + tired * 12.0, "arm_f": 0.55 + breath * 0.05, "elbow_b": 1.3 + breath * 0.06, "lean": 0.06 + breath * 0.012 + tired * 0.2, "head": -look + breath * 0.02 + tired * 0.12})


## Braced behind the gun: wide legs, weight on the front one, shoulders over the housing, his eye along the sights. Every
## round pushes him back and he leans into the next.
func _get_mount_pose() -> PackedFloat32Array:
	var shake: float = sin(_time * 61.0) * _jolt
	var pose: PackedFloat32Array = Pose.make({
		"lean": 0.36 - _jolt * 0.07, "drop": 30.0 + shake * 1.2, "leg_f": 0.85, "knee_f": 1.05, "leg_b": -0.78, "knee_b": 0.42, "head": -0.02 - _jolt * 0.05, "arm_b": 1.2, "elbow_b": 0.5,
	})
	GunPose.aim(pose, _look.bulk, &"mounted", shake * 0.012, WeaponGrip.get_grip(&"mounted").line, _jolt)
	return pose


## Arms up under the weight, short steps below.
func _get_carry_pose() -> PackedFloat32Array:
	var speed: float = absf(get_parent().velocity.x)
	var pose: PackedFloat32Array = Pose.stride(_phase, 0.45, 0.0) if speed > 40.0 else Pose.make({"drop": 14.0, "leg_f": 0.45, "knee_f": 0.4, "leg_b": -0.4, "knee_b": 0.2})
	pose[Pose.LEAN] = -0.06
	pose[Pose.ARM_F] = 2.75
	pose[Pose.ELBOW_F] = 0.35
	pose[Pose.ARM_B] = 2.95
	pose[Pose.ELBOW_B] = 0.3
	return pose


func _get_finisher_pose() -> PackedFloat32Array:
	var state: PlayerExecuteState = get_parent().state_machine.get_node(^"Execute")
	return FinisherLibrary.sample(state.move_id, "player", state.get_share())[1] if FinisherLibrary.MOVES.has(state.move_id) else Pose.make()


## Aiming, firing and loading. The barrel lies on the line of the shot; see GunPose.
func _get_gun_pose(progress: float) -> PackedFloat32Array:
	var id: StringName = ranged.id if ranged != null else &"pistol"
	var is_long: bool = WeaponGrip.is_long(id)
	var kick: float = GunPose.get_kick(_shot_age)
	var pose: PackedFloat32Array = Pose.make({"leg_f": 0.45, "leg_b": -0.4, "arm_b": 1.1, "elbow_b": 0.7, "lean": (0.12 if is_long else 0.04) - kick * 0.1, "head": aim_angle * 0.45 - kick * 0.1})
	_set_legs(pose)
	if animation == &"reload":
		pose[Pose.HEAD] = 0.28
		_detail = GunPose.load_up(pose, _look.bulk, id, progress)
		if _detail.held == &"":
			_detail.erase("held")
		if progress > 0.2 and progress < 0.3 and _litter.is_empty() and WeaponGrip.get_grip(id).has("rack"):
			_drop_magazine(StringName("mag_" + String(id)))
		return pose
	_detail = {"action": GunPose.get_action(id, _shot_age)}
	if keeps_blade:
		# One hand on the gun, the other one back with the blade.
		pose[Pose.ARM_B] = -0.9
		pose[Pose.ELBOW_B] = 0.5
		pose[Pose.LEAN] += 0.1
		pose[Pose.HIP_DROP] += 14.0
	GunPose.aim(pose, _look.bulk, id, aim_angle, _get_line(), kick)
	return pose


## With a gun in his hands he still moves, and in the air he draws his legs up.
func _set_legs(pose: PackedFloat32Array) -> void:
	var owner_: Player = get_parent() as Player
	if owner_ == null:
		return
	if owner_.is_airborne():
		pose[Pose.LEG_F] = 1.0
		pose[Pose.KNEE_F] = 1.6
		pose[Pose.LEG_B] = 0.1
		pose[Pose.KNEE_B] = 1.4
	elif absf(owner_.velocity.x) > 40.0:
		var way: float = signf(owner_.velocity.x * owner_.facing)
		var step: PackedFloat32Array = Pose.stride(_phase * way, 0.45, 0.0)
		for joint: int in [Pose.LEG_F, Pose.KNEE_F, Pose.LEG_B, Pose.KNEE_B]:
			pose[joint] = step[joint]


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	if animation == &"fury":
		_draw_fury()
	elif String(animation).begins_with("master_"):
		_draw_ghosts(2, 46.0, melee.color)
	if not _echoes.is_empty():
		_draw_echoes()
	if SwingArt.has_move(animation):
		if melee != null and melee.id == &"fists":
			_draw_streak()
		else:
			_draw_trail()
	var weapon: StringName = _get_shown()
	var off_hand: StringName = &"knife" if weapon == &"knives" else &""
	var off_angle: float = NAN
	if keeps_blade and animation in [&"aim", &"shoot"] and melee != null:
		off_hand = &"knife" if melee.id == &"knives" else melee.id
		off_angle = 2.5
	var place: Transform2D = Transform2D.IDENTITY
	var pose: PackedFloat32Array = _pose
	if animation == &"dodge":
		place = RollArt.get_place(_pose, roll_turn)
		# The blade stays level while the body goes over.
		pose = _pose.duplicate()
		pose[Pose.WEAPON] -= place.get_rotation()
	var face: StringName = _get_face()
	face = Blinker.get_shut(mood) if animation == &"dead" and _time > 0.8 else (face if animation == &"hurt" else _blinker.apply(face))
	if animation in CARRYING:
		_detail.merge({"near": &"splayed", "far": &"splayed"})
	elif melee != null and _get_shown() == &"fists":
		_detail.merge({"near": &"fist", "far": &"fist"})
	elif animation == &"run":
		_detail.far = &"fist"
	_detail.is_mirrored = global_transform.determinant() < 0.0
	_detail.stowed = get_stowed()
	FigureArt.draw(ink, place, _look, pose, weapon, _flash, face, off_hand, off_angle, _detail)
	_draw_litter()


func _get_face() -> StringName:
	if SwingArt.has_move(animation) or animation in [&"execute", &"throw", &"fury"]:
		return &"angry"
	if animation in [&"hurt", &"knockdown"]:
		return &"shocked"
	if _act == &"touch_wrist":
		return &"tender"
	if animation == &"victory":
		return &"neutral"
	if mood == &"determined" and _get_weariness() > 0.6:
		return &"worried"
	return mood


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
		&"fists":
			# A wall of fists, from everywhere at once.
			for i: int in 14:
				var beat: float = floorf(_time * 24.0)
				var side: float = 1.0 if i % 2 == 0 else -1.0
				var at: Vector2 = Vector2(side * (70.0 + 95.0 * absf(sin(i * 5.3 + beat * 2.1))), -120.0 + cos(i * 3.1 + beat) * 88.0)
				ink.draw_line(at - Vector2(side * 74.0, 0), at, Color(FURY_GLOW, 0.5), 9.0)
				ink.draw_circle(at, 13.0, Color(InkArt.INK, 0.8))
				ink.draw_circle(at, 9.5, FURY_GLOW.lightened(0.45))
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


## The wind behind a fist or a boot, from where it really was a moment ago.
func _draw_streak() -> void:
	var progress: float = clampf(_time / _duration, 0.0, 1.0)
	if not LIMBS.has(animation) or progress > 0.72 or progress < 0.08:
		return
	var limb: Array = LIMBS[animation]
	var window: float = 0.3
	var last: Vector2 = Vector2.ZERO
	for i: int in 9:
		var share: float = maxf(progress - window * i / 9.0, 0.0)
		var at: Vector2 = FigureArt.get_joint(SwingArt.get_pose(animation, share), _look.bulk, limb[0], limb[1]).origin
		if i > 0 and at.distance_to(last) > 0.5:
			var thin: float = 1.0 - i / 9.0
			ink.draw_line(last, at, Color(melee.color.lerp(Color.WHITE, 0.4), 0.62 * thin * (1.0 - progress)), 26.0 * thin + 3.0)
			ink.draw_line(last, at, Color(1, 1, 1, 0.7 * thin * (1.0 - progress)), 8.0 * thin + 1.0)
		last = at


## The bright crescent a blade leaves behind, taken from where the hand really was a moment ago.
func _draw_trail() -> void:
	var progress: float = clampf(_time / _duration, 0.0, 1.0)
	if progress > 0.8 or melee == null or animation in SwingArt.FREE_ARMS and animation != &"n_dive":
		return
	var length: float = TRAIL_LENGTHS.get(melee.id, 80.0)
	var outer: PackedVector2Array = []
	var inner: PackedVector2Array = []
	var window: float = 0.16 if animation in SwingArt.TURNING else 0.34
	# Drawing back leaves no trail, only the strike does.
	var start: float = SwingArt.KEYED[animation][1][0] if SwingArt.KEYED.has(animation) else 0.0
	if progress < start:
		return
	for i: int in TRAIL_STEPS:
		var share: float = maxf(progress - window * i / TRAIL_STEPS, start)
		var pose: PackedFloat32Array = SwingArt.get_pose(animation, share)
		var hand: Vector2 = Vector2(0.0, pose[Pose.ROOT_Y]) + FigureArt.get_hand(pose, _look.bulk).rotated(pose[Pose.ROOT])
		var way: Vector2 = Vector2.from_angle(pose[Pose.WEAPON] + pose[Pose.ROOT])
		var thin: float = 1.0 - float(i) / TRAIL_STEPS
		outer.append(hand + way * length)
		inner.append(hand + way * length * lerpf(0.97, 0.42, thin))
		if share <= start:
			break
	if outer.size() < 3:
		return
	var color: Color = (FURY_GLOW if animation == &"fury" else melee.color).lerp(Color.WHITE, 0.55)
	var fade: float = 1.0 - progress / 0.8
	for i: int in outer.size() - 1:
		# Strips, because the arc may cross itself.
		ink.draw_polygon(PackedVector2Array([outer[i], outer[i + 1], inner[i + 1], inner[i]]), PackedColorArray([
			Color(color, 0.85 * fade * (1.0 - float(i) / outer.size())), Color(color, 0.85 * fade * (1.0 - float(i + 1) / outer.size())),
			Color(color, 0.5 * fade * (1.0 - float(i + 1) / outer.size())), Color(color, 0.5 * fade * (1.0 - float(i) / outer.size())),
		]))

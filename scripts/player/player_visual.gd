class_name PlayerVisual
extends Node2D
## Draws Mabullet. States call play(); poses blend, so every move flows into the next.

signal landed

const FURY_GLOW: Color = Color(0.45, 0.85, 1.0)
## How quickly the body reaches a new pose. Attacks snap; everything else eases.
const EASE: float = 16.0
const SNAP: float = 34.0
const TRAIL_LENGTHS: Dictionary = {&"katana": 130.0, &"axe": 105.0, &"knives": 62.0}
const GUN_ANIMATIONS: Array[StringName] = [&"aim", &"shoot", &"reload"]
## Pictures of the blade's way kept for the trail.
## Both hands are busy with something else.
const CARRYING: Array[StringName] = [&"lift", &"carry", &"throw"]
const TRAIL_STEPS: int = 12
const LANDINGS: Array[StringName] = [&"land", &"dodge"]
const IDLE_PAUSE: Vector2 = Vector2(3.0, 7.0)
const GROUND_MOVES: Array[StringName] = [&"idle", &"walk", &"run"]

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
	_blinker.update(delta)
	_phase += delta * (17.0 if animation == &"run" else 10.5)
	_flash = maxf(_flash - delta * 6.0, 0.0)
	var target: PackedFloat32Array = _get_pose(clampf(_time / _duration, 0.0, 1.0))
	_update_rest(delta)
	if _act != &"":
		target = IdleArt.apply(target, _act, _act_time / IdleArt.TIMES[_act])
	if animation in GROUND_MOVES:
		target[Pose.LEAN] += _sway
		target[Pose.HIP_DROP] += absf(_sway) * 34.0
	var speed: float = SNAP if SwingArt.has_move(animation) or animation in [&"shoot", &"parry", &"hurt", &"execute", &"climb", &"dodge", &"throw"] else EASE
	# Spins turn all the way round, so they are not eased.
	var root: float = target[Pose.ROOT]
	_pose = Pose.blend(_pose, target, 1.0 - exp(-speed * delta))
	if animation in SwingArt.TURNING or absf(_pose[Pose.ROOT]) > PI:
		_pose[Pose.ROOT] = root
	queue_redraw()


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


## Each blade is carried in its own way: two hands on the katana, the axe on the shoulder, knives low and wide.
func _apply_grip(pose: PackedFloat32Array) -> void:
	var is_swing: bool = SwingArt.has_move(animation)
	var is_resting: bool = animation in [&"idle", &"walk"]
	match melee.id:
		&"katana":
			if is_swing and not animation in SwingArt.TURNING or is_resting:
				FigureArt.hold_with_both(pose, _look.bulk, -13.0)
		&"axe":
			if is_resting:
				pose[Pose.ARM_F] = 0.75
				pose[Pose.ELBOW_F] = 2.0
				pose[Pose.WEAPON] = -2.3
				pose[Pose.LEAN] -= 0.05
			elif is_swing and not animation in SwingArt.FREE_ARMS:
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
		&"throw":
			if progress < 0.33:
				return Pose.make({"lean": -0.4, "drop": 4.0, "head": 0.2, "leg_f": 0.6, "knee_f": 0.8, "leg_b": -0.4, "arm_f": 3.5, "elbow_f": 0.4, "arm_b": 3.3, "elbow_b": 0.4})
			return Pose.make({"lean": 0.62, "drop": 22.0, "leg_f": 1.0, "knee_f": 1.0, "leg_b": -0.85, "arm_f": 1.35, "elbow_f": 0.0, "arm_b": 1.2, "elbow_b": 0.0})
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
			return RollArt.get_pose(roll_turn, smoothstep(0.75, 1.0, progress) if roll_turn >= 1.0 else 0.0, melee.id if melee != null else &"")
		&"aim", &"shoot", &"reload":
			var kick: float = (1.0 - progress) * 0.28 if animation == &"shoot" else 0.0
			var pose: Dictionary = {"arm_f": PI * 0.5 + kick, "elbow_f": 0.0, "weapon": -kick, "leg_f": 0.45, "leg_b": -0.4, "arm_b": 1.1, "elbow_b": 0.7, "lean": 0.04 - kick * 0.4}
			if ranged != null and ranged.id != &"pistol":
				# Long guns rest at the shoulder, with the other hand under the barrel.
				pose.merge({"arm_f": 1.25 + kick, "elbow_f": 0.35, "weapon": -kick * 0.7, "arm_b": 1.45 + kick, "elbow_b": 0.1, "lean": 0.12 - kick * 0.5}, true)
			if animation == &"reload":
				pose.merge(_get_reload(progress), true)
			var result: PackedFloat32Array = Pose.make(pose)
			if keeps_blade:
				# One hand on the gun, the other one back with the blade.
				result[Pose.ARM_B] = -0.9
				result[Pose.ELBOW_B] = 0.5
				result[Pose.LEAN] += 0.1
				result[Pose.HIP_DROP] += 14.0
			elif animation != &"reload":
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
	var tired: float = _get_weariness()
	var breath: float = sin(_time * lerpf(2.6, 5.2, tired)) * lerpf(1.0, 2.4, tired)
	# Now and then he looks round.
	var look: float = 0.22 * smoothstep(0.0, 0.5, sin(_time * 0.7) - 0.75)
	if not shows_weapon:
		return Pose.make({"drop": 1.0, "arm_f": 0.08, "elbow_f": 0.2 + breath * 0.03, "arm_b": -0.05, "elbow_b": 0.2, "leg_f": 0.1, "knee_f": 0.05, "leg_b": -0.12, "knee_b": 0.05, "lean": breath * 0.012})
	return Pose.make({"drop": 6.0 + breath * 1.6 + tired * 12.0, "arm_f": 0.55 + breath * 0.05, "elbow_b": 1.3 + breath * 0.06, "lean": 0.06 + breath * 0.012 + tired * 0.2, "head": -look + breath * 0.02 + tired * 0.12})


## Arms up under the weight, legs walking below.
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
	return FinisherLibrary.sample(state.weapon, "player", state.get_share())[1] if FinisherLibrary.MOVES.has(state.weapon) else Pose.make()


## The hands do what the gun needs: change a magazine, or feed shells one by one.
func _get_reload(progress: float) -> Dictionary:
	if ranged != null and ranged.id == &"shotgun":
		var push: float = absf(sin(progress * PI * 4.0))
		return {"arm_f": 0.95, "elbow_f": 0.9, "weapon": -0.15, "arm_b": 0.75 + push * 0.3, "elbow_b": 1.35 - push * 0.35, "head": 0.3, "lean": 0.14}
	var pull: float = sin(minf(progress * 2.0, 1.0) * PI)
	var slap: float = smoothstep(0.72, 0.8, progress) * (1.0 - smoothstep(0.84, 0.95, progress))
	return {"arm_f": 0.85, "elbow_f": 0.95, "weapon": -0.25 + slap * 0.2, "arm_b": 0.85 - pull * 0.75, "elbow_b": 1.2 - pull * 0.7, "head": 0.28, "lean": 0.1}


func _draw() -> void:
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	if animation == &"fury":
		_draw_fury()
	elif String(animation).begins_with("master_"):
		_draw_ghosts(2, 46.0, melee.color)
	if SwingArt.has_move(animation):
		_draw_trail()
	var weapon: StringName = &""
	if animation == &"execute":
		weapon = get_parent().state_machine.get_node(^"Execute").weapon
	elif animation in GUN_ANIMATIONS:
		weapon = ranged.id if ranged != null else &""
	elif shows_weapon and melee != null and not animation in CARRYING:
		weapon = melee.id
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
	FigureArt.draw(ink, place, _look, pose, weapon, _flash, face, off_hand, off_angle)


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
		var hand: Vector2 = Vector2(0.0, pose[Pose.ROOT_Y]) + FigureArt.get_hand(pose).rotated(pose[Pose.ROOT])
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

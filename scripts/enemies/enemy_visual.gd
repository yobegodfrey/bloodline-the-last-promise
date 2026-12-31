class_name EnemyVisual
extends Node2D
## Draws an enemy and its warnings. Yellow warnings can be parried, red ones cannot.

const PARRY_COLOR: Color = WarningArt.YELLOW
const DANGER_COLOR: Color = WarningArt.RED
const WEAPONS: Dictionary = {
	&"gunman": &"revolver", &"assassin": &"knife", &"elite_fighter": &"machete", &"mini_boss": &"pipe", &"street_enforcer": &"chain",
	&"shield_bearer": &"", &"bruiser": &"", &"street_fighter": &"",
}
## States in which a long gun is simply carried.
const CARRYING: Array[Enemy.State] = [Enemy.State.PATROL, Enemy.State.ALERT, Enemy.State.ENGAGE, Enemy.State.RECOVER, Enemy.State.RALLY]
## States in which a body has no grip left to speak of.
const LIMP: Array[Enemy.State] = [
	Enemy.State.STAGGER, Enemy.State.KNOCKDOWN, Enemy.State.LAUNCHED, Enemy.State.DEAD, Enemy.State.EXECUTED, Enemy.State.GETUP, Enemy.State.SCRIPTED,
]
## How long a wound spurts after a cut, and the time between two drops.
const SPURT_TIME: float = 0.9
const SPURT_STEP: float = 0.05
## A spin goes on for this long after the blow.
const SPIN_TAIL: float = 0.14
## Blows and habits that need the other hand.
const HANDY: Array[StringName] = [&"cross", &"shield_bash", &"high_kick", &"flip_kick", &"roll", &"sweep", &"beckon", &"stretch", &"crack_knuckles"]

var ink: InkBatch = InkBatch.new()

@export var enemy: Enemy

var _flinch: float = 0.0
var _clock: float = 0.0
var _phase: float = 0.0
var _pose: PackedFloat32Array = Pose.make()
var _look: FigureLook
var _weapon: StringName = &""
var _was_up: bool = false
var _blinker: Blinker = Blinker.new()
## Which way the last blow bent him: 0 the head, 1 the stomach, 2 the shoulder.
var _hit_side: int = 0
## Set by a hard blow: he is still turning away from it.
var _reel: float = 0.0
var _act: StringName = &""
var _act_time: float = 0.0
var _act_wait: float = randf_range(1.0, 4.0)
## Seconds since his last shot.
var _shot_age: float = 9.0
## How firmly the other hand is on the weapon, from 0 to 1.
var _support: float = 0.0
## How much of a roll is drawn, from 0 to 1. Nothing is turned at either end.
var _roll: float = 0.0
## Where the head was last drawn, seen from this node, and how far its eyes were open.
var _face: Transform2D = Transform2D.IDENTITY
var _openness: float = 1.0
## What is left of him to draw, how he stood when he was cut, and how long the wound still spurts.
var _parts: int = FigureArt.WHOLE
var _cut_pose: PackedFloat32Array
var _spurt: float = 0.0
var _spurt_wait: float = 0.0


func _ready() -> void:
	_look = Cast.get_look(enemy.data.id, enemy.outfit)
	_weapon = enemy.data.weapon if enemy.data.weapon != &"" else WEAPONS.get(enemy.data.id, &"")
	_clock = randf() * 5.0
	enemy.severed.connect(_on_severed)
	enemy.get_node("Health").damaged.connect(func(hit: HitData, _amount: float) -> void:
		_flinch = 1.0
		_act = &""
		if hit.kind != HitData.Kind.LIGHT:
			_reel = 1.0
		_hit_side = (_hit_side + 1 + randi() % 4) % 5)


func _process(delta: float) -> void:
	_clock += delta
	_shot_age += delta
	_blinker.update(delta)
	_phase += delta * clampf(enemy.velocity.length() / 26.0, 0.0, 19.0)
	_flinch = maxf(_flinch - delta * 5.0, 0.0)
	_reel = maxf(_reel - delta * 3.2, 0.0)
	_update_act(delta)
	if _spurt > 0.0:
		_bleed(delta)
	if _was_up and enemy.is_grounded():
		ImpactEffect.spawn(enemy.get_parent(), enemy.global_position + Vector2(0.0, -enemy.height), ImpactEffect.Style.DUST, Color(0.8, 0.78, 0.8), 60.0 * enemy.data.size)
	_was_up = not enemy.is_grounded()
	var roll: Vector2 = enemy.get_roll()
	var speed: float = 36.0 if roll.x >= 0.0 or enemy.state in [Enemy.State.STRIKE, Enemy.State.STAGGER, Enemy.State.EXECUTED] else 15.0
	var target: PackedFloat32Array = _get_pose()
	if WeaponGrip.is_long(_weapon) and enemy.state in CARRYING:
		var is_running: bool = enemy.velocity.length() > enemy.data.walk_speed * 1.2
		GunPose.carry(target, _look.bulk, _weapon, is_running, sin(_phase) if enemy.velocity.length() > 40.0 else sin(_clock * 2.2) * 0.5)
	if roll.x >= 0.0:
		target = RollArt.get_pose(roll.x, smoothstep(0.0, 1.0, roll.y), &"")
		_roll = roll.x
	elif _roll > 0.0 and _roll < 1.0:
		# Struck in the middle of it: the shortest way back onto his feet.
		_roll = move_toward(_roll, roundf(_roll), delta * 5.0)
	if _act != &"":
		target = IdleArt.apply(target, _act, _act_time / IdleArt.TIMES[_act])
	if _reel > 0.0 and enemy.is_grounded() and enemy.state != Enemy.State.DEAD:
		# Thrown off his feet for a moment, whatever he was doing.
		target[Pose.LEAN] -= 0.3 * _reel
		target[Pose.HEAD] -= 0.35 * _reel
	_pose = Pose.blend(_pose, target, 1.0 - exp(-speed * delta))
	if _is_turning():
		# A full turn is never eased, or it would wind back.
		_pose[Pose.ROOT] = _get_turn()
	# Put on last, so that the hand stays on the weapon while poses flow into each other.
	_support = move_toward(_support, float(_wants_both_hands()), delta * 11.0)
	if _parts == FigureArt.WHOLE:
		WeaponGrip.attach(_pose, _look.bulk, _weapon, smoothstep(0.0, 1.0, _support))
	# The Performance profile changes poses 30 times a second. Movement stays at full rate.
	var skips: bool = SettingsManager.get_value(&"performance_mode") and (Engine.get_process_frames() + get_instance_id()) % 2 == 0
	if not skips and InkBatch.is_near_view(self, 260.0):
		queue_redraw()


## The part goes over to GoreLayer in the pose in which it is drawn at this moment, so nothing jumps.
func _on_severed(cut: StringName, hit: HitData) -> void:
	_parts = FigureArt.WHOLE & ~int(Dismemberment.PARTS[cut])
	_cut_pose = _pose.duplicate()
	_spurt = SPURT_TIME
	_spurt_wait = 0.0
	_act = &""
	get_tree().call_group(&"gore", &"throw_piece", cut, global_transform * _get_base() * _get_place(), _look, _pose, _weapon if cut in [&"arm", &"forearm", &"waist"] else &"", hit, Dismemberment.get_side(hit))


func _get_base() -> Transform2D:
	return Transform2D(0.0, Vector2(enemy.facing, 1.0) * enemy.data.size, 0.0, Vector2(0.0, -enemy.height))


## The turn of a roll: about the middle of the body, with the lowest part on the ground.
func _get_place() -> Transform2D:
	return RollArt.get_place(_pose, _roll)


## A spin turns him round once, so that everybody sees why it hits behind him as well. 1 is his usual side, -1 the other.
func _get_twist() -> float:
	if enemy.attack.move == null or enemy.attack.move.style != &"spin" or not enemy.state in [Enemy.State.STRIKE, Enemy.State.RECOVER]:
		return 1.0
	var active: float = enemy.attack.move.attack.active
	var age: float = enemy.time + (active if enemy.state == Enemy.State.RECOVER else 0.0)
	var turn: float = cos(TAU * clampf(age / (active + SPIN_TAIL), 0.0, 1.0))
	# Never as thin as a sheet of paper.
	return turn if absf(turn) > 0.25 else (0.25 if turn >= 0.0 else -0.25)


## Where his head is on the screen. A head of radius 1 around the origin, as in HeadArt, lands on the drawn one.
func get_face() -> Transform2D:
	return get_global_transform_with_canvas() * _face


func get_look() -> FigureLook:
	return _look


## How far his eyes are open, from 0 to 1. A head that is gone has none.
func get_openness() -> float:
	return _openness if _parts & FigureArt.Part.HEAD else 0.0


## The wound beats a few times, weaker each time.
func _bleed(delta: float) -> void:
	_spurt -= delta
	_spurt_wait -= delta
	if _spurt_wait > 0.0:
		return
	_spurt_wait = SPURT_STEP
	var wound: Transform2D = global_transform * _get_base() * _get_place() * FigureArt.get_joint(_pose, _look.bulk, Dismemberment.JOINTS[enemy.cut])
	var way: Vector2 = wound.x.normalized()
	if enemy.cut == &"waist":
		way = Vector2.UP
	var beat: float = (0.45 + 0.55 * absf(sin(_spurt * 11.0))) * _spurt / SPURT_TIME
	get_tree().call_group(&"blood", &"drip", wound.origin, way * 620.0 * beat, 6.5)


## Called for every shot, so gun and body kick with it.
func note_shot() -> void:
	_shot_age = 0.0


## The gun in his hands. Somebody without one still needs a flash.
func get_gun() -> StringName:
	return _weapon if WeaponGrip.is_gun(_weapon) else &"pistol"


## The end of the barrel while he aims, seen from his feet on the ground plane.
func get_muzzle() -> Vector2:
	var size: float = enemy.data.size
	if not WeaponGrip.is_gun(_weapon):
		return Vector2(0.0, -enemy.height - EnemyProjectile.FLIGHT_HEIGHT) + enemy.attack.direction * EnemyProjectile.MUZZLE
	var at: Vector2 = GunPose.get_muzzle(_weapon, _get_tilt(), EnemyProjectile.FLIGHT_HEIGHT / size) * size
	return Vector2(at.x * enemy.facing, at.y - enemy.height)


## The direction of his shot for a figure that faces right.
func _get_tilt() -> float:
	return atan2(enemy.attack.direction.y, enemy.attack.direction.x * enemy.facing)


func _wants_both_hands() -> bool:
	if enemy.state in LIMP or _act in HANDY or _get_style() in HANDY:
		return false
	var is_aiming: bool = enemy.is_attacking() and enemy.attack.move != null and enemy.attack.move.kind == EnemyMove.Kind.SHOT
	return WeaponGrip.get_grip(_weapon).has("steady") or is_aiming and WeaponGrip.is_gun(_weapon)


## Something to do while others have their turn.
func _update_act(delta: float) -> void:
	if enemy.state != Enemy.State.ENGAGE and enemy.state != Enemy.State.PATROL or enemy.velocity.length() > 60.0 or enemy.brain.chosen != null:
		_act = &""
		return
	if _act != &"":
		_act_time += delta
		if _act_time >= IdleArt.TIMES[_act]:
			_act = &""
			_act_wait = randf_range(1.6, 4.6)
		return
	_act_wait -= delta
	if _act_wait <= 0.0:
		_act_time = 0.0
		_act = _choose_act()


func _choose_act() -> StringName:
	if enemy.state == Enemy.State.PATROL:
		return [&"stretch", &"look_round", &"shift", &"spit"].pick_random()
	if enemy.data.slot == EnemyData.Slot.RANGED:
		return [&"check_gun", &"look_round", &"shift", &"roll_neck"].pick_random()
	if enemy.data.size > 1.2:
		return [&"crack_knuckles", &"roll_neck", &"laugh", &"beckon"].pick_random()
	if enemy.data.vaults:
		return [&"bounce", &"beckon", &"bounce", &"roll_neck"].pick_random()
	return [&"beckon", &"point", &"spit", &"tap_weapon", &"roll_neck", &"bounce"].pick_random()


func _is_turning() -> bool:
	return enemy.is_vaulting or _get_style() == &"flip_kick" and enemy.state == Enemy.State.STRIKE


func _get_turn() -> float:
	if enemy.is_vaulting:
		return TAU * clampf(enemy.velocity.x * enemy.facing / maxf(absf(enemy.velocity.x), 1.0), -1.0, 1.0) * enemy.get_vault_share()
	return -TAU * clampf(enemy.time / maxf(enemy.attack.move.attack.active, 0.01), 0.0, 1.0)


## The body language of the present blow, or empty.
func _get_style() -> StringName:
	if enemy.attack.move == null or enemy.attack.move.kind != EnemyMove.Kind.MELEE and enemy.attack.move.style == &"":
		return &""
	return EnemySwingArt.get_style(enemy.attack.move, _weapon)


func _get_pose() -> PackedFloat32Array:
	if enemy.is_vaulting:
		return Pose.make({"drop": -20.0, "lean": 0.5, "leg_f": 1.6, "knee_f": 2.2, "leg_b": 1.3, "knee_b": 2.1, "arm_f": 1.0, "elbow_f": 1.4, "arm_b": 0.9, "elbow_b": 1.4})
	if enemy.state == Enemy.State.PATROL and enemy.velocity.length() <= 40.0:
		# Unaware: weight on one leg, weapon down.
		return Pose.make({"drop": 2.0, "lean": -0.04, "head": 0.25 * sin(_clock * 0.9), "arm_f": 0.15, "elbow_f": 0.35, "arm_b": 0.1, "elbow_b": 0.5, "leg_f": 0.16, "knee_f": 0.05, "leg_b": -0.12, "weapon": 1.3})
	match enemy.state:
		Enemy.State.WINDUP:
			return _get_windup()
		Enemy.State.STRIKE:
			if _get_style() != &"":
				return Pose.make(EnemySwingArt.get_strike(_get_style()))
			match enemy.attack.move.kind:
				EnemyMove.Kind.LOB:
					return Pose.make({"lean": 0.3, "arm_f": 2.0, "elbow_f": 0.1, "arm_b": -0.4, "leg_f": 0.7, "knee_f": 0.4, "leg_b": -0.6})
				EnemyMove.Kind.SHOT:
					return _get_gun_pose(1.0)
				EnemyMove.Kind.SLAM:
					return Pose.make({"lean": 0.75, "drop": 34.0, "arm_f": 0.7, "elbow_f": 0.0, "arm_b": 0.6, "elbow_b": 0.0, "leg_f": 0.9, "knee_f": 1.4, "leg_b": -0.6, "weapon": 0.8})
				EnemyMove.Kind.CHARGE:
					return Pose.stride(_phase, 1.0, 0.65)
			if _is_kick():
				return Pose.make({"lean": -0.5, "head": 0.3, "leg_f": 1.62, "knee_f": 0.0, "leg_b": -0.12, "knee_b": 0.15, "arm_f": -0.5, "elbow_f": 1.0, "arm_b": 0.9, "elbow_b": 1.0})
			return Pose.make({"lean": 0.35, "arm_f": 1.6, "elbow_f": 0.0, "weapon": 0.1, "leg_f": 0.85, "knee_f": 0.7, "leg_b": -0.75, "knee_b": 0.1, "arm_b": -0.5})
		Enemy.State.RALLY:
			var shake: float = sin(_clock * 16.0) * 0.14
			return Pose.make({"lean": -0.2, "head": -0.45, "arm_f": 2.9 + shake, "elbow_f": 0.3, "arm_b": 0.9, "elbow_b": 1.6, "leg_f": 0.5, "leg_b": -0.5, "weapon": -1.2})
		Enemy.State.RECOVER:
			if _get_style() != &"" and enemy.time < 0.16:
				# The blow is held for a moment before he sinks.
				return Pose.make(EnemySwingArt.get_strike(_get_style()))
			return Pose.make({"lean": 0.5, "head": 0.25, "arm_f": 0.25, "elbow_f": 0.3, "arm_b": 0.1, "elbow_b": 0.4, "drop": 16.0, "leg_f": 0.7, "knee_f": 0.8, "weapon": 1.2})
		Enemy.State.BLOCK:
			return Pose.make({"lean": -0.1, "arm_f": 1.5, "elbow_f": 1.4, "arm_b": 1.6, "elbow_b": 1.3, "drop": 14.0, "leg_f": 0.55, "knee_f": 0.6, "weapon": -1.4})
		Enemy.State.STAGGER:
			return _get_stagger()
		Enemy.State.LAUNCHED:
			var roll: float = sin(_clock * 5.0) * 0.12
			return Pose.make({"root": -0.95 + roll, "root_y": -34.0, "lean": -0.35, "head": -0.4, "arm_f": 2.2 + roll, "elbow_f": 0.3, "arm_b": 1.7, "elbow_b": 0.4, "leg_f": 0.9, "knee_f": 0.9, "leg_b": 0.1, "knee_b": 0.7, "drop": 0.0, "weapon": 0.4})
		Enemy.State.EXECUTED:
			if enemy.executioner != null and enemy.executioner.target == enemy:
				return FinisherLibrary.sample(enemy.executioner.move_id, "enemy", enemy.executioner.get_share())[1]
			return _get_stagger()
		Enemy.State.DEAD:
			return _get_death()
		Enemy.State.GETUP:
			return Pose.make({"drop": 40.0, "lean": 0.7, "head": -0.2, "leg_f": 1.4, "knee_f": 2.0, "leg_b": -0.3, "knee_b": 1.6, "arm_f": 0.5, "elbow_f": 0.1, "arm_b": 0.8, "elbow_b": 0.3, "weapon": 1.2})
		Enemy.State.DODGE:
			return Pose.make({"lean": -0.6, "drop": 26.0, "leg_f": 1.0, "knee_f": 0.6, "leg_b": -0.2, "knee_b": 1.2, "arm_f": 1.0})
		Enemy.State.SCRIPTED:
			return Pose.make({"lean": -0.12, "head": -0.15, "arm_f": 2.7, "elbow_f": 0.3, "arm_b": 2.5, "elbow_b": 0.4, "leg_f": 0.45, "leg_b": -0.45, "weapon": -1.5})
		Enemy.State.KNOCKDOWN:
			if not enemy.is_grounded():
				return Pose.make({"root": -1.1, "root_y": -26.0, "lean": -0.3, "head": -0.3, "arm_f": 1.9, "elbow_f": 0.4, "arm_b": 1.4, "leg_f": 0.9, "knee_f": 0.7, "leg_b": 0.3, "knee_b": 0.5, "drop": 0.0, "weapon": 0.6})
			return Pose.make({"root": -PI * 0.5, "root_y": -18.0, "arm_f": 0.9, "elbow_f": 0.2, "arm_b": -0.6, "leg_f": 0.5, "knee_f": 0.7, "leg_b": 0.0, "drop": 0.0, "weapon": 0.6})
	if enemy.velocity.length() > 40.0:
		var fast: bool = enemy.velocity.length() > enemy.data.walk_speed * 1.2
		return Pose.stride(_phase, 0.85 if fast else 0.45, 0.25 if fast else 0.06)
	if enemy.data.size > 1.2:
		# The heavy ones stand wide with their arms out.
		return Pose.make({"drop": 14.0 + sin(_clock * 2.0) * 2.5, "lean": 0.14, "arm_f": 0.5 + sin(_clock * 2.0) * 0.06, "elbow_f": 0.8, "arm_b": -0.15, "elbow_b": 0.9, "leg_f": 0.5, "knee_f": 0.4, "leg_b": -0.45})
	if enemy.data.id in [&"assassin", &"duelist", &"razor"]:
		return Pose.make({"drop": 24.0 + sin(_clock * 4.0) * 2.0, "lean": 0.38, "head": -0.25, "arm_f": 1.1, "elbow_f": 0.8, "arm_b": -0.7, "elbow_b": 0.5, "leg_f": 0.95, "knee_f": 1.2, "leg_b": -0.55, "knee_b": 0.6, "weapon": -0.3})
	if _get_wounds() >= 2:
		# Badly hurt: bent over, one arm across the wound.
		return Pose.make({"drop": 20.0 + sin(_clock * 4.5) * 3.0, "lean": 0.42, "head": 0.2, "arm_f": 0.55, "elbow_f": 1.2, "arm_b": 0.5, "elbow_b": 2.1, "leg_f": 0.6, "knee_f": 0.9, "leg_b": -0.35, "knee_b": 0.5})
	return Pose.make({"drop": 6.0 + sin(_clock * 3.0) * 2.0, "arm_f": 0.75 + sin(_clock * 3.0) * 0.05, "elbow_f": 1.5, "arm_b": 0.6, "elbow_b": 1.6})


func _get_stagger() -> PackedFloat32Array:
	if enemy.is_finishable():
		# On his last legs, swaying: this is the moment.
		var sway: float = sin(_clock * 5.0) * 0.1
		return Pose.make({"lean": 0.25 + sway, "head": 0.4, "drop": 26.0, "arm_f": 0.15 + sway, "elbow_f": 0.2, "arm_b": 0.1, "elbow_b": 0.3, "leg_f": 0.7, "knee_f": 1.2, "leg_b": -0.2, "knee_b": 0.9, "weapon": 1.5})
	match _hit_side:
		1:
			return Pose.make({"lean": 0.62, "head": 0.4, "drop": 18.0, "arm_f": 0.6, "elbow_f": 1.9, "arm_b": 0.5, "elbow_b": 1.9, "leg_f": 0.6, "knee_f": 0.9, "leg_b": -0.3, "weapon": 1.4})
		2:
			return Pose.make({"lean": -0.3, "head": 0.3, "arm_f": -1.1, "elbow_f": 0.3, "arm_b": 0.9, "elbow_b": 0.8, "leg_f": 0.3, "knee_f": 0.4, "leg_b": -0.5, "weapon": 2.2})
		3:
			# Spun half round.
			return Pose.make({"lean": 0.35, "head": -0.6, "arm_f": 1.9, "elbow_f": 0.8, "arm_b": -1.2, "elbow_b": 0.5, "leg_f": -0.2, "leg_b": 0.4, "knee_b": 0.5, "drop": 12.0, "weapon": 2.4})
		4:
			# One leg gives way.
			return Pose.make({"lean": 0.3, "head": 0.5, "arm_f": 0.9, "elbow_f": 0.4, "arm_b": -0.4, "elbow_b": 0.6, "leg_f": 1.2, "knee_f": 1.9, "leg_b": -0.3, "knee_b": 0.5, "drop": 30.0, "weapon": 1.6})
	return Pose.make({"lean": -0.45, "head": -0.55, "arm_f": -0.4, "elbow_f": 0.4, "arm_b": -0.7, "elbow_b": 0.3, "leg_f": 0.5, "knee_f": 0.5, "weapon": 1.8})


## 0 unhurt, 1 bleeding, 2 badly hurt.
func _get_wounds() -> int:
	var share: float = enemy.health.current / enemy.health.maximum
	return 2 if share <= 0.33 else (1 if share <= 0.66 else 0)


## How somebody falls depends on what struck him.
func _get_death() -> PackedFloat32Array:
	if enemy.cut != &"":
		return _get_cut_death()
	var on_back: Dictionary = {"root": -PI * 0.5, "root_y": -18.0, "arm_f": 0.9, "elbow_f": 0.2, "arm_b": -0.6, "leg_f": 0.5, "knee_f": 0.7, "leg_b": 0.0, "drop": 0.0, "weapon": 0.6}
	var on_face: Dictionary = {"root": PI * 0.47, "root_y": -18.0, "lean": 0.1, "head": 0.2, "arm_f": 2.4, "elbow_f": 0.4, "arm_b": 0.4, "leg_f": 0.1, "knee_f": 0.2, "leg_b": -0.1, "drop": 0.0, "weapon": 0.6}
	var kneeling: Dictionary = FinisherLibrary.KNEEL.merged({"lean": 0.25, "head": 0.6})
	var hit: HitData = enemy.last_hit
	if hit == null:
		return Pose.make(on_back)
	var is_flying: bool = not enemy.is_grounded()
	if enemy.data.is_boss:
		return Pose.make(kneeling if enemy.time < 0.75 else on_back)
	if hit.is_execution:
		if hit.weapon == &"rifle":
			return Pose.make(on_back)
		if hit.weapon != &"shotgun":
			return Pose.make(kneeling if enemy.time < 0.3 else (on_back if hit.weapon == &"pistol" else on_face))
	match hit.weapon:
		&"katana":
			# Turns with the cut, stands a moment, folds.
			if enemy.time < 0.34:
				return Pose.make({"lean": -0.2, "head": -0.4, "arm_f": 1.9, "elbow_f": 0.5, "arm_b": -0.9, "elbow_b": 0.3, "leg_f": 0.2, "leg_b": -0.4, "weapon": 2.6})
			return Pose.make(kneeling if enemy.time < 0.62 else on_face)
		&"knives":
			if enemy.time < 0.5:
				return Pose.make({"lean": 0.55, "head": 0.4, "drop": 22.0, "arm_f": 0.5, "elbow_f": 2.2, "arm_b": 0.4, "elbow_b": 2.2, "leg_f": 0.5, "knee_f": 1.0, "leg_b": -0.2, "knee_b": 0.7})
			return Pose.make(on_face)
		&"rifle":
			if enemy.time < 0.32:
				var jerk: float = sin(enemy.time * 70.0) * 0.35
				return Pose.make({"lean": -0.35 + jerk, "head": -0.4 - jerk, "arm_f": 1.3 + jerk, "arm_b": 0.9 - jerk, "leg_f": 0.4, "leg_b": -0.4})
			return Pose.make(on_back)
		&"pistol":
			return Pose.make({"lean": -0.6, "head": -0.9, "arm_f": 0.6, "arm_b": 0.2, "leg_f": 0.4, "leg_b": -0.3} if enemy.time < 0.2 else on_back)
	if is_flying:
		# Axe, shotgun and blasts throw him, arms and legs last.
		return Pose.make({"root": -1.0 - enemy.time * 3.2, "root_y": -50.0, "lean": 0.4, "arm_f": 2.3, "elbow_f": 0.2, "arm_b": 1.8, "leg_f": 1.3, "knee_f": 0.4, "leg_b": 0.8, "knee_b": 0.3, "drop": 0.0})
	return Pose.make(on_back)


## Each cut has its own way of falling. Large people take longer to understand what has happened.
func _get_cut_death() -> PackedFloat32Array:
	var time: float = enemy.time / (1.35 if enemy.data.size > Dismemberment.LARGE else 1.0)
	var is_clean: bool = enemy.last_hit.weapon == &"katana"
	var on_back: Dictionary = {"root": -PI * 0.5, "root_y": -18.0, "arm_f": 0.9, "elbow_f": 0.2, "arm_b": -0.6, "leg_f": 0.5, "knee_f": 0.7, "leg_b": 0.0, "drop": 0.0, "weapon": 0.6}
	var on_face: Dictionary = {"root": PI * 0.47, "root_y": -18.0, "lean": 0.1, "head": 0.2, "arm_f": 2.2, "elbow_f": 0.4, "arm_b": 0.4, "leg_f": 0.1, "knee_f": 0.2, "leg_b": -0.1, "drop": 0.0, "weapon": 0.6}
	if enemy.died_lying:
		return Pose.make(on_back)
	if not enemy.is_grounded():
		return Pose.make({"root": -1.0 - enemy.time * 2.6, "root_y": -50.0, "lean": 0.4, "arm_f": 2.3, "elbow_f": 0.2, "arm_b": 1.8, "leg_f": 1.3, "knee_f": 0.4, "leg_b": 0.8, "knee_b": 0.3, "drop": 0.0})
	if is_clean and enemy.time < GoreLayer.SLIDE_TIME:
		return _cut_pose
	var kneeling: Dictionary = FinisherLibrary.KNEEL.merged({"lean": 0.12})
	match enemy.cut:
		&"head":
			# The body does not know it yet.
			if time < 0.4 and not enemy.last_hit.is_execution:
				return Pose.make({"lean": -0.12 + sin(_clock * 17.0) * 0.05, "drop": 8.0, "arm_f": 0.35, "elbow_f": 0.25, "arm_b": 0.1, "elbow_b": 0.25, "leg_f": 0.3, "knee_f": 0.3, "leg_b": -0.25, "weapon": 1.6})
			return Pose.make(kneeling if time < 0.85 else (on_face if is_clean else on_back))
		&"arm", &"forearm":
			# He reels, and the other hand goes to the wound.
			var hold: Dictionary = {"arm_b": 0.75, "elbow_b": 2.35, "arm_f": 0.3 + sin(_clock * 20.0) * 0.12, "elbow_f": 0.4}
			if time < 0.5 and not enemy.last_hit.is_execution:
				return Pose.make({"lean": -0.32, "head": -0.45, "drop": 12.0, "leg_f": 0.55, "knee_f": 0.6, "leg_b": -0.45, "knee_b": 0.3}.merged(hold))
			return Pose.make(kneeling.merged({"lean": 0.45, "head": 0.4}, true).merged(hold, true) if time < 1.05 else on_face)
		&"leg", &"shin":
			# Nothing carries that side any more.
			if time < 0.16:
				return Pose.make({"lean": 0.35, "root": 0.22, "drop": 26.0, "leg_f": 0.5, "knee_f": 0.9, "leg_b": -0.1, "knee_b": 0.7, "arm_f": 1.7, "elbow_f": 0.3, "arm_b": 1.3, "elbow_b": 0.4})
			if time < 0.36:
				return Pose.make({"lean": 0.4, "root": 0.75, "root_y": -8.0, "drop": 34.0, "leg_f": 0.5, "knee_f": 0.9, "leg_b": -0.3, "knee_b": 0.9, "arm_f": 2.3, "elbow_f": 0.2, "arm_b": 2.0, "elbow_b": 0.3})
			return Pose.make(on_face)
		&"waist":
			# Only the legs are left to stand here.
			if time < 0.42:
				return Pose.make({"drop": 8.0 + time * 30.0, "leg_f": 0.3, "knee_f": 0.3 + sin(_clock * 23.0) * 0.12, "leg_b": -0.28, "knee_b": 0.25})
			return Pose.make({"drop": 52.0, "leg_f": 1.5, "knee_f": 2.0, "leg_b": 0.2, "knee_b": 1.9} if time < 0.72 else on_back)
	return Pose.make(on_back)


## Blows that knock down are kicks, unless a heavy weapon does the work.
func _is_kick() -> bool:
	var move: EnemyMove = enemy.attack.move
	return move.kind == EnemyMove.Kind.MELEE and move.attack.knocks_down and not _weapon in [&"hook", &"cleaver", &"chain"] and enemy.data.size <= 1.25


func _get_windup() -> PackedFloat32Array:
	var tremble: float = sin(_clock * 40.0) * 0.03
	if _get_style() != &"":
		var drawn: PackedFloat32Array = Pose.make(EnemySwingArt.get_windup(_get_style()))
		drawn[Pose.ARM_F] += tremble
		drawn[Pose.LEAN] += tremble * 0.5
		return drawn
	match enemy.attack.move.kind:
		EnemyMove.Kind.LOB:
			return Pose.make({"lean": -0.35, "arm_f": -2.4 + tremble, "elbow_f": 0.8, "arm_b": 1.4, "elbow_b": 0.2, "leg_f": 0.5, "leg_b": -0.6, "knee_b": 0.5})
		EnemyMove.Kind.SHOT:
			return _get_gun_pose(smoothstep(0.0, 0.3, enemy.attack.get_warning_progress()))
		EnemyMove.Kind.SLAM:
			return Pose.make({"lean": -0.3, "arm_f": 2.9 + tremble, "elbow_f": 0.4, "arm_b": 2.8, "elbow_b": 0.5, "leg_f": 0.5, "leg_b": -0.5, "weapon": -1.7})
		EnemyMove.Kind.CHARGE:
			return Pose.make({"lean": 0.6 + tremble, "drop": 30.0, "leg_f": 0.95, "knee_f": 1.4, "leg_b": -0.7, "knee_b": 0.5, "arm_f": -0.5, "arm_b": -0.7, "weapon": 1.5})
	if _is_kick():
		return Pose.make({"lean": -0.12 + tremble, "leg_f": 1.5, "knee_f": 2.0, "leg_b": -0.1, "knee_b": 0.3, "arm_f": 0.9, "elbow_f": 1.4, "arm_b": 0.7, "elbow_b": 1.4})
	return Pose.make({"lean": -0.25, "arm_f": -1.1 + tremble, "elbow_f": 1.3, "arm_b": 0.9, "leg_f": 0.45, "leg_b": -0.55, "knee_b": 0.5, "weapon": -2.2})


## Raised from the hip to the shoulder, knees bent, both hands on the gun. The barrel is level with the bullet.
func _get_gun_pose(raised: float) -> PackedFloat32Array:
	var tilt: float = _get_tilt()
	var kick: float = GunPose.get_kick(_shot_age)
	var low: PackedFloat32Array = Pose.make({"drop": 8.0, "lean": 0.05, "arm_f": 0.35, "elbow_f": 0.5, "weapon": 1.1, "arm_b": 0.5, "elbow_b": 0.9})
	var aimed: PackedFloat32Array = Pose.make({
		"drop": 38.0, "lean": 0.12 - kick * 0.12, "head": 0.12 + tilt * 0.4, "leg_f": 0.95, "knee_f": 1.3, "leg_b": -0.6, "knee_b": 0.8,
		"arm_f": 1.12 + kick * 0.2, "elbow_f": 0.42, "weapon": tilt - kick * 0.3, "arm_b": 1.3, "elbow_b": 0.25,
	})
	if WeaponGrip.is_long(_weapon):
		GunPose.carry(low, _look.bulk, _weapon, false)
	if WeaponGrip.is_gun(_weapon):
		GunPose.aim(aimed, _look.bulk, _weapon, tilt, EnemyProjectile.FLIGHT_HEIGHT / enemy.data.size, kick)
	return Pose.blend(low, aimed, raised)


func _draw() -> void:
	ink.keeps_text_on_top = true
	ink.begin(self)
	_paint()
	ink.flush()


func _paint() -> void:
	var size: float = enemy.data.size
	ink.draw_set_transform_matrix(Transform2D(0.0, Vector2(1.0, 0.3), 0.0, Vector2(0.0, -enemy.floor_height)))
	ink.draw_circle(Vector2.ZERO, 50.0 * size, Color(0, 0, 0, 0.42))
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)
	var warning: bool = enemy.state == Enemy.State.WINDUP
	if warning:
		_draw_ground_warning()
	if enemy is Boss and enemy.phase_index > 0:
		InkArt.glow(ink, Vector2(0, -130), 190.0 + sin(_clock * 8.0) * 14.0, Color(1.0, 0.25, 0.1, 0.4))
	if enemy.get_temper() != &"" and enemy.can_fight():
		_draw_temper(size)
	var alpha: float = clampf((enemy.get_dead_time() - enemy.time) * 2.5, 0.0, 1.0) if enemy.state == Enemy.State.DEAD else 1.0
	self_modulate.a = alpha
	var jolt: Vector2 = Vector2(randf_range(-6, 6) * _flinch, -enemy.height)
	var base: Transform2D = Transform2D(0.0, Vector2(enemy.facing * size * _get_twist(), size), 0.0, jolt) * _get_place()
	var pulse: float = 0.18 + 0.18 * sin(_clock * 22.0) if warning else 0.0
	var mood: StringName = _get_mood()
	mood = Blinker.get_shut(&"neutral") if enemy.state == Enemy.State.DEAD and enemy.time > 0.7 else _blinker.apply(mood)
	_face = base * FigureArt.get_head_place(_pose, _look)
	_openness = Blinker.read(mood)[1]
	if enemy is Boss:
		if enemy.get_phase().has_ghosts and enemy.state in [Enemy.State.STRIKE, Enemy.State.WINDUP]:
			_draw_ghosts()
	if enemy.state == Enemy.State.STRIKE:
		_draw_sweep()
	FigureArt.draw(ink, base, _look, _pose, _weapon, maxf(_flinch * 0.75, pulse), mood, &"", NAN, {"action": GunPose.get_action(_weapon, _shot_age), "has_plate": enemy.health.armour > 0.0, "parts": _parts})
	_draw_wounds(base)
	if enemy.shield_left > 0.0:
		_draw_shield(base)
	if enemy is Boss and enemy.get_phase().holds_cover and absf(enemy.position.x - enemy.cover_spot.x) < Boss.COVER_DISTANCE:
		PropArt.paint(ink, Transform2D(0.0, Vector2(enemy.facing * 90.0, 14.0)), "barricade", false)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)
	_draw_overhead(size)


## What his face says.
func _get_mood() -> StringName:
	match enemy.state:
		Enemy.State.STAGGER, Enemy.State.KNOCKDOWN, Enemy.State.LAUNCHED, Enemy.State.EXECUTED:
			return &"shocked"
		Enemy.State.PATROL:
			return &"neutral"
		Enemy.State.ALERT:
			return &"worried"
		Enemy.State.RALLY:
			return &"laughing"
		Enemy.State.GETUP:
			return &"sad"
	if _act == &"laugh":
		return &"laughing"
	if enemy.is_attacking() or enemy.get_temper() == &"rage" or _get_wounds() == 0:
		return &"angry"
	return &"worried" if _get_wounds() >= 2 else &"determined"


## Cuts that open as his health goes down.
func _draw_wounds(base: Transform2D) -> void:
	var wounds: int = _get_wounds()
	if wounds == 0 or not _parts & FigureArt.Part.BODY or not SettingsManager.get_value(&"blood"):
		return
	ink.draw_set_transform_matrix(base * Transform2D(_pose[Pose.ROOT], Vector2(0.0, _pose[Pose.ROOT_Y])) * Transform2D(_pose[Pose.LEAN], Vector2(0, -FigureArt.HIP_HEIGHT + _pose[Pose.HIP_DROP])))
	for i: int in 2 if wounds == 1 else 5:
		var at: Vector2 = [Vector2(6, -62), Vector2(-10, -38), Vector2(16, -30), Vector2(-4, -70), Vector2(4, -16)][i]
		FigureArt.stroke(ink, at + Vector2(-11, -5), at + Vector2(13, 7), 6.0, BloodLayer.DARK)
		FigureArt.stroke(ink, at + Vector2(2, 0), at + Vector2(3, 20 + i * 3), 4.0, BloodLayer.BRIGHT)


## Echoes behind a move that copies Ghost Fury.
func _draw_ghosts() -> void:
	for i: int in 3:
		ink.draw_set_transform_matrix(Transform2D(0.0, Vector2(sin(_clock * 21.0 + i * 2.1) * 120.0, 0.0)))
		ink.draw_colored_polygon(PackedVector2Array([
			Vector2(-22, 0), Vector2(-30, -150), Vector2(-14, -212), Vector2(16, -212), Vector2(32, -150), Vector2(22, 0),
		]), Color(1.0, 0.3, 0.35, 0.26))
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_shield(base: Transform2D) -> void:
	var open: bool = enemy.is_attacking() or enemy.state == Enemy.State.STAGGER
	ink.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(-52 if open else 50, -96)))
	var damage: float = 1.0 - enemy.shield_left / maxf(enemy.shield_full, 1.0)
	InkArt.shape(ink, PackedVector2Array([
		Vector2(-9, -88), Vector2(14, -78), Vector2(20, 0), Vector2(14, 72), Vector2(-9, 84), Vector2(-3, 0),
	]), Color(0.5, 0.6, 0.72).lerp(Color(0.7, 0.4, 0.35), damage), 4.5)
	ink.draw_line(Vector2(5, -70), Vector2(8, 66), Color(1, 1, 1, 0.35), 4.0)
	if damage > 0.0:
		ink.draw_polyline(PackedVector2Array([Vector2(16, -50), Vector2(4, -22), Vector2(14, 4), Vector2(2, 34)]), InkArt.INK, 3.5)


func _get_warning_color() -> Color:
	return PARRY_COLOR if enemy.attack.move.can_parry else DANGER_COLOR


## Marks the area about to be hit, filling up as the blow approaches.
func _draw_ground_warning() -> void:
	var move: EnemyMove = enemy.attack.move
	var progress: float = enemy.attack.get_warning_progress()
	var color: Color = _get_warning_color()
	if move.kind == EnemyMove.Kind.LOB:
		return
	if move.kind == EnemyMove.Kind.SHOT:
		_draw_aim(progress)
		return
	WarningArt.paint_ground(ink, Vector2(0.0, -enemy.floor_height + 4.0), enemy.facing, AttackRegion.get_ground(move), progress, not move.can_parry, _clock)
	ink.draw_set_transform(Vector2.ZERO)


## The blow itself, over the ground that was marked.
func _draw_sweep() -> void:
	var move: EnemyMove = enemy.attack.move
	if move == null or not move.kind in [EnemyMove.Kind.MELEE, EnemyMove.Kind.SLAM]:
		return
	var share: float = clampf(enemy.time / maxf(move.attack.active, 0.06), 0.0, 1.0)
	var place: Transform2D = Transform2D(0.0, Vector2(enemy.facing, 1.0), 0.0, Vector2(0.0, -enemy.height))
	WarningArt.paint_sweep(ink, place, AttackRegion.get_span(move.attack, move.reach).y, clampf(move.attack.high, 40.0, 230.0), share, not move.can_parry, move.attack.both_sides)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)


## First a wavering line and a closing sight at the barrel. When he has made up his mind the line stands still, solid and
## red at the end: now is the time to roll.
func _draw_aim(progress: float) -> void:
	var way: Vector2 = enemy.attack.direction
	var muzzle: Vector2 = get_muzzle()
	var is_locked: bool = enemy.attack.is_locked
	var color: Color = _get_warning_color()
	if is_locked:
		var flash: bool = fmod(_clock, 0.1) < 0.05
		ink.draw_line(muzzle, muzzle + way * 1100.0, Color(DANGER_COLOR, 0.32), 9.0)
		ink.draw_line(muzzle, muzzle + way * 1100.0, Color(1.0, 0.95, 0.85, 0.9) if flash else Color(DANGER_COLOR, 0.95), 3.0)
	else:
		for i: int in 14:
			var from: float = i * 72.0 + fmod(_clock * 160.0, 72.0)
			ink.draw_line(muzzle + way * from, muzzle + way * (from + 34.0), Color(color, (0.2 + 0.5 * progress) * (1.0 - i / 15.0)), 2.5)
	# Light gathers at the barrel.
	var size: float = lerpf(34.0, 9.0, progress)
	ink.draw_arc(muzzle, size, 0.0, TAU, 18, Color(DANGER_COLOR if is_locked else color, 0.9), 3.5)
	InkArt.glow(ink, muzzle, 12.0 + 26.0 * progress, Color(1.0, 0.75, 0.3, 0.35 + 0.5 * progress))
	if is_locked:
		for i: int in 4:
			var spoke: Vector2 = Vector2.from_angle(i * PI * 0.5 + PI * 0.25)
			ink.draw_line(muzzle + spoke * 8.0, muzzle + spoke * 24.0, Color(1.0, 0.95, 0.8), 3.0)


## Steam rises from someone in a rage. Someone desperate breathes hard.
func _draw_temper(size: float) -> void:
	var is_rage: bool = enemy.get_temper() == &"rage"
	var tint: Color = Color(1.0, 0.36, 0.16) if is_rage else Color(0.85, 0.9, 1.0)
	if is_rage:
		InkArt.glow(ink, Vector2(0, -120.0 * size - enemy.height), 120.0 * size + sin(_clock * 9.0) * 8.0, Color(tint, 0.3))
	for i: int in 5 if is_rage else 2:
		var rise: float = fmod(_clock * (1.5 if is_rage else 0.9) + i * 0.23, 1.0)
		ink.draw_circle(Vector2(sin(i * 2.4 + _clock) * 26.0 + (0.0 if is_rage else enemy.facing * 30.0), (-190.0 - rise * 90.0) * size - enemy.height), 5.0 + rise * 11.0, Color(tint, 0.42 * (1.0 - rise)))


func _draw_overhead(size: float) -> void:
	var top: float = -240.0 * size - enemy.height
	if enemy.state == Enemy.State.WINDUP:
		# Shape as well as colour tells the two warnings apart.
		var at: Vector2 = Vector2(0, top - 34)
		var move: EnemyMove = enemy.attack.move
		if move.kind == EnemyMove.Kind.SHOT:
			_draw_sight(at)
		else:
			WarningArt.paint_sign(ink, at, enemy.facing, not move.can_parry, move.attack.both_sides, AttackRegion.can_be_jumped(move), enemy.attack.get_warning_progress(), _clock)
			ink.draw_set_transform_matrix(Transform2D.IDENTITY)
		_draw_ahead(at)
	elif enemy.state == Enemy.State.RALLY:
		var wave: float = fmod(_clock * 1.6, 1.0)
		for k: int in 3:
			var reach: float = 24.0 + fmod(wave + k / 3.0, 1.0) * 60.0
			ink.draw_arc(Vector2(0, top + 6), snappedf(reach, 4.0), -2.4, -0.7, 12, Color(1.0, 0.8, 0.3, 1.0 - fmod(wave + k / 3.0, 1.0)), 7.0)
	elif enemy.state == Enemy.State.ALERT:
		InkArt.text(ink, Vector2(0, top - 12), "!", 48, Color.WHITE, 10, 60.0)
	if enemy.data.shows_boss_bar or enemy.health.is_dead():
		return
	if enemy.is_finishable():
		_draw_finish_mark(Vector2(0, (-150.0 if enemy.is_down() else top - 44.0) - (enemy.height if enemy.is_down() else 0.0)))
	ink.draw_rect(Rect2(-49, top - 3, 98, 14), InkArt.INK)
	ink.draw_rect(Rect2(-46, top, 92 * enemy.health.current / enemy.health.maximum, 8), Color(0.95, 0.28, 0.22))


## One small mark for every blow that may still follow, so a string can be counted.
func _draw_ahead(at: Vector2) -> void:
	var count: int = enemy.attack.count_ahead()
	for i: int in count:
		var spot: Vector2 = at + Vector2((i - (count - 1) * 0.5) * 21.0, -74.0)
		ink.draw_circle(spot, 8.0, InkArt.INK)
		ink.draw_circle(spot, 5.0, _get_warning_color())


## A gun sight closing in over the head of whoever is about to fire.
func _draw_sight(at: Vector2) -> void:
	var progress: float = enemy.attack.get_warning_progress()
	var color: Color = DANGER_COLOR if enemy.attack.is_locked else _get_warning_color()
	var size: float = lerpf(38.0, 20.0, progress) * (1.0 + (0.12 * sin(_clock * 40.0) if enemy.attack.is_locked else 0.0))
	for layer: Array in [[11.0, InkArt.INK], [5.0, color]]:
		ink.draw_arc(at, size, 0.0, TAU, 24, layer[1], layer[0])
		for i: int in 4:
			var spoke: Vector2 = Vector2.from_angle(i * PI * 0.5)
			ink.draw_line(at + spoke * (size - 9.0), at + spoke * (size + 13.0), layer[1], layer[0])
	ink.draw_circle(at, 6.0, color)


## A broken skull-red diamond: heavy or shoot ends it now.
func _draw_finish_mark(at: Vector2) -> void:
	var beat: float = 1.0 + 0.14 * sin(_clock * 14.0)
	for step: Array in [[34.0, InkArt.INK], [27.0, Color(0.86, 0.06, 0.08)], [12.0, Color(1.0, 0.85, 0.5)]]:
		var size: float = step[0] * beat
		ink.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -size), at + Vector2(size * 0.72, 0), at + Vector2(0, size), at + Vector2(-size * 0.72, 0)]), step[1])

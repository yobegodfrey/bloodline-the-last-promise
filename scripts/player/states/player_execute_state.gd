class_name PlayerExecuteState
extends PlayerState
## Finishes someone who can no longer defend himself. Both follow the same clock, so they stay in step.
## He cannot be hurt meanwhile, and the enemy is let go if anything ends it early.

const HEAL_SHARE: float = 0.06
const FURY_GAIN: float = 8.0
const SAFE_AFTER: float = 0.45
## Seconds he may take to reach his place.
const REACH_TIME: float = 0.08

var weapon: StringName = &""
## Which of the finishers of this weapon.
var move_id: StringName = &""
var target: Enemy

var _elapsed: float = 0.0
var _beat: int = 0
var _side: int = 1
var _origin: float = 0.0
var _swing_id: int = 0
## Where his face meets the wall, for the finisher that needs one.
var _wall_x: float = 0.0
var _grab_x: float = 0.0


func enter() -> void:
	_elapsed = 0.0
	_beat = 0
	weapon = player.combat.execution_weapon
	move_id = FinisherLibrary.pick(weapon, move_id)
	target = player.combat.find_finishable()
	if target == null:
		return
	_side = 1 if target.global_position.x >= player.global_position.x else -1
	_origin = target.position.x
	_grab_x = _origin
	if weapon == &"wall":
		var wall: Ledge = player.combat.get_finisher_wall(target)
		_wall_x = wall.position.x - _side * (wall.width * 0.5 + 34.0) if wall != null else _origin
	_swing_id = HitData.next_swing_id()
	player.facing = _side
	target.facing = _side if weapon == &"wall" else -_side
	target.hold_for(self)
	player.combat.combo.hold(get_move().seconds + 1.0)
	player.combat.finisher_started.emit(weapon, target)
	player.visual.play(&"execute", get_move().seconds, true)


func exit() -> void:
	if is_instance_valid(target) and not target.is_queued_for_deletion():
		target.release()
	target = null
	player.combat.make_safe(SAFE_AFTER)


func get_move() -> Dictionary:
	return FinisherLibrary.MOVES[move_id]


func get_share() -> float:
	return clampf(_elapsed / get_move().seconds, 0.0, 1.0)


func physics_update(delta: float) -> StringName:
	if target == null and _beat == 0:
		return &"Ground"
	_elapsed += delta
	var share: float = get_share()
	if weapon == &"wall" and is_instance_valid(target) and target.state == Enemy.State.EXECUTED:
		# He is driven the last steps to it.
		target.position.x = lerpf(_grab_x, _wall_x, smoothstep(0.08, 0.3, share))
		_origin = target.position.x
	var place: Array = FinisherLibrary.sample(move_id, "player", share)
	var goal: float = _origin + place[0] * _side
	# Walls still count, so he moves by speed rather than being put there.
	var hurry: float = delta if _elapsed > REACH_TIME else REACH_TIME * 0.5
	player.velocity.x = clampf((goal - player.position.x) / hurry, -4200.0, 4200.0)
	player.facing = -_side if place[2] else _side
	if is_instance_valid(target) and target.state == Enemy.State.EXECUTED:
		target.height = target.floor_height + FinisherLibrary.sample(move_id, "enemy", share)[0]
	var beats: Array = get_move().beats
	while _beat < beats.size() and share >= beats[_beat][0]:
		_strike(beats[_beat], _beat == beats.size() - 1)
		_beat += 1
	if share < 1.0:
		# The end can be cut short once the blow has fallen.
		if _beat >= beats.size() and share > 0.86:
			return check_ground_moves()
		return &""
	return &"Ground"


func _strike(beat: Array, is_last: bool) -> void:
	if not is_instance_valid(target):
		return
	var combat: PlayerCombat = player.combat
	# The last blow can end the whole fight, and with it this state.
	var box: Hurtbox = target.hurtbox
	combat.finisher_struck.emit(weapon, target, beat, is_last)
	if not is_last:
		return
	var is_gun: bool = weapon == combat.loadout.ranged.id
	if is_gun:
		combat.loadout.take_round()
	var hit: HitData = HitData.new()
	hit.damage = target.health.current + 1.0
	hit.kind = HitData.Kind.RANGED if is_gun else HitData.Kind.HEAVY
	hit.is_execution = true
	hit.knocks_down = true
	hit.weapon = weapon
	hit.move = move_id
	hit.swing_id = _swing_id
	hit.source = player
	hit.knockback = Vector2(float(get_move().kick) * _side, 0.0)
	var result: Hurtbox.Result = box.receive(hit)
	combat.hit_landed.emit(box, hit, result)
	combat.combo.add()
	combat.health.heal(combat.health.maximum * HEAL_SHARE)
	combat.fury.add(FURY_GAIN)

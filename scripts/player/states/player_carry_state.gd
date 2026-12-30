class_name PlayerCarryState
extends PlayerState
## Lifts something over his head, walks with it and throws it. Any attack throws. A blow, a roll or Ghost Fury makes
## him let go.

const LIFT_TIME: float = 0.2
const THROW_TIME: float = 0.3
const RELEASE: float = 0.1
const MOVE_SCALE: float = 0.9
const AIM_RANGE: float = 950.0
## Lifting takes a moment, so a string of hits waits for it.
const COMBO_HOLD: float = 2.0
const THROWS: Array[StringName] = [&"attack_light", &"attack_heavy", &"shoot", &"interact", &"parry"]

var _elapsed: float = 0.0
var _throwing: float = -1.0


func enter() -> void:
	_elapsed = 0.0
	_throwing = -1.0
	player.input.clear()
	player.velocity.x = 0.0
	player.visual.play(&"lift", LIFT_TIME, true)
	player.combat.combo.hold(COMBO_HOLD)
	player.combat.left_open.emit()
	AudioManager.play(&"lift")


func exit() -> void:
	var held: Throwable = player.combat.carried
	player.combat.carried = null
	if is_instance_valid(held) and held.state == Throwable.State.HELD:
		held.drop()


func physics_update(delta: float) -> StringName:
	_elapsed += delta
	var held: Throwable = player.combat.carried
	if _throwing >= 0.0:
		return _throw(delta, held)
	if not is_instance_valid(held):
		return &"Ground"
	var lifted: float = clampf(_elapsed / LIFT_TIME, 0.0, 1.0)
	held.follow(player.height + held.get_hold_height() * ease(lifted, 0.5))
	if lifted < 1.0:
		player.move_on_plane(Vector2.ZERO, 0.0, delta)
		return &""
	var move: Vector2 = player.input.get_move()
	player.move_on_plane(move, player.movement.walk_speed * MOVE_SCALE, delta, 1.0 if not player.is_airborne() else player.movement.air_control)
	player.face_towards(move.x)
	player.visual.play(&"carry")
	if player.wall is LiftGate:
		# His hands are full, so he pushes it up with his shoulder.
		(player.wall as LiftGate).raise()
	for action: StringName in THROWS:
		if player.input.consume(action):
			_throwing = 0.0
			player.visual.play(&"throw", THROW_TIME, true)
			return &""
	if not player.is_airborne() and player.input.consume(&"jump"):
		player.launch(player.movement.jump_velocity * 0.92)
	if not player.is_airborne() and player.can_dodge() and player.input.consume(&"dodge"):
		return &"Dodge"
	if player.input.has(&"ghost_fury") and player.combat.fury.can_activate():
		return &"Fury"
	return &""


func _throw(delta: float, held: Throwable) -> StringName:
	_throwing += delta
	player.move_on_plane(Vector2.ZERO, 0.0, delta, 0.6)
	if held != null and is_instance_valid(held):
		held.follow(player.height + held.get_hold_height())
		if _throwing >= RELEASE:
			player.combat.carried = null
			var target: Hurtbox = player.combat.targeting.find_nearest(AIM_RANGE, PI * 0.35)
			held.throw(player.height + 165.0, player.facing, target)
	if _throwing < THROW_TIME:
		return &""
	return &"Jump" if player.is_airborne() else &"Ground"

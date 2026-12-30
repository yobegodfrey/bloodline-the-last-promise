class_name FightBot
extends Node
## Plays a fight through real key presses. It sees only what a player sees: positions, warnings
## and bullets. `skill` is the chance that it reacts to a given attack at all.

const PARRY_LEAD: float = 0.11
const DODGE_LEAD: float = 0.12
const JUMP_LEAD: float = 0.2
## Difference in height at which it has to climb or drop to reach someone.
const LEVEL: float = 60.0

var stage: PlayableStage
var director: EncounterDirector
var skill: float = 0.8

## Attack instance -> whether the bot will react to it.
var _reads: Dictionary = {}
var _held: Dictionary = {}
var _tap_wait: int = 0
var _launch_wait: int = 200


func _physics_process(_delta: float) -> void:
	for key: Key in [KEY_J, KEY_K, KEY_L, KEY_F, KEY_Q, KEY_SPACE]:
		_hold(key, false)
	_tap_wait -= 1
	_launch_wait -= 1
	if get_tree().paused or stage.player.combat.health.is_dead():
		_move(Vector2.ZERO)
		return
	if not _defend():
		_fight()


func release() -> void:
	for key: Key in _held.keys():
		_hold(key, false)


func _defend() -> bool:
	var me: Vector2 = stage.player.global_position
	var busy: bool = false
	for node: Node in stage.get_node("Actors").get_children():
		if node is EnemyProjectile and node.team == Hurtbox.Team.ENEMY:
			var offset: Vector2 = node.global_position - me
			if offset.x * node._velocity.x < 0.0 and node.altitude > stage.player.height - 20.0 and node.altitude < stage.player.height + 230.0 and absf(offset.x) / absf(node._velocity.x) < PARRY_LEAD:
				_react(node, KEY_L)
				busy = true
	for enemy: Enemy in director.enemies:
		if enemy.attack.move == null or enemy.attack.move.kind == EnemyMove.Kind.SHOT:
			continue
		var move: EnemyMove = enemy.attack.move
		var offset: Vector2 = me - enemy.global_position
		var travel: float = 0.0
		if move.kind == EnemyMove.Kind.CHARGE:
			travel = maxf(absf(offset.x) - move.reach, 0.0) / move.attack.lunge
		var reach: float = move.reach + 60.0 + move.attack.lunge * move.attack.active
		if absf(offset.x) > reach or absf(enemy.height - stage.player.height) > 230.0:
			continue
		var left: float = travel - enemy.time
		if enemy.state == Enemy.State.WINDUP:
			left = enemy.attack.warning_time - enemy.time + travel
		elif enemy.state != Enemy.State.STRIKE or move.kind != EnemyMove.Kind.CHARGE or left < 0.0:
			continue
		# Stop attacking in time to answer the blow.
		if left < 0.42:
			busy = true
			_move(Vector2.ZERO)
		if move.kind == EnemyMove.Kind.SLAM:
			if left < JUMP_LEAD:
				_react(enemy, KEY_SPACE)
		elif move.can_parry:
			_face(-offset.x)
			if left < PARRY_LEAD:
				_react(enemy, KEY_F)
		elif left < DODGE_LEAD:
			_react(enemy, KEY_L)
	return busy


func _react(threat: Node, key: Key) -> void:
	var id: String = str(threat.get_instance_id())
	if threat is Enemy:
		id += str(threat.attack.move.get_instance_id()) + str(threat.attack.starts)
	if not _reads.has(id):
		_reads[id] = randf() < skill
		if _reads[id]:
			_hold(key, true)


func _fight() -> void:
	var target: Enemy = null
	for enemy: Enemy in director.enemies:
		if target == null or _distance(enemy) < _distance(target):
			target = enemy
	if target == null:
		_travel()
		return
	var offset: Vector2 = target.global_position - stage.player.global_position
	if stage.player.is_airborne():
		_fight_in_the_air(target, offset.x)
		return
	if _change_level(target, offset.x):
		return
	if absf(offset.x) > 125.0:
		_move(Vector2(signf(offset.x), 0.0))
		_climb(signf(offset.x))
		return
	_move(Vector2.ZERO)
	if _tap_wait > 0 or target.state == Enemy.State.SCRIPTED or stage.player.state_machine.current.name == &"Execute":
		return
	_face(offset.x)
	_tap_wait = 7
	if stage.player.combat.fury.can_activate():
		_hold(KEY_Q, true)
	elif stage.player.combat.find_finishable() != null:
		_hold(KEY_K, true)
	elif _launch_wait <= 0 and not target.data.is_boss and target.shield_left <= 0.0:
		_launch_wait = 420
		_hold(KEY_W, true)
		_hold(KEY_K, true)
	else:
		var wants_heavy: bool = target.shield_left > 0.0 or target.state == Enemy.State.BLOCK or randf() < 0.2
		_hold(KEY_K if wants_heavy else KEY_J, true)


## Keeps hitting whoever is up there, and ends it with a slam.
func _fight_in_the_air(target: Enemy, gap: float) -> void:
	_move(Vector2(signf(gap) if absf(gap) > 70.0 else 0.0, 0.0))
	if _tap_wait > 0 or target.state != Enemy.State.LAUNCHED:
		return
	_tap_wait = 6
	var is_done: bool = stage.player.combat.air_steps >= stage.player.combat.loadout.melee.air_combo.size()
	_hold(KEY_K if is_done else KEY_J, true)


## Jumps up to someone above him, or drops down to someone below.
func _change_level(target: Enemy, gap: float) -> bool:
	var rise: float = target.floor_height - stage.player.floor_height
	if absf(rise) < LEVEL or not target.is_grounded():
		return false
	if rise < 0.0 and absf(gap) < 200.0 and Engine.get_physics_frames() % 90 < 24:
		# He stays right below: down through the platform. On something solid this does nothing.
		_move(Vector2(0.0, 1.0))
		_hold(KEY_SPACE, Engine.get_physics_frames() % 90 in range(8, 12))
		return true
	if rise < 0.0:
		_move(Vector2(signf(gap) if absf(gap) > 30.0 else float(stage.player.facing), 0.0))
		return true
	_move(Vector2(signf(gap) if absf(gap) > 40.0 else 0.0, 0.0))
	_climb(signf(gap))
	if absf(gap) < 230.0 and Engine.get_physics_frames() % 40 < 3:
		_hold(KEY_SPACE, true)
	return true


## Low things are climbed by walking on. High ones need a jump first.
func _climb(side: float) -> void:
	var wall: Ledge = stage.player.wall
	if wall != null and signf(wall.position.x - stage.player.position.x) == side and wall.height - stage.player.height > PlayerClimbState.REACH and Engine.get_physics_frames() % 30 < 3:
		_hold(KEY_SPACE, true)


## Nothing to fight. Bots that explore a level override this.
func _travel() -> void:
	_move(Vector2.ZERO)


func _distance(enemy: Enemy) -> float:
	return enemy.global_position.distance_to(stage.player.global_position)


func _face(side: float) -> void:
	if side * stage.player.facing < 0.0:
		_move(Vector2(signf(side), 0.0))


func _move(direction: Vector2) -> void:
	_hold(KEY_A, direction.x < 0.0)
	_hold(KEY_D, direction.x > 0.0)
	_hold(KEY_W, direction.y < 0.0)
	_hold(KEY_S, direction.y > 0.0)


func _hold(key: Key, pressed: bool) -> void:
	if _held.get(key, false) == pressed:
		return
	_held[key] = pressed
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)

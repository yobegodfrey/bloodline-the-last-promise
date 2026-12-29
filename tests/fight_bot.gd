class_name FightBot
extends Node
## Plays a fight through real key presses. It sees only what a player sees: positions, warnings
## and bullets. `skill` is the chance that it reacts to a given attack at all.

const PARRY_LEAD: float = 0.11
const DODGE_LEAD: float = 0.12
const JUMP_LEAD: float = 0.2

var stage: PlayableStage
var director: EncounterDirector
var skill: float = 0.8

## Attack instance -> whether the bot will react to it.
var _reads: Dictionary = {}
var _held: Dictionary = {}
var _tap_wait: int = 0


func _physics_process(_delta: float) -> void:
	for key: Key in [KEY_J, KEY_K, KEY_L, KEY_F, KEY_Q, KEY_SPACE]:
		_hold(key, false)
	_tap_wait -= 1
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
			if offset.x * node._velocity.x < 0.0 and absf(offset.y) < 45.0 and absf(offset.x) / absf(node._velocity.x) < PARRY_LEAD:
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
		if absf(offset.x) > reach or absf(offset.y) > move.attack.depth_reach + 30.0:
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
	if absf(offset.x) > 135.0 or absf(offset.y) > 26.0:
		_move(Vector2(
			signf(offset.x) if absf(offset.x) > 120.0 else 0.0, signf(offset.y) if absf(offset.y) > 18.0 else 0.0
		))
		return
	_move(Vector2.ZERO)
	if _tap_wait > 0 or target.state == Enemy.State.SCRIPTED:
		return
	_face(offset.x)
	_tap_wait = 9
	if stage.player.combat.fury.can_activate():
		_hold(KEY_Q, true)
	else:
		_hold(KEY_K if target.shield_left > 0.0 or target.state == Enemy.State.BLOCK else KEY_J, true)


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

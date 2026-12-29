class_name LevelBot
extends FightBot
## Plays a whole story level: reads scenes, follows the goal, uses things, dodges drums and fights.

const STUCK_FRAMES: int = 25

var level: Level
var scenes_read: int = 0
var weapons_used: Dictionary = {}

var _frame: int = 0
var _stuck: int = 0
var _detour: int = 0
var _last_x: float = 0.0
var _was_talking: bool = false


func _physics_process(delta: float) -> void:
	_frame += 1
	if not is_instance_valid(level):
		return
	_hold(KEY_E, false)
	_hold(KEY_I, false)
	_hold(KEY_1, false)
	_hold(KEY_2, false)
	var talking: bool = level.dialogue.is_playing()
	scenes_read += int(talking and not _was_talking)
	_was_talking = talking
	if talking:
		_move(Vector2.ZERO)
		_hold(KEY_ENTER, _frame % 24 < 3)
		return
	_hold(KEY_ENTER, false)
	super(delta)


func _fight() -> void:
	_hold(KEY_SHIFT, false)
	if director.enemies.is_empty():
		_travel()
		return
	weapons_used[level.player.combat.loadout.melee.id] = true
	if _frame % 400 == 0:
		_hold(KEY_1, true)
	if _frame % 700 == 0:
		_hold(KEY_2, true)
	for enemy: Enemy in director.enemies:
		var offset: Vector2 = enemy.global_position - level.player.global_position
		if enemy.data.slot == EnemyData.Slot.RANGED and absf(offset.x) > 260.0 and absf(offset.x) < 700.0 and director.enemies.size() == 1:
			_move(Vector2(0.0, signf(offset.y) if absf(offset.y) > 30.0 else 0.0))
			_face(offset.x)
			weapons_used[level.player.combat.loadout.ranged.id] = true
			_hold(KEY_I, _frame % 14 < 3)
			return
	super()


func _travel() -> void:
	if level.goal == Vector2.ZERO:
		_move(Vector2.ZERO)
		return
	var me: Vector2 = level.player.position
	for node: Node in level.get_node("Actors").get_children():
		if node is RollingHazard and not node._has_hit:
			var gap: Vector2 = node.position - me
			if gap.x > 0.0 and gap.x < 210.0 and absf(gap.y) < 45.0:
				_react(node, KEY_SPACE)
	var offset: Vector2 = level.goal - me
	_hold(KEY_SHIFT, true)
	if level.player.input.can_interact and absf(offset.x) < 70.0 and absf(offset.y) < 60.0:
		_move(Vector2.ZERO)
		_hold(KEY_E, _frame % 20 < 3)
		return
	_stuck = _stuck + 1 if absf(me.x - _last_x) < 1.0 and _detour <= 0 else 0
	_last_x = me.x
	if _stuck > STUCK_FRAMES:
		_stuck = 0
		_detour = 40
	_detour -= 1
	if _detour > 0:
		_move(Vector2(0.0, 1.0 if me.y < 830.0 else -1.0))
	else:
		_move(Vector2(
			signf(offset.x) if absf(offset.x) > 8.0 else 0.0,
			signf(offset.y) if absf(offset.x) < 500.0 and absf(offset.y) > 25.0 else 0.0
		))

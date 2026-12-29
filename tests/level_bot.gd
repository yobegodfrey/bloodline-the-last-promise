class_name LevelBot
extends FightBot
## Plays a whole story level: reads scenes, follows the goal, uses things, avoids hazards and fights.
## Like a player, it reacts only to what is drawn on screen.

const STUCK_FRAMES: int = 25
const MIDDLE: float = 830.0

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
	for key: Key in [KEY_E, KEY_I, KEY_1, KEY_2]:
		_hold(key, false)
	var talking: bool = level.dialogue.is_playing()
	scenes_read += int(talking and not _was_talking)
	_was_talking = talking
	if talking:
		_move(Vector2.ZERO)
		_hold(KEY_ENTER, _frame % 24 < 3)
		return
	_hold(KEY_ENTER, false)
	if _avoid():
		return
	super(delta)


## Steps out of marked areas. Returns true while busy with that.
func _avoid() -> bool:
	var me: Vector2 = level.player.position
	if level.player.combat.health.is_dead():
		return false
	for grenade: EnemyGrenade in get_tree().get_nodes_in_group(&"grenades"):
		var gap: Vector2 = me - grenade.position
		if Vector2(gap.x, gap.y * 1.6).length() < grenade.radius + 40.0:
			_release_actions()
			_move(Vector2(1.0 if gap.x >= 0.0 else -1.0, 0.0))
			return true
	for node: Node in level.get_node("Actors").get_children():
		if node is RollingHazard and node.kind != "drum" and not node._has_hit:
			var gap: Vector2 = node.position - me
			if gap.x * node.speed > 0.0 and absf(gap.x) < 1300.0 and absf(gap.y) < RollingHazard.KINDS[node.kind][1] + 40.0:
				_release_actions()
				_move(Vector2(0.0, -1.0 if node.position.y > MIDDLE else 1.0))
				return true
	for zone: HazardZone in get_tree().get_nodes_in_group(&"hazards"):
		if zone.is_threatening() and zone.holds(me, 24.0):
			_release_actions()
			var gap: Vector2 = me - zone.position
			if zone.half.x - absf(gap.x) < (zone.half.y - absf(gap.y)) * 1.7:
				_move(Vector2(1.0 if gap.x >= 0.0 else -1.0, 0.0))
			else:
				_move(Vector2(0.0, -1.0 if zone.position.y > MIDDLE else 1.0))
			return true
	return false


func _release_actions() -> void:
	for key: Key in [KEY_J, KEY_K, KEY_L, KEY_F, KEY_Q, KEY_SPACE]:
		_hold(key, false)


func _fight() -> void:
	_hold(KEY_SHIFT, false)
	if director.enemies.is_empty() or not level.is_fighting and not director.enemies.any(func(enemy: Enemy) -> bool: return enemy.is_aware):
		_travel()
		return
	weapons_used[level.player.combat.loadout.melee.id] = true
	if _frame % 400 == 0:
		_hold(KEY_1, true)
	if _frame % 700 == 0:
		_hold(KEY_2, true)
	for enemy: Enemy in director.enemies:
		var offset: Vector2 = enemy.global_position - level.player.global_position
		if enemy.data.slot == EnemyData.Slot.RANGED and absf(offset.x) > 260.0 and absf(offset.x) < 700.0 and director.enemies.size() == 1 \
				and level.player.combat.loadout.get_reserve() + level.player.combat.loadout.get_magazine() > 0:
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
	if _cross_gap(me, signf(offset.x)) or _wait_for_hazard(me, signf(offset.x)):
		_stuck = 0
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


## Jumps alleys at a run. Over water it waits for the barge, rides it and walks off.
func _cross_gap(me: Vector2, side: float) -> bool:
	for gap: Gap in get_tree().get_nodes_in_group(&"gaps"):
		var edge: float = (gap.position.x - me.x) * side - gap.width * 0.5
		if edge < -gap.width - 30.0 or edge > 190.0:
			continue
		if gap.width < 400.0:
			if edge > 0.0 and edge < 26.0:
				_hold(KEY_SPACE, true)
			_move(Vector2(side, 0.0))
			return true
		for platform: MovingPlatform in get_tree().get_nodes_in_group(&"platforms"):
			if absf(platform.position.x - gap.position.x) > gap.width * 0.5:
				continue
			if edge > 0.0:
				var touches: bool = platform.carries(Vector2(me.x + side * (edge + 60.0), 0.0)) and platform._wait > 0.5
				_move(Vector2(side if edge > 45.0 or touches else 0.0, 0.0))
				return true
			var is_over: bool = platform.carries(Vector2(gap.position.x + side * (gap.width * 0.5 - 40.0), 0.0))
			var off: float = platform.position.x - me.x
			_move(Vector2(side if is_over else (signf(off) if absf(off) > 40.0 else 0.0), 0.0))
			return true
	return false


## Waits in front of a full-width hazard until there is time to pass, and walks round a narrow one.
func _wait_for_hazard(me: Vector2, side: float) -> bool:
	for zone: HazardZone in get_tree().get_nodes_in_group(&"hazards"):
		if not zone.is_enabled:
			continue
		var edge: float = (zone.position.x - me.x) * side - zone.half.x
		if edge < -zone.half.x or edge > 230.0:
			continue
		if zone.half.y < 100.0:
			if absf(me.y - zone.position.y) < zone.half.y + 26.0:
				_move(Vector2(side if edge > 60.0 else 0.0, -1.0 if zone.position.y > MIDDLE else 1.0))
				return true
		elif edge > 30.0 and zone.get_safe_time() < 0.35 + (edge + zone.half.x * 2.0) / 560.0:
			_move(Vector2(side if edge > 90.0 else 0.0, 0.0))
			return true
	return false

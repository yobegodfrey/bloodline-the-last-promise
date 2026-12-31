class_name LevelBot
extends FightBot
## Plays a whole story level: reads scenes, follows the goal, uses things, avoids hazards and fights.
## Like a player, it reacts only to what is drawn on screen.

const STUCK_FRAMES: int = 25

var level: Level
var scenes_read: int = 0
var weapons_used: Dictionary = {}

var _frame: int = 0
var _stuck: int = 0
var _last_x: float = 0.0
var _was_talking: bool = false


func _physics_process(delta: float) -> void:
	_frame += 1
	if not is_instance_valid(level):
		return
	for key: Key in [KEY_E, KEY_I, KEY_X, KEY_Z]:
		_hold(key, false)
	var talking: bool = level.is_reading()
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
		if absf(gap.x) < grenade.radius + 40.0:
			_release_actions()
			_move(Vector2(1.0 if gap.x >= 0.0 else -1.0, 0.0))
			return true
	for strike: PointStrike in get_tree().get_nodes_in_group(PointStrike.GROUP):
		var gap: Vector2 = me - strike.position
		# A sniper goes on following, so moving away early gains nothing.
		if strike.is_threatening() and absf(gap.x) < strike.radius + 36.0 and (strike.kind != &"sniper" or strike._age > PointStrike.KINDS.sniper.warning * PointStrike.LOCK):
			_release_actions()
			_move(Vector2(1.0 if gap.x >= 0.0 else -1.0, 0.0))
			return true
	for node: Node in level.get_node("Actors").get_children():
		if node is RollingHazard and node.kind == "train" and level.player.floor_height < RollingHazard.KINDS.train[2]:
			if _flee_up(me):
				return true
			continue
		if node is RollingHazard and node.kind != "drum" and not node._has_hit:
			var gap: Vector2 = node.position - me
			var edge: float = absf(gap.x) - RollingHazard.KINDS[node.kind][0]
			if gap.x * node.speed > 0.0 and edge < absf(node.speed) * 0.42 + 40.0 and level.player.floor_height < 90.0:
				_release_actions()
				_move(Vector2.ZERO)
				_hold(KEY_SPACE, edge < absf(node.speed) * 0.2 + 26.0)
				return true
	for zone: HazardZone in get_tree().get_nodes_in_group(&"hazards"):
		if zone.clear_height < 120.0:
			# Low flames and live rails: onward and over.
			if zone.is_threatening() and zone.holds(me) and level.player.height < zone.clear_height and _frame % 24 < 3:
				_hold(KEY_SPACE, true)
			continue
		if zone.is_threatening() and zone.holds(me, 24.0) and level.player.height < zone.clear_height:
			_release_actions()
			var out: float = 1.0 if me.x >= zone.position.x else -1.0
			if zone.half.x > 400.0:
				out = _find_rest(zone, me.x)
			_move(Vector2(out, 0.0))
			_climb(out)
			return true
	return false


## Up on the nearest thing that is high enough.
func _flee_up(me: Vector2) -> bool:
	var best: Ledge = null
	for ledge: Ledge in get_tree().get_nodes_in_group(Ledge.GROUP):
		if ledge.height >= 120.0 and ledge.height <= 260.0 and absf(ledge.position.x - me.x) < 1500.0 and (best == null or absf(ledge.position.x - me.x) < absf(best.position.x - me.x)):
			best = ledge
	if best == null:
		return false
	_release_actions()
	_rise_to(best.position.x, best.height)
	return true


## Goes to a place that may lie on a ledge: under it, then up, one step after the other.
func _rise_to(x: float, height: float) -> void:
	var gap: float = x - level.player.position.x
	_move(Vector2(signf(gap) if absf(gap) > 24.0 else 0.0, 0.0))
	if level.player.height > height + 40.0 and level.player.floor_height > height + 40.0 and absf(gap) < 190.0:
		# It is below him: down through the platform he stands on.
		_move(Vector2(0.0, 1.0))
		_hold(KEY_SPACE, _frame % 20 < 3)
		return
	_climb(signf(gap))
	if height > level.player.height + 40.0 and absf(gap) < 190.0 and _frame % 34 < 3:
		_hold(KEY_SPACE, true)


## The side of a wide field on which it is quiet.
func _find_rest(zone: HazardZone, x: float) -> float:
	for other: HazardZone in get_tree().get_nodes_in_group(&"hazards"):
		if other != zone and other.is_enabled and other.half.x > 400.0:
			return signf(other.position.x - x)
	return 1.0 if x >= zone.position.x else -1.0


func _release_actions() -> void:
	for key: Key in [KEY_J, KEY_K, KEY_L, KEY_F, KEY_Q, KEY_SPACE]:
		_hold(key, false)


func _fight() -> void:
	if _work():
		return
	if director.enemies.is_empty() or not level.is_fighting and not director.enemies.any(func(enemy: Enemy) -> bool: return enemy.is_aware):
		_travel()
		return
	weapons_used[level.player.combat.loadout.melee.id] = true
	if _frame % 400 == 0:
		_hold(KEY_X, true)
	if _frame % 700 == 0:
		_hold(KEY_Z, true)
	for enemy: Enemy in director.enemies:
		var offset: Vector2 = enemy.global_position - level.player.global_position
		if enemy.is_finishable() or level.player.is_airborne():
			continue
		if enemy.data.slot == EnemyData.Slot.RANGED and absf(offset.x) > 260.0 and absf(offset.x) < 700.0 and _has_clear_shot(enemy) and director.enemies.size() == 1 \
				and level.player.combat.loadout.get_reserve() + level.player.combat.loadout.get_magazine() > 0:
			_move(Vector2.ZERO)
			_face(offset.x)
			weapons_used[level.player.combat.loadout.ranged.id] = true
			_hold(KEY_I, _frame % 14 < 3)
			return
	super()


## What a district asks for besides beating people: breaking things, and staying in one place.
func _work() -> bool:
	var me: Vector2 = level.player.position
	var wall: Breakable = _find_barricade(me)
	if wall != null and director.enemies.is_empty():
		_strike_thing(wall, me)
		return true
	var is_busy: bool = director.enemies.any(func(enemy: Enemy) -> bool: return enemy.can_fight() and absf(enemy.position.x - me.x) < 330.0)
	var target: Breakable = level.stage.get_nearest_target()
	if target != null and not is_busy and not level.player.is_airborne():
		_strike_thing(target, me)
		return true
	var zone: HoldZone = level.stage.hold_zone
	if zone != null and zone.share < 1.0 and not is_busy and absf(me.x - zone.position.x) > zone.half * 0.6 and level.is_fighting:
		_move(Vector2(signf(zone.position.x - me.x), 0.0))
		_climb(signf(zone.position.x - me.x))
		return true
	return false


## The one that stands between him and where he is going.
func _find_barricade(me: Vector2) -> Breakable:
	for node: Node in get_tree().get_nodes_in_group(Breakable.GROUP):
		var thing: Breakable = node as Breakable
		if thing != null and thing.is_solid() and absf(thing.position.x - me.x) < 170.0 and signf(thing.position.x - me.x) == signf(level.goal.x - me.x):
			return thing
	return null


func _strike_thing(thing: Breakable, me: Vector2) -> void:
	var gap: float = thing.position.x - me.x
	var reach: float = Breakable.KINDS[thing.kind].size.x * 0.5 + 62.0
	if absf(gap) > reach:
		_move(Vector2(signf(gap), 0.0))
		_climb(signf(gap))
		return
	if level.player.height > 40.0:
		# Down from whatever he stands on.
		_move(Vector2(0.0, 1.0))
		_hold(KEY_SPACE, _frame % 20 < 3)
		return
	_move(Vector2.ZERO)
	_face(gap)
	_hold(KEY_K, _frame % 16 < 3)


func _travel() -> void:
	if level.goal == Vector2.ZERO:
		_move(Vector2.ZERO)
		return
	var me: Vector2 = level.player.position
	for node: Node in level.get_node("Actors").get_children():
		if node is RollingHazard and not node._has_hit:
			var gap: Vector2 = node.position - me
			if gap.x > 0.0 and gap.x < 210.0:
				_react(node, KEY_SPACE)
	var offset: Vector2 = level.goal - me
	if level.player.input.can_interact and absf(offset.x) < 70.0:
		_move(Vector2.ZERO)
		_hold(KEY_E, _frame % 20 < 3)
		return
	if level.goal_rise > 0.0 and absf(offset.x) < 230.0:
		var above: float = level.goal_rise
		if absf(above - level.player.height) > 40.0 or absf(offset.x) > 60.0:
			_rise_to(level.goal.x, above)
			return
	if _cross_gap(me, signf(offset.x)) or _wait_for_hazard(me, signf(offset.x)):
		_stuck = 0
		return
	if level.player.state_machine.is_in(&"Carry") and _stuck > STUCK_FRAMES:
		# Something in his hands, and no way on: throw it.
		_hold(KEY_J, _stuck % 20 < 3)
	_stuck = _stuck + 1 if absf(me.x - _last_x) < 1.0 else 0
	_last_x = me.x
	var side: float = signf(offset.x) if absf(offset.x) > 8.0 else 0.0
	_move(Vector2(side, 0.0))
	_climb(side)
	if _stuck > STUCK_FRAMES and _stuck % 30 < 3:
		_hold(KEY_SPACE, true)


## Jumps alleys at a run. Over water it waits for the barge, rides it and walks off.
func _cross_gap(me: Vector2, side: float) -> bool:
	for gap: Gap in get_tree().get_nodes_in_group(&"gaps"):
		var edge: float = (gap.global_position.x - me.x) * side - gap.width * 0.5
		if edge < -gap.width - 30.0 or edge > 190.0:
			continue
		if gap.width < 400.0:
			if edge > 0.0 and edge < 26.0:
				_hold(KEY_SPACE, true)
			_move(Vector2(side, 0.0))
			return true
		if not get_tree().get_nodes_in_group(&"platforms").any(func(platform: MovingPlatform) -> bool: return absf(platform.global_position.x - gap.global_position.x) <= gap.width * 0.5):
			_leap(me, side)
			return true
		for platform: MovingPlatform in get_tree().get_nodes_in_group(&"platforms"):
			if absf(platform.global_position.x - gap.global_position.x) > gap.width * 0.5:
				continue
			if edge > 0.0:
				var touches: bool = platform.carries(Vector2(me.x + side * (edge + 60.0), 0.0)) and platform._wait > 0.5
				_move(Vector2(side if edge > 95.0 or touches else 0.0, 0.0))
				return true
			var is_over: bool = platform.carries(Vector2(gap.global_position.x + side * (gap.width * 0.5 - 40.0), 0.0))
			var off: float = platform.global_position.x - me.x
			_move(Vector2(side if is_over else (signf(off) if absf(off) > 40.0 else 0.0), 0.0))
			return true
	return false


## Over planks and beams: a jump at the end of each of them.
func _leap(me: Vector2, side: float) -> void:
	_move(Vector2(side, 0.0))
	if level.player.is_airborne():
		return
	for ledge: Ledge in get_tree().get_nodes_in_group(Ledge.GROUP):
		if level.player.floor_height > 0.0 and is_equal_approx(ledge.height, level.player.floor_height) and ledge.covers(me.x, Ledge.TOE):
			if (ledge.position.x - me.x) * side + ledge.width * 0.5 < 40.0:
				_hold(KEY_SPACE, true)
			return
	# From the ground onto the first of them.
	_hold(KEY_SPACE, _frame % 12 < 3)


## Waits in front of a full-width hazard until there is time to pass, and walks round a narrow one.
func _wait_for_hazard(me: Vector2, side: float) -> bool:
	for zone: HazardZone in get_tree().get_nodes_in_group(&"hazards"):
		if not zone.is_enabled:
			continue
		var edge: float = (zone.position.x - me.x) * side - zone.half.x
		if edge < -zone.half.x or edge > 230.0:
			continue
		if zone.half.x > 400.0:
			continue
		if zone.clear_height < 100.0 and zone.half.x < 130.0:
			# Low flames and live rails are jumped at a run.
			if edge > 0.0 and edge < 125.0 and not level.player.is_airborne():
				_hold(KEY_SPACE, true)
		elif edge > 30.0 and zone.get_safe_time() < 0.35 + (edge + zone.half.x * 2.0) / 560.0:
			_move(Vector2(side if edge > 90.0 else 0.0, 0.0))
			return true
	return false


func _has_clear_shot(enemy: Enemy) -> bool:
	var me: Player = level.player
	var gap: float = enemy.position.x - me.position.x
	return absf(enemy.height - me.height) < 60.0 and Ledge.trace(me.position.x, me.height + Gun.SHOT_HEIGHT, Vector2(signf(gap), 0.0), absf(gap)) >= absf(gap)

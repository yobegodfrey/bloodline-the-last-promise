extends EncounterSuite
## Two promises of the picture: somebody who rolls travels over the ground instead of turning about his feet, and eyes that
## shine in the dark stay in the face they belong to. Both are watched in real fights as well.

const STATES: Array[Enemy.State] = [
	Enemy.State.PATROL, Enemy.State.ALERT, Enemy.State.ENGAGE, Enemy.State.WINDUP, Enemy.State.STRIKE, Enemy.State.RECOVER, Enemy.State.BLOCK,
	Enemy.State.DODGE, Enemy.State.STAGGER, Enemy.State.LAUNCHED, Enemy.State.KNOCKDOWN, Enemy.State.GETUP, Enemy.State.RALLY, Enemy.State.SCRIPTED,
]

var _darkness: Darkness
## The middle of the head in the latest drawing of the watched enemy, seen from his picture.
var _drawn: Vector2 = Vector2.ZERO


func run() -> void:
	seed(5)
	await load_arena()
	remove_barrels()
	_test_data()
	await _test_rolls()
	await _test_safety()
	await _test_choice()
	await _test_walls()
	await _test_interrupted()
	await _test_rolls_in_fights()
	await _test_eyes()
	await _test_eyes_in_fight()


func _test_data() -> void:
	var data: EnemyData = get_enemy("acrobat")
	check(data.rolls and not data.vaults, "the acrobat rolls")
	var pending: Array[EnemyMove] = data.moves + data.specials
	while not pending.is_empty():
		var move: EnemyMove = pending.pop_back()
		if move == null:
			continue
		check(move.style != &"flip_kick", "nothing of his turns him about his feet")
		check(move.style != &"roll" or move.kind == EnemyMove.Kind.CHARGE and move.attack.high < 150.0, "a rolling blow travels, and is as low as he is")
		pending.append_array([move.follow_up, move.alternate])


## Follows one roll to its end, tick by tick. Returns how far he went.
func _follow(enemy: Enemy, name_text: String) -> float:
	var way: int = enemy.facing
	var start: float = enemy.position.x
	var last: float = start
	var turn: float = 0.0
	var is_dodge: bool = enemy.state == Enemy.State.DODGE
	var states: Array[Enemy.State] = [enemy.state]
	var bad: Array[String] = []
	var full: float = 210.0 * enemy.data.size
	var ticks: int = 0
	while enemy.state in states and enemy.get_roll().x >= 0.0 and enemy.get_roll().x < 1.0 and ticks < 90:
		await get_tree().physics_frame
		await get_tree().process_frame
		ticks += 1
		var now: float = enemy.get_roll().x
		if now < 0.0:
			break
		if (enemy.position.x - last) * way < 3.0:
			bad.append("still at %.2f" % now)
		last = enemy.position.x
		if now < turn:
			bad.append("back at %.2f" % now)
		turn = now
		if enemy.facing != way:
			bad.append("turned round at %.2f" % now)
		var visual: EnemyVisual = enemy.get_node(^"Visual")
		if turn > 0.0 and turn < 1.0 and enemy.hurtbox.body_height > full * 0.6:
			bad.append("a full target at %.2f" % now)
		if turn > 0.15 and turn < 0.85:
			if visual._pose[Pose.ROOT] != 0.0 or visual._pose[Pose.HIP_DROP] < 35.0:
				bad.append("not tucked at %.2f" % now)
			var place: Transform2D = RollArt.get_place(visual._pose, visual._roll)
			if absf(RollArt.get_lowest(RollArt.get_joints(visual._pose), place) - RollArt.GROUND) > 1.0:
				bad.append("off the ground at %.2f" % now)
			if absf(visual._roll - turn) > 0.12:
				bad.append("the picture lags at %.2f" % now)
	check(bad.is_empty(), "%s: forward, tucked and on the ground, %s" % [name_text, bad.slice(0, 4)])
	check(turn == 1.0, "%s: one whole turn, %.2f" % [name_text, turn])
	if is_dodge:
		while enemy.state == Enemy.State.DODGE:
			await get_tree().physics_frame
	return (enemy.position.x - start) * way


func _test_rolls() -> void:
	for side: int in [1, -1]:
		var text: String = "facing %s" % ("left" if side > 0 else "right")
		var enemy: Enemy = await place("acrobat", Vector2(220 * side, 0))
		enemy.roll_to(player.position.x - 150.0 * side)
		check(enemy.facing == -side, "%s: he faces the way he rolls" % text)
		var visual: EnemyVisual = enemy.get_node(^"Visual")
		var drop: float = 0.0
		while enemy.get_roll().x == 0.0:
			await frames(1)
			drop = visual._pose[Pose.HIP_DROP]
		check(drop > 30.0, "%s: he ducks before he goes over, %.0f" % [text, drop])
		await _follow(enemy, text)
		check(absf(enemy.position.x - (player.position.x - 150.0 * side)) < 25.0, "%s: he comes up where he meant to, off by %.0f" % [text, enemy.position.x - (player.position.x - 150.0 * side)])
		check(enemy.state == Enemy.State.ENGAGE, "%s: and is ready again" % text)
		await frames(3)
		check(enemy.facing == side and enemy.hurtbox.body_height == 210.0 * enemy.data.size, "%s: at his full height, looking at Mabullet" % text)
		await frames(20)
		check(visual._roll in [0.0, 1.0] and visual._pose[Pose.HIP_DROP] < 30.0, "%s: standing" % text)
		# The blow that rolls.
		enemy = await place("acrobat", Vector2(300 * side, 0))
		player.combat._safe_time = 9.0
		enemy.attack.start(enemy.data.moves[2])
		while enemy.state == Enemy.State.WINDUP:
			await frames(1)
		check(enemy.state == Enemy.State.STRIKE, "%s: the rolling blow comes" % text)
		var distance: float = await _follow(enemy, "%s, rolling blow" % text)
		check(distance > 240.0 and distance < 340.0, "%s: it carries him %.0f" % [text, distance])


## Safe from the first duck until his feet come down, and open while he gets up.
func _test_safety() -> void:
	var enemy: Enemy = await place("acrobat", Vector2(-600, 0))
	enemy.roll_to(enemy.position.x + 340.0)
	var hits: Array[float] = []
	while enemy.state == Enemy.State.DODGE:
		var turn: float = enemy.get_roll().x
		check(enemy.roll.is_safe() == (turn < EnemyRoll.SAFE_TURN), "safe while he rolls, at %.2f" % turn)
		if enemy.roll.is_safe():
			check(strike(enemy, 1.0) == Hurtbox.Result.DODGED, "a blow misses him at %.2f" % turn)
		else:
			hits.append(turn)
		await frames(1)
	check(hits.size() >= 12, "he is open for %d ticks at the end" % hits.size())
	enemy = await place("acrobat", Vector2(-600, 0))
	enemy.roll_to(enemy.position.x + 340.0)
	while enemy.roll.is_safe():
		await frames(1)
	check(strike(enemy, 5.0, 100.0) == Hurtbox.Result.HIT and enemy.state == Enemy.State.STAGGER, "a blow at the end of it lands")


## The brain rolls under a blow, past him when nobody swings, and away on Easy.
func _test_choice() -> void:
	for side: int in [1, -1]:
		for level: int in 3:
			var enemy: Enemy = await place("acrobat", Vector2(150 * side, 0), level)
			player.facing = side
			for i: int in 200:
				enemy.brain._react_cooldown = 0.0
				enemy.brain.on_player_swing(null)
				if enemy.state == Enemy.State.DODGE:
					break
				enemy.change_state(Enemy.State.ENGAGE)
			var goes_past: bool = level > 0
			check(enemy.roll.is_active and enemy.facing == (-side if goes_past else side), "side %d, level %d: he rolls %s" % [side, level, "past" if goes_past else "away"])
			await _follow(enemy, "side %d, level %d" % [side, level])
			check((signf(enemy.position.x - player.position.x) == -side) == goes_past, "side %d, level %d: and gets there" % [side, level])
	# Others still dodge as they did.
	var other: Enemy = await place("assassin", Vector2(110, 0))
	other.change_state(Enemy.State.DODGE)
	check(not other.roll.is_active and other.get_roll().x < 0.0, "nobody else rolls")


func _test_walls() -> void:
	var crate: Ledge = arena.find_child("CrateA", true, false)
	var edge: float = crate.position.x - crate.width * 0.5 - Ledge.BODY
	var enemy: Enemy = await place("acrobat", Vector2(edge - 200.0 - SPOT.x, 0))
	check(not EnemyRoll.is_clear(enemy, edge + 100.0) and EnemyRoll.is_clear(enemy, edge - 460.0), "he looks where he rolls")
	for gap: float in [5.0, 60.0, 130.0, 230.0]:
		enemy = await place("acrobat", Vector2(edge - gap - SPOT.x, 0))
		var visual: EnemyVisual = enemy.get_node(^"Visual")
		enemy.roll_to(edge + 200.0)
		var most: float = 0.0
		var last: float = 0.0
		while enemy.state == Enemy.State.DODGE:
			await frames(1)
			if enemy.roll.is_active:
				most = maxf(most, absf(enemy.roll.turn - last))
				last = enemy.roll.turn
		check(last in [0.0, 1.0] and most < 0.1 and enemy.position.x <= edge + 2.0, "against a crate %.0f away he ends on his feet, turn %.2f" % [gap, last])
		await frames(15)
		check(visual._roll in [0.0, 1.0], "and is drawn upright")


## Thrown out of the roll, he is never left upside down, and nothing jumps.
func _test_interrupted() -> void:
	for wanted: float in [0.2, 0.5, 0.8, 0.95]:
		var enemy: Enemy = await place("acrobat", Vector2(-600, 0))
		var visual: EnemyVisual = enemy.get_node(^"Visual")
		enemy.roll_to(enemy.position.x + 340.0)
		while enemy.roll.turn < wanted:
			await frames(1)
		enemy.stagger()
		var last: float = visual._roll
		var most: float = 0.0
		for i: int in 20:
			await frames(1)
			most = maxf(most, absf(visual._roll - last))
			last = visual._roll
		check(last in [0.0, 1.0] and most < 0.2 and not enemy.roll.is_active, "stopped at %.2f he finds his feet, %.2f" % [wanted, most])
		check(enemy.hurtbox.body_height == 210.0 * enemy.data.size, "and is a full target again")


## Acrobats against the bot, with their own brains. Every tick of every roll is looked at.
func _test_rolls_in_fights() -> void:
	var ways: Dictionary = {1: 0, -1: 0}
	var stood: int = 0
	var spun: int = 0
	var big: int = 0
	for round_: int in 3:
		await place("acrobat", Vector2(400, 0), 1 + round_ % 2)
		director._gap_left = 0.0
		director.spawn(get_enemy("acrobat"), SPOT + Vector2(-420, 0))
		var bot: FightBot = FightBot.new()
		bot.stage = arena
		bot.director = director
		add_child(bot)
		var before: Dictionary = {}
		for i: int in 60 * 25:
			await get_tree().physics_frame
			player.combat.health.current = player.combat.health.maximum
			for enemy: Enemy in director.enemies:
				enemy.health.current = enemy.health.maximum
				var turn: float = enemy.get_roll().x
				var was: Array = before.get(enemy, [-1.0, 0.0])
				if turn > 0.0 and turn < 1.0:
					if was[0] <= 0.0:
						ways[enemy.facing] += 1
					elif (enemy.position.x - was[1]) * enemy.facing < 1.0 and not enemy.roll._is_blocked and not enemy.has_hit_wall():
						stood += 1
					big += int(enemy.hurtbox.body_height > 130.0)
				var visual: EnemyVisual = enemy.get_node(^"Visual")
				# Only being thrown or lying down may turn the whole figure.
				if absf(visual._pose[Pose.ROOT]) > 0.4 and enemy.state in [Enemy.State.STRIKE, Enemy.State.DODGE, Enemy.State.WINDUP] and enemy.time > 0.25:
					spun += 1
				before[enemy] = [turn, enemy.position.x]
		bot.set_physics_process(false)
		bot.release()
		bot.queue_free()
		await frames(2)
	print("ROLLS in 75 s of fighting: %s" % [ways])
	check(ways[1] >= 5 and ways[-1] >= 5, "they roll both ways, %s" % [ways])
	check(stood == 0, "never on the spot, %d ticks" % stood)
	check(spun == 0, "never about their feet, %d ticks" % spun)
	check(big == 0, "and the target is as small as the picture, %d ticks" % big)


func _open_darkness() -> void:
	_darkness = Darkness.new()
	_darkness.player = player
	_darkness.director = director
	var layer: CanvasLayer = CanvasLayer.new()
	arena.add_child(layer)
	layer.add_child(_darkness)
	_darkness.is_dark = true


## Notes the head each time he is drawn, worked out here from the pose and nothing else.
func _watch(enemy: Enemy) -> void:
	var visual: EnemyVisual = enemy.get_node(^"Visual")
	visual.draw.connect(func() -> void:
		var body: Transform2D = Transform2D(0.0, Vector2(enemy.facing, 1.0) * enemy.data.size, 0.0, Vector2(0.0, -enemy.height))
		_drawn = body * visual._get_place() * FigureArt.get_joint(visual._pose, visual._look.bulk, &"head").origin)


## How far the shining eyes are from the middle of the head that is on the screen.
func _get_drift(enemy: Enemy) -> float:
	var visual: EnemyVisual = enemy.get_node(^"Visual")
	var head: Vector2 = visual.get_global_transform_with_canvas() * _drawn
	var worst: float = 0.0
	for eye: Vector2 in HeadArt.get_eyes(visual.get_look(), visual.get_face().determinant() < 0.0):
		worst = maxf(worst, (visual.get_face() * eye).distance_to(head))
	return worst


func _spawn_doctor(offset: float) -> Enemy:
	await place("street_fighter", Vector2(3000, 0))
	director.clear()
	var doctor: Enemy = director.spawn(load("res://resources/captains/captain_stitch.tres"), SPOT + Vector2(offset, 0))
	doctor.change_state(Enemy.State.ENGAGE)
	doctor.brain._cooldown = INF
	_watch(doctor)
	await frames(3)
	return doctor


func _test_eyes() -> void:
	_open_darkness()
	var moved: Array[float] = []
	for side: int in [1, -1]:
		var doctor: Enemy = await _spawn_doctor(420.0 * side)
		check(doctor is Boss and doctor.data.id == &"captain_stitch", "Doctor Stitch is here")
		var visual: EnemyVisual = doctor.get_node(^"Visual")
		var radius: float = FigureArt.HEAD_RADIUS * doctor.data.size
		for state: Enemy.State in STATES:
			if state in Enemy.ATTACK_STATES:
				doctor.attack.start(doctor.get_moves()[0])
			doctor.change_state(state)
			if state == Enemy.State.LAUNCHED:
				doctor.height = 160.0
			var worst: float = 0.0
			for i: int in 12:
				await get_tree().process_frame
				worst = maxf(worst, _get_drift(doctor))
			check(worst > 0.0 and worst < radius * 0.65, "side %d, %s: the eyes are in the face, %.1f from its middle" % [side, Enemy.State.keys()[state], worst])
			moved.append(visual.get_face().origin.y)
			doctor.attack.cancel()
			doctor.height = 0.0
			doctor.position.x = SPOT.x + 420.0 * side
		var eyes: Array[Vector2] = HeadArt.get_eyes(visual.get_look(), visual.get_face().determinant() < 0.0)
		var across: Vector2 = visual.get_face() * eyes[1] - visual.get_face() * eyes[0]
		check(eyes.size() == 2 and signf(across.x) == doctor.facing, "side %d: they look the way he faces" % side)
	check(moved.max() - moved.min() > 60.0, "and go up and down with the head, by %.0f" % (moved.max() - moved.min()))
	var patched: FigureLook = Cast.get_look(&"captain_harpoon")
	check(HeadArt.get_eyes(patched).size() == 1, "nothing shines through an eyepatch")
	check(Blinker.read(Blinker.get_shut(&"neutral"))[1] == 0.0, "and nothing through closed lids")


## Lights going on and off while he fights the bot, with the camera moving and at half the drawing rate as well.
func _test_eyes_in_fight() -> void:
	for is_slow: bool in [false, true]:
		SettingsManager.set_value(&"performance_mode", is_slow)
		var doctor: Enemy = await _spawn_doctor(300.0)
		doctor.brain._cooldown = 0.5
		director._gap_left = 0.0
		var bot: FightBot = FightBot.new()
		bot.stage = arena
		bot.director = director
		add_child(bot)
		var worst: float = 0.0
		var seen: Dictionary = {}
		var strengths: Dictionary = {}
		for i: int in 60 * 25:
			await get_tree().process_frame
			_darkness.is_dark = i % 240 < 150
			player.combat.health.current = player.combat.health.maximum
			doctor.health.current = maxf(doctor.health.current, doctor.health.maximum * 0.5)
			seen[doctor.state] = true
			strengths[snappedf(_darkness._strength, 0.2)] = true
			# A blow makes the whole figure tremble for a moment, eyes and all. That is not drift.
			if (doctor.get_node(^"Visual") as EnemyVisual)._flinch <= 0.0:
				worst = maxf(worst, _get_drift(doctor))
		check(seen.size() >= 5 and strengths.size() >= 5, "a real fight in changing light, %d states" % seen.size())
		check(worst < FigureArt.HEAD_RADIUS * doctor.data.size * 0.65, "%s: at most %.1f from the middle of the face" % ["30 pictures" if is_slow else "60 pictures", worst])
		bot.set_physics_process(false)
		bot.release()
		bot.queue_free()
		await frames(2)
	SettingsManager.set_value(&"performance_mode", false)

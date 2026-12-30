extends LevelSuite
## The rules shared by Levels 2 to 12: story data, checkpoints, hazards, stealth, gaps and boss mechanics.

const STORY_LEVELS: int = 12


func run() -> void:
	SettingsManager.set_value(&"hit_stop", false)
	_test_data()
	_test_boss_data()
	await _test_checkpoints()
	await _test_arrivals()
	await _test_stealth()
	await _test_gaps()
	await _test_hazards()
	await _test_load()
	await _test_grenade()
	await _test_cover_boss()
	await _test_armour_boss()
	await _test_counter_boss()
	await _test_wheel()
	await _test_darkness()
	await _test_survival()
	await _test_clues()
	await _test_emptied_guns()
	await _test_epilogue()
	await _test_continue()


func _test_data() -> void:
	var themes: Array[String] = []
	for level_data: Dictionary in Campaign.get_levels():
		var id: String = level_data.id
		check(Campaign.is_built(level_data) and ResourceLoader.exists(level_data.scene), "%s: has a scene" % id)
		check(level_data.collectibles.size() == 3, "%s: three things to find" % id)
		for key: String in level_data.get("tallies", {}).keys() + level_data.get("limits", {}).keys():
			check(level_data.objectives.has(key), "%s: objective %s is described" % [id, key])
		var source: String = FileAccess.get_file_as_string("res://scripts/levels/%s.gd" % id)
		var story: Dictionary = (load("res://data/dialogue/%s.json" % id) as JSON).data
		for scene_id: String in story:
			check('talk("%s")' % scene_id in source or scene_id.begins_with("clue_") or scene_id.begins_with("memory_") or scene_id == "nia_waiting", "%s: scene %s is used" % [id, scene_id])
			for line: Dictionary in story[scene_id]:
				check(line.text.length() <= 90, "%s %s: short enough for a panel" % [id, scene_id])
				check(not line.has("picture") or ComicArt.has_picture(StringName(line.picture)), "%s: picture %s exists" % [id, line.get("picture", "")])
				check(not line.has("speaker") or Cast.NAMES.has(StringName(line.speaker)), "%s: speaker %s exists" % [id, line.get("speaker", "")])
				check(not line.has("sound") or AudioManager.get_sound(StringName(line.sound)) != null, "%s: sound %s exists" % [id, line.get("sound", "")])
		for token: RegExMatch in RegEx.create_from_string("\\{([a-z_]+)\\}").search_all(source):
			var action: StringName = StringName(token.get_string(1))
			check(TouchControls.BUTTONS.has(action) or TouchControls.TOP_BUTTONS.has(action) or LevelHud.TOUCH_WORDS.has(action) or action == &"interact" or String(action).begins_with("move_"), "%s: the hint for %s makes sense on touch" % [id, action])
		var pattern: RegEx = RegEx.create_from_string('talk\\("([a-z0-9_]+)"\\)')
		for found: RegExMatch in pattern.search_all(source):
			check(story.has(found.get_string(1)), "%s: scene %s is written" % [id, found.get_string(1)])
		pattern.compile('play_music\\(&"([a-z_]+)"')
		var theme: String = ""
		for found: RegExMatch in pattern.search_all(source):
			var music: String = found.get_string(1)
			check(ResourceLoader.exists("res://assets/music/%s_calm.res" % music), "%s: music %s exists" % [id, music])
			if theme.is_empty() and not music in ["home", "sorrow"]:
				theme = music
		check(not theme in themes, "%s: has its own music, %s" % [id, theme])
		themes.append(theme)
	for id: String in themes:
		var calm: AudioStream = load("res://assets/music/%s_calm.res" % id)
		if ResourceLoader.exists("res://assets/music/%s_drive.res" % id):
			check(is_equal_approx(calm.get_length(), load("res://assets/music/%s_drive.res" % id).get_length()), "%s: layers stay in step" % id)
	for picture: String in ComicArt.get_described():
		for person: Array in ComicArt.get_described()[picture].get("people", []) + ComicArt.get_described()[picture].get("busts", []):
			check(Cast._data.is_empty() or Cast._data.has(StringName(person[0])), "%s: %s has a look" % [picture, person[0]])


func _test_boss_data() -> void:
	var seen: Array[String] = []
	for i: int in STORY_LEVELS:
		var encounter: EncounterData = load("res://resources/encounters/level_%02d/boss.tres" % (i + 1))
		var boss: BossData = encounter.waves[0].entries[0].enemy
		check(not String(boss.id) in seen, "level %d has its own boss" % (i + 1))
		seen.append(String(boss.id))
		check(boss.phases.size() >= 2 and boss.phases[0].starts_at == 1.0, "%s has phases" % boss.id)
		check(not boss.subtitle.is_empty() and not boss.defeat_line.is_empty(), "%s is presented" % boss.id)
		for k: int in boss.phases.size():
			check(k == 0 or boss.phases[k].starts_at < boss.phases[k - 1].starts_at, "%s phase %d comes later" % [boss.id, k])
			for move: EnemyMove in boss.phases[k].moves:
				var step: EnemyMove = move
				while step != null:
					check(step.attack.startup >= 0.35, "%s: every blow is announced" % boss.id)
					# Heavy damage must leave an answer: a red warning or a parry, never neither.
					check(step.damage <= 20.0, "%s: no blow takes more than a fifth" % boss.id)
					step = step.follow_up
		Cast.get_look(boss.id)
		check(Cast._data.has(boss.id) and Cast.NAMES.has(boss.id), "%s has a look and a name" % boss.id)


func _open(id: int, checkpoint: String, difficulty: int = 1) -> void:
	level_id = "level_%02d" % id
	SaveManager.start_new(difficulty)
	SaveManager.begin_level(level_id, difficulty)
	SaveManager.data.checkpoint = checkpoint
	SaveManager.save()
	await open_level()
	await _finish_talk()


func _finish_talk() -> void:
	for i: int in 200:
		if not level.dialogue.is_playing():
			break
		level.dialogue._can_skip = true
		level.dialogue.skip()
		await frames(2)


## Every section of every level can be loaded directly, on solid ground and inside its area.
func _test_checkpoints() -> void:
	for id: int in range(2, STORY_LEVELS + 1):
		await _open(id, "")
		var sections: Array[StringName] = level.sections.duplicate()
		await close_level()
		for section: StringName in sections:
			await _open(id, String(section))
			var player: Player = level.player
			check(level.section == section, "level %d %s: resumes there" % [id, section])
			check(player.position.x > level._area.x and player.position.x < level._area.y, "level %d %s: inside its area" % [id, section])
			check(level.goal != Vector2.ZERO or level.is_fighting, "level %d %s: shows where to go" % [id, section])
			var drawn: Array = level.get_node("Scenery").find_children("*", "Node2D", true, false).filter(func(node: Node) -> bool: return node is SceneryBlock and node._is_drawn and node.is_visible_in_tree())
			var left: float = INF
			var right: float = -INF
			for block: SceneryBlock in drawn:
				left = minf(left, block.global_position.x)
				right = maxf(right, block.global_position.x + block.width)
			var home: bool = section == &"home"
			check(home or left <= level._area.x + 1.0 or left <= level.camera.global_position.x - 1200.0, "level %d %s: scenery on the left" % [id, section])
			check(home or right >= level._area.y - 1.0 or right >= level.camera.global_position.x + 1200.0, "level %d %s: scenery on the right" % [id, section])
			check(drawn.size() <= 9, "level %d %s: only nearby scenery is drawn, %d" % [id, section, drawn.size()])
			_check_moving_scenery("level %d %s" % [id, section])
			await close_level()


## Moving scenery stays out of the still scenery, and its restart cannot be seen.
func _check_moving_scenery(where: String) -> void:
	for road: LoopScroller in level.get_node("Scenery").find_children("*", "Node2D", true, false).filter(func(node: Node) -> bool: return node is LoopScroller):
		var step: Vector2 = road.speed.normalized() * road.period
		var pairs: int = 0
		var from: float = INF
		var to: float = -INF
		for one: SceneryBlock in road.get_children():
			from = minf(from, road._home.x + one.position.x + minf(step.x, 0.0))
			to = maxf(to, road._home.x + one.position.x + one.width + maxf(step.x, 0.0))
			for other: SceneryBlock in road.get_children():
				if other.position.is_equal_approx(one.position + step):
					pairs += 1
					check(other.variant == one.variant and other.theme == one.theme and other.width == one.width, "%s: %s and %s look the same" % [where, one.name, other.name])
		check(pairs > 0, "%s: the moving scenery repeats" % where)
		if not road.is_visible_in_tree():
			continue
		for still: Node in level.get_node("Scenery").get_children():
			if still is SceneryBlock and still.position.x < minf(to, level._area.y) and still.position.x + still.width > maxf(from, level._area.x):
				check(false, "%s: the moving scenery covers %s" % [where, still.name])


## Story scenes pause the game at once. The place has to be there all the same.
func _test_arrivals() -> void:
	await _open(5, "convoy")
	level.player.position = Vector2(24500, 860)
	level.set_area(24000, 28800)
	level.camera.snap()
	get_tree().paused = true
	await frames(3)
	check(SceneryBlock.find_at(get_tree(), level.camera.global_position.x) != null, "scenery is drawn while the game is paused")
	get_tree().paused = false
	await close_level()


func _test_stealth() -> void:
	await _open(3, "")
	var guard: Enemy = level.director.enemies[0]
	check(not level.director.enemies.any(func(enemy: Enemy) -> bool: return enemy.is_aware), "guards start unaware")
	var hit: HitData = HitData.new()
	hit.damage = 38.0
	hit.source = level.player
	guard.hurtbox.receive(hit)
	check(guard.health.is_dead() and int(SaveManager.data.run.tally.get("unaware", 0)) == 1, "a blow on an unaware guard does triple damage")
	var others: Array = level.director.enemies.filter(func(enemy: Enemy) -> bool: return enemy.is_aware)
	check(others.is_empty(), "and nobody far away hears it")
	var light: WatchLight = level.get_node("Actors/Light1")
	level.player.input.clear()
	for i: int in 90:
		level.player.position = Vector2(light.get_pool().x, Ledge.PLANE_Y)
		await get_tree().physics_frame
	check(level.was_seen(), "standing in the light raises the alarm")
	check(level.director.enemies.size() >= 4, "and brings guards")
	check(not light.is_watching(), "the light rests afterwards")
	await close_level()
	check("quiet" in Campaign.get_level("level_03").limits, "an alarm costs the optional objective")


func _test_gaps() -> void:
	await _open(7, "roofs")
	var player: Player = level.player
	player.combat.health.current = 6.0
	var gap: Gap = level.get_node("Scenery/Gap1")
	player.position = Vector2(gap.position.x - 40.0, 830)
	await frames(3)
	check(player.position.x < gap.position.x - gap.width * 0.5, "a fall puts him back on the near side")
	check(player.combat.health.current >= 1.0 and not player.combat.health.is_dead(), "and never takes his last health")
	check(int(SaveManager.data.run.tally.falls) == 1, "it is counted")
	# A running jump clears every alley from a fair distance.
	for i: int in range(1, 7):
		gap = level.get_node("Scenery/Gap%d" % i)
		check(gap.width <= 300.0, "alley %d is jumpable" % i)
	gap = level.get_node("Scenery/Gap1")
	player.position = Vector2(gap.position.x - gap.width * 0.5 - 420.0, 830)
	level.set_area(10400, 26400)
	await frames(2)
	send_key(KEY_D, true)
	send_key(KEY_SHIFT, true)
	for i: int in 120:
		await get_tree().physics_frame
		if player.position.x > gap.position.x - gap.width * 0.5 - 45.0:
			break
	send_key(KEY_SPACE, true)
	await frames(50)
	for key: Key in [KEY_SPACE, KEY_D, KEY_SHIFT]:
		send_key(key, false)
	check(player.position.x > gap.position.x + gap.width * 0.5 and int(SaveManager.data.run.tally.falls) == 1, "a running jump clears it")
	await close_level()
	await _open(8, "barges")
	player = level.player
	var barge: MovingPlatform = level.get_node("Scenery/Platform1")
	player.position = Vector2(barge.position.x, 830)
	var before: float = player.position.x
	await frames(150)
	check(absf(player.position.x - before) > 60.0 and int(SaveManager.data.run.tally.get("falls", 0)) == 0, "a barge carries him")
	await close_level()


func _test_hazards() -> void:
	await _open(3, "line")
	var player: Player = level.player
	var steam: HazardZone = level.get_node("Actors/Steam1")
	player.position = steam.position
	player.combat._safe_time = 0.0
	var warned: bool = false
	var health: float = player.combat.health.current
	for i: int in 260:
		await get_tree().physics_frame
		player.position = steam.position
		if steam.phase == HazardZone.Phase.WARNING:
			warned = true
			if i % 20 == 0:
				check(player.combat.health.current == health, "no damage during the warning")
		if player.combat.health.current < health:
			break
	check(warned and player.combat.health.current < health, "steam warns first and then hurts")
	steam.is_enabled = false
	player.combat._safe_time = 0.0
	health = player.combat.health.current
	await frames(200)
	check(player.combat.health.current == health, "a hazard that is switched off is harmless")
	await close_level()


func _test_load() -> void:
	await _open(3, "racks")
	level.director.drops_in = false
	var load_node: FallingLoad = level.get_node("Actors/Load1")
	level.player.position = load_node.position + Vector2(-700, 0)
	level._set_battlefield(level._area)
	var enemy: Enemy = level.director.spawn(load("res://resources/enemies/bruiser.tres"), load_node.position)
	enemy.change_state(Enemy.State.SCRIPTED)
	enemy.change_state(Enemy.State.ENGAGE)
	enemy.set_physics_process(false)
	var hit: HitData = HitData.new()
	hit.damage = 5.0
	hit.source = level.player
	load_node._health.apply(hit)
	check(not load_node.is_ready_to_drop(), "striking the lever releases the load")
	await frames(45)
	check(enemy.health.current <= enemy.health.maximum - 100.0, "it crushes whoever stands under it")
	check(int(SaveManager.data.run.tally.loads) >= 1, "and that is counted")
	await frames(60 * 11)
	check(load_node.is_ready_to_drop(), "it is winched up again")
	await close_level()


func _test_grenade() -> void:
	await _open(5, "gate")
	level._set_battlefield(level._area)
	var player: Player = level.player
	var thrower: Enemy = level.director.spawn(load("res://resources/enemies/grenadier.tres"), player.position + Vector2(500, 0))
	thrower.set_physics_process(false)
	player.combat._safe_time = 0.0
	var health: float = player.combat.health.current
	EnemyGrenade.throw(thrower, player.position, thrower.data.moves[0])
	await frames(30)
	check(player.combat.health.current == health, "a grenade gives time to leave")
	player.position.x += 260.0
	await frames(60)
	check(player.combat.health.current == health, "outside the ring he is safe")
	EnemyGrenade.throw(thrower, player.position, thrower.data.moves[0])
	await frames(75)
	check(player.combat.health.current < health, "inside it he is not")
	await close_level()


## Starts a boss fight and returns the boss once it is ready to fight.
func _meet_boss(id: int) -> Boss:
	await _open(id, "boss")
	if level.goal.x > level.player.position.x:
		level.player.position.x = level.goal.x + 5.0
	for i: int in 60 * 25:
		await get_tree().physics_frame
		await _finish_talk()
		if level.is_fighting and not level.director.enemies.is_empty():
			break
	var boss: Boss = level.director.enemies[0]
	boss.change_state(Enemy.State.ENGAGE)
	return boss


func _strike(boss: Boss, damage: float, kind: HitData.Kind, armour_damage: float = 0.0) -> Hurtbox.Result:
	var hit: HitData = HitData.new()
	hit.damage = damage
	hit.kind = kind
	hit.armour_damage = armour_damage
	hit.stagger = 30.0
	hit.source = level.player
	return boss.hurtbox.receive(hit)


func _test_cover_boss() -> void:
	var boss: Boss = await _meet_boss(2)
	boss.position = boss.cover_spot
	boss.change_state(Enemy.State.ENGAGE)
	check(boss.is_in_cover() and _strike(boss, 10.0, HitData.Kind.RANGED) == Hurtbox.Result.BLOCKED, "the Lieutenant is safe behind his barricade")
	boss.attack.start(boss.get_moves()[0])
	check(_strike(boss, 10.0, HitData.Kind.RANGED) == Hurtbox.Result.HIT, "until he leans out to shoot")
	await frames(100)
	check(level.director.enemies.size() > 1, "he calls others in")
	_strike(boss, 9999.0, HitData.Kind.HEAVY)
	check(boss.phase_index == 1 and not boss.is_in_cover(), "his second phase leaves the cover")
	for i: int in boss.get_phases().size() - 1:
		boss.change_state(Enemy.State.ENGAGE)
		_strike(boss, 9999.0, HitData.Kind.HEAVY)
	check(boss.health.is_dead() and level.director.enemies.is_empty(), "when he falls, the others give up, phase %d, state %d, health %.0f, %d left" % [boss.phase_index, boss.state, boss.health.current, level.director.enemies.size()])
	await close_level()


func _test_armour_boss() -> void:
	var boss: Boss = await _meet_boss(4)
	var armour: float = boss.health.armour
	_strike(boss, 5.0, HitData.Kind.LIGHT, 20.0)
	check(armour > 0.0 and boss.health.armour == armour, "light attacks do not touch the Butcher's armour")
	_strike(boss, 5.0, HitData.Kind.HEAVY, 20.0)
	check(boss.health.armour == armour - 20.0, "heavy ones do")
	_strike(boss, 1.0, HitData.Kind.HEAVY, 999.0)
	check(boss.health.armour == 0.0, "and break it")
	boss._armour_wait = 0.1
	await frames(12)
	check(boss.health.armour > 0.0, "it returns after a while")
	await close_level()


func _test_counter_boss() -> void:
	var boss: Boss = await _meet_boss(7)
	level.player.position = Vector2(boss.position.x - 120.0, boss.position.y)
	boss._counter_wait = 0.0
	for i: int in boss.get_phase().counter_after - 1:
		boss.change_state(Enemy.State.ENGAGE)
		level.player.combat.swing_started.emit(AttackData.new())
	check(boss.state != Enemy.State.WINDUP or boss.attack.move != boss.get_phase().counter, "a short string is safe against Razor")
	boss.change_state(Enemy.State.ENGAGE)
	level.player.combat.swing_started.emit(AttackData.new())
	check(boss.state == Enemy.State.WINDUP and boss.attack.move == boss.get_phase().counter, "a longer one is answered")
	check(boss.attack.warning_time >= EnemyAttack.SHORTEST_WARNING and boss.get_phase().counter.can_parry, "with a warning, and it can be parried")
	await close_level()


func _test_wheel() -> void:
	await _open(9, "entrance")
	var wheel: RuleWheel = level._wheel
	var player: Player = level.player
	level._set_battlefield(level._area)
	var enemy: Enemy = level.director.spawn(load("res://resources/enemies/street_fighter.tres"), player.position + Vector2(400, 0))
	wheel._set_rule(&"double")
	check(player.combat.hurtbox.damage_scale == 2.0 and enemy.hurtbox.damage_scale == 2.0, "double or nothing counts for both sides")
	wheel._set_rule(&"fast")
	check(player.combat.hurtbox.damage_scale == 1.0 and level.director.speed_scale > 1.0, "a new rule replaces the old one")
	player.combat.health.current = 20.0
	wheel._set_rule(&"house")
	check(player.combat.health.current > 20.0, "the house can pay")
	wheel._set_rule(&"armour")
	check(enemy.health.armour > 0.0, "or arm them")
	wheel.clear()
	check(level.director.speed_scale == 1.0 and wheel.rule == &"", "and every rule ends with the fight")
	await close_level()


func _test_darkness() -> void:
	var boss: Boss = await _meet_boss(10)
	check(not level.darkness.is_dark, "Blackout's first phase is lit")
	_strike(boss, 9999.0, HitData.Kind.HEAVY)
	await frames(60)
	check(level.darkness.is_dark and level.darkness.visible, "then he cuts the power")
	level._on_defeated(HitData.new())
	check(not level.darkness.is_dark, "defeat turns the lights on again")
	await close_level()


func _test_survival() -> void:
	await _open(4, "round_one")
	await frames(5)
	check(level.is_fighting and level.director.time_left > 50.0, "round one runs against the clock")
	var waves: Array = [0]
	level.director.wave_started.connect(func(_n: int, _t: int) -> void: waves[0] += 1)
	for i: int in 6:
		for enemy: Enemy in level.director.enemies.duplicate():
			var hit: HitData = HitData.new()
			hit.damage = 9999.0
			hit.source = level.player
			enemy.is_aware = true
			enemy.change_state(Enemy.State.ENGAGE)
			enemy.shield_left = 0.0
			enemy.hurtbox.receive(hit)
		await frames(85)
	check(waves[0] >= 5 and level.is_fighting, "enemies keep coming until time runs out")
	level.director.time_left = 0.01
	await frames(3)
	for enemy: Enemy in level.director.enemies.duplicate():
		enemy.shield_left = 0.0
		var hit: HitData = HitData.new()
		hit.damage = 9999.0
		hit.is_fury = true
		hit.source = level.player
		enemy.change_state(Enemy.State.ENGAGE)
		enemy.hurtbox.receive(hit)
	await frames(3)
	check(level.section == &"round_two", "and then the round is won")
	await close_level()


func _test_clues() -> void:
	await _open(6, "records")
	for i: int in 3:
		level.get_node("Actors/Desk%d" % (i + 1)).interact()
		await frames(3)
		check(level.dialogue.is_playing(), "desk %d holds a clue" % (i + 1))
		await _finish_talk()
		await frames(2)
	level.get_node("Actors/CabinetA").interact()
	await frames(3)
	await _finish_talk()
	await frames(3)
	check(level.is_fighting and not "right_file" in SaveManager.data.run.objectives, "the wrong cabinet brings guards")
	await close_level()


func _test_emptied_guns() -> void:
	await _open(11, "ambush")
	check(level.player.combat.loadout.get_magazine() == 0 and level.player.combat.loadout.get_reserve() == 0, "Victor has emptied the guns")
	check(level.player.combat.is_armed, "but not taken the blades")
	await close_level()
	await _open(11, "")
	check(not level.player.combat.is_armed, "nobody fights at the reunion")
	await close_level()


func _test_epilogue() -> void:
	await _open(12, "home")
	check(level._nia.visible and not level._nia.is_following and not level.player.combat.is_armed, "Nia is at the table")
	level.player.position = level.get_node("Actors/Cake").position + Vector2(0, 20)
	await frames(4)
	level.player.interact()
	await frames(3)
	await _finish_talk()
	await frames(4)
	check(level.is_finished and GameSession.shows_credits, "the story ends with the credits")
	check(Campaign.get_following("level_12").is_empty() and not level.results._next.visible, "and there is no next level")
	GameSession.shows_credits = false
	await close_level()


func _test_continue() -> void:
	SaveManager.start_new(1)
	check(Campaign.get_continue().is_empty(), "a fresh campaign has nothing to continue")
	SaveManager.complete_level("level_01", 2, 700.0)
	check(Campaign.get_continue().id == "level_02", "after Level 1, Continue opens Level 2")
	SaveManager.begin_level("level_02", 1)
	SaveManager.data.checkpoint = "rail"
	check(Campaign.get_continue().id == "level_02", "and later its checkpoint")
	for i: int in STORY_LEVELS:
		SaveManager.complete_level("level_%02d" % (i + 1), 1, 700.0)
	check(Campaign.get_continue().is_empty(), "a finished campaign has nothing left to continue")
	SaveManager.data.run.tally = {"falls": 2, "junk": "x"}
	SaveManager.save()
	SaveManager.load_save()
	check(int(SaveManager.data.run.tally.falls) == 2 and not SaveManager.data.run.tally.has("junk"), "counts are saved and checked")
	SaveManager.data.seen_scenes = []
	var player: DialoguePlayer = DialoguePlayer.new()
	player.seen_prefix = "level_05/"
	add_child(player)
	player.load_scenes("res://data/dialogue/level_05.json")
	player.play("opening")
	check("level_05/opening" in SaveManager.data.seen_scenes and not SaveManager.has_seen("opening"), "scenes of different levels are remembered apart")
	player._end()
	player.queue_free()

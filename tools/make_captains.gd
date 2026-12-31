extends SceneTree
## Puts the captains of the districts together from moves that other enemies already have. Run from the project folder:
## Godot --headless --path . --script res://tools/make_captains.gd
##
## Run tools/style_bosses.gd first when the bosses have changed.
##
## A move is written as "enemy phase.number": phase 0 is the list of an ordinary enemy, phases of bosses count from 1.

const PATH: String = "res://resources/captains/%s.tres"
## id: name, subtitle, last words, health, poise, size, weapon, walking and running speed, and two phases.
## Each phase: moves, line, speed, pause, and what makes it his own: armour, shield, summon, counter, ghosts.
const CAPTAINS: Dictionary = {
	"captain_iron": ["Big Iron Bram", "He presses more than shirts", "Mind... the steam...", 1250.0, 120.0, 1.3, "sledge", 150.0, 290.0, 0.0,
		[["breaker 0.0", "breaker 0.1", "bruiser 0.0"], "", 1.0, 1.0, {}],
		[["breaker 0.0", "breaker 0.1", "butcher 1.2"], "Now it gets hot!", 1.2, 0.8, {"armour": 90.0}]],
	"captain_harpoon": ["Old Harpoon", "Nothing gets off his hook", "Throw me back...", 1220.0, 100.0, 1.18, "hook", 180.0, 370.0, 0.1,
		[["warehouse_boss 1.0", "dockmaster 1.2"], "", 1.0, 1.0, {}],
		[["warehouse_boss 1.0", "dockmaster 1.2", "dockmaster 2.3"], "Fresh catch!", 1.15, 0.8, {"counter": "gang_lieutenant 4.4"}]],
	"captain_foreman": ["Foreman Kessler", "Nobody leaves before the whistle", "Shift's... over...", 1200.0, 95.0, 1.2, "pipe", 175.0, 340.0, 0.15,
		[["ringleader 0.0", "mini_boss 0.0", "mini_boss 0.1"], "", 1.0, 1.0, {"summon": "street_fighter*2"}],
		[["ringleader 0.0", "mini_boss 0.1", "breaker 0.1"], "Overtime! All of you!", 1.15, 0.85, {"summon": "street_fighter +knifer"}]],
	"captain_stitch": ["Doctor Stitch", "He never lost a patient he wanted", "I need... a second opinion...", 1080.0, 70.0, 1.06, "cleaver", 230.0, 440.0, 0.35,
		[["knifer 0.0", "knifer 0.1", "assassin 0.1"], "", 1.0, 0.9, {}],
		[["knifer 0.0", "assassin 0.0", "dockmaster 2.3"], "Hold still!", 1.25, 0.75, {"counter": "gang_lieutenant 4.4"}]],
	"captain_crucible": ["Crucible", "He pours what others cast", "Cooling... down...", 1320.0, 125.0, 1.32, "machine_gun", 140.0, 260.0, 0.0,
		[["heavy_gunner 0.0", "heavy_gunner 0.2"], "", 1.0, 1.0, {"armour": 110.0}],
		[["heavy_gunner 0.0", "heavy_gunner 0.1", "heavy_gunner 0.2"], "Melt!", 1.15, 0.8, {}]],
	"captain_pike": ["Sergeant Pike", "Twenty years on the door", "Tell the commander... I held...", 1150.0, 95.0, 1.16, "baton", 185.0, 350.0, 0.25,
		[["commander_hayes 1.0", "warden 0.0"], "", 1.0, 1.0, {"shield": 110.0}],
		[["commander_hayes 1.0", "commander_hayes 1.1", "commander_hayes 2.2"], "Backup! Where is my backup!", 1.15, 0.85, {"shield": 90.0, "summon": "warden"}]],
	"captain_crow": ["Crow", "She has not touched the ground in years", "So this is... the street...", 1050.0, 62.0, 1.0, "twin_sticks", 270.0, 540.0, 0.4,
		[["acrobat 0.0", "acrobat 0.1", "acrobat 0.2"], "", 1.0, 0.85, {}],
		[["acrobat 0.0", "acrobat 0.2", "razor 1.1"], "Catch me!", 1.25, 0.7, {"counter": "razor 1.0"}]],
	"captain_stoker": ["The Stoker", "Eleven years below deck", "Let her... burn out...", 1380.0, 135.0, 1.36, "sledge", 145.0, 280.0, 0.0,
		[["breaker 0.0", "dockmaster 1.1", "bruiser 0.0"], "", 1.0, 1.0, {}],
		[["breaker 0.0", "dockmaster 1.1", "dockmaster 1.2"], "More coal!", 1.2, 0.8, {"armour": 80.0, "summon": "bruiser"}]],
	"captain_croupier": ["The Croupier", "You never see the card he keeps", "House... always...", 1080.0, 66.0, 1.02, "knife", 260.0, 520.0, 0.45,
		[["assassin 0.0", "collector 1.0", "collector 1.1"], "", 1.0, 0.9, {}],
		[["assassin 0.0", "collector 1.0", "collector 2.2"], "Pick a card.", 1.2, 0.75, {"ghosts": true}]],
	"captain_handler": ["Handler Brandt", "He gives them numbers", "Zero... seven...", 1220.0, 100.0, 1.18, "baton", 195.0, 370.0, 0.2,
		[["blackout 1.0", "blackout 1.2", "warden 0.0"], "", 1.0, 1.0, {"summon": "warden"}],
		[["blackout 1.0", "blackout 1.1", "blackout 1.2"], "Loose! All of them!", 1.15, 0.85, {"summon": "warden +shield_bearer"}]],
	"captain_silas": ["Silas", "Victor taught him everything but mercy", "He said... you were old...", 1180.0, 80.0, 1.08, "katana", 260.0, 490.0, 0.35,
		[["duelist 0.0", "duelist 0.1"], "", 1.0, 0.9, {}],
		[["duelist 0.0", "duelist 0.1", "victor_cross 1.0"], "I have watched you fight.", 1.15, 0.75, {"counter": "gang_lieutenant 4.4"}]],
	"captain_harrow": ["Mr. Harrow", "Thirty years in the service of the house", "Dinner... is served...", 1260.0, 95.0, 1.12, "cane", 220.0, 420.0, 0.3,
		[["don_alessandro 2.0", "don_alessandro 2.1"], "", 1.0, 0.95, {}],
		[["don_alessandro 2.0", "don_alessandro 2.1", "collector 1.1"], "You will leave by the window, sir.", 1.2, 0.75, {"counter": "gang_lieutenant 4.4", "ghosts": true}]],
}


func _initialize() -> void:
	await process_frame
	for id: String in CAPTAINS:
		var row: Array = CAPTAINS[id]
		var boss: BossData = BossData.new()
		boss.id = StringName(id)
		boss.display_name = row[0]
		boss.subtitle = row[1]
		boss.defeat_line = row[2]
		boss.scene = load("res://scenes/bosses/boss.tscn")
		boss.health = row[3]
		boss.poise = row[4]
		boss.size = row[5]
		boss.weapon = StringName(row[6])
		boss.walk_speed = row[7]
		boss.run_speed = row[8]
		boss.dodge_chance = row[9]
		boss.block_chance = 0.12
		boss.stagger_guard = 3.0
		boss.fury_damage_scale = 0.55
		boss.juggle_limit = 0
		boss.fall_guard = 5.0
		boss.cooldown = 1.35
		boss.is_boss = true
		boss.shows_boss_bar = true
		boss.chain = 1
		boss.vaults = id == "captain_crow"
		boss.wits = 0.7
		boss.armour = row[10][4].get("armour", 0.0)
		for i: int in 2:
			var source: Array = row[10 + i]
			var phase: BossPhase = BossPhase.new()
			phase.starts_at = [1.0, 0.45][i]
			for text: String in source[0]:
				phase.moves.append(_get_move(text))
			phase.line = source[1]
			phase.speed_scale = source[2]
			phase.cooldown_scale = source[3]
			phase.armour = source[4].get("armour", 0.0)
			phase.shield = source[4].get("shield", 0.0)
			phase.has_ghosts = source[4].get("ghosts", false)
			if source[4].has("summon"):
				phase.summon = Waves.read_wave(source[4].summon)
				phase.summon_interval = 20.0
				phase.most_helpers = 2
			if source[4].has("counter"):
				phase.counter = _get_move(source[4].counter)
				phase.counter_after = 5
			boss.phases.append(phase)
		print(id, " ", error_string(ResourceSaver.save(boss, PATH % id)))
	quit()


## A copy, so that a captain's file stands on its own.
func _get_move(text: String) -> EnemyMove:
	var enemy: EnemyData = load("res://resources/enemies/%s.tres" % text.get_slice(" ", 0))
	var place: PackedStringArray = text.get_slice(" ", 1).split(".")
	var moves: Array[EnemyMove] = enemy.moves if place[0] == "0" else (enemy as BossData).phases[int(place[0]) - 1].moves
	return moves[int(place[1])].duplicate_deep(Resource.DEEP_DUPLICATE_ALL)

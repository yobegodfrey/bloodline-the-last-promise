class_name CombatSounds
extends Node
## Plays the sounds of Mabullet's fighting and footsteps. Other scripts can add to it with play().

@export var player: Player

## What the floor of each place sounds like. Anything else is stone.
const SURFACES: Dictionary = {
	"deck": &"step_metal", "bunker": &"step_metal", "foundry": &"step_metal", "shaft": &"step_metal", "highway": &"step_wood", "pawnshop": &"step_wood",
	"penthouse": &"step_wood", "ring": &"step_soft", "casino": &"step_soft", "lounge": &"step_soft", "dock": &"step_wood", "roof": &"step_gravel", "yard": &"step_gravel", "rail": &"step_gravel", "old_town": &"step_gravel", "refinery": &"step_gravel", "factory": &"step_gravel",
	"lobby": &"step_tile", "corridor": &"step_tile", "records": &"step_tile", "vault": &"step_tile", "club_hall": &"step_wood",
	"tunnel": &"step", "kitchen": &"step_tile", "arcade": &"step_soft", "clinic": &"step_tile", "chapel": &"step", "laundry": &"step_wet", "carriage": &"step_metal", "greenhouse": &"step_gravel", "backstage": &"step_wood",
}
## Rain lies on these.
const OPEN_GROUND: Array[String] = ["street", "market", "compound", "bridge"]
## What he stands on, when it is not the ground.
const LEDGES: Dictionary = {
	&"crate": &"step_wood", &"planks": &"step_wood", &"counter": &"step_wood", &"stage": &"step_wood", &"awning": &"step_soft", &"platform": &"step", &"car": &"step_metal", &"container": &"step_metal", &"scaffold": &"step_metal", &"catwalk": &"step_metal",
	&"balcony": &"step", &"beam": &"step_metal", &"pipes": &"step_metal", &"vent": &"step_metal", &"dumpster": &"step_metal", &"bus_stop": &"step_metal",
}
## Seconds from the start of a swing's sound to its loudest moment. It is begun so that this falls on the frame of the blow.
const PEAKS: Dictionary = {"katana": 0.055, "katana_heavy": 0.11, "axe": 0.1, "axe_heavy": 0.16, "knives": 0.035, "knives_heavy": 0.045}
const EFFORT_CHANCE: float = 0.22

## Quiet while weapons are handed to him at the start.
var _age: float = 0.0


func _ready() -> void:
	var combat: PlayerCombat = player.combat
	combat.swing_started.connect(_on_swing)
	combat.hit_landed.connect(_on_hit)
	combat.gun.fired.connect(_on_fired)
	combat.finisher_struck.connect(func(_weapon: StringName, _target: Enemy, beat: Array, _is_last: bool) -> void: play(beat[1]))
	combat.combo.tier_reached.connect(func(tier: int) -> void: _on_tier(tier))
	combat.combo.milestone_reached.connect(func(_count: int) -> void: play(&"milestone"))
	combat.combo.ended.connect(func(count: int, reason: StringName) -> void:
		if count >= ComboDisplay.WORTH_SAYING:
			play(&"combo_break" if reason in [ComboCounter.HURT, ComboCounter.MISSED] else &"combo_end"))
	combat.combo.tagged.connect(func(label: String) -> void:
		if label == "SWITCH":
			play(&"switch_blade"))
	combat.evaded.connect(_on_evaded)
	combat.bullet_dodged.connect(func(_at: Vector2, is_perfect: bool) -> void:
		play(&"bullet_by")
		if is_perfect:
			play(&"perfect"))
	combat.gun_empty.connect(play.bind(&"empty"))
	combat.reload_started.connect(func() -> void: play(StringName("reload_%s" % combat.loadout.ranged.id)))
	combat.loadout.melee_changed.connect(_on_drawn)
	combat.loadout.ranged_changed.connect(_on_drawn)
	combat.health.damaged.connect(_on_hurt)
	combat.fury.became_ready.connect(play.bind(&"fury_ready"))
	combat.fury.activated.connect(play.bind(&"fury"))
	combat.fury.denied.connect(play.bind(&"denied"))
	player.state_machine.state_changed.connect(func(_before: StringName, now: StringName) -> void:
		if now == &"Dodge":
			play(&"roll"))
	player.visual.stepped.connect(_on_step)
	player.visual.landed.connect(func() -> void:
		play(&"land")
		AudioManager.play(_get_ground(), 1.0, 0.1))


func _process(delta: float) -> void:
	_age += delta


func _on_step() -> void:
	if not player.is_airborne():
		AudioManager.play(_get_ground(), 0.0, 0.09)


func _get_ground() -> StringName:
	if player.floor_height > 0.0:
		for ledge: Ledge in get_tree().get_nodes_in_group(Ledge.GROUP):
			if is_equal_approx(ledge.height, player.floor_height) and ledge.covers(player.position.x, Ledge.TOE):
				return LEDGES.get(ledge.kind, &"step")
	return get_step(SceneryBlock.find_at(get_tree(), player.global_position.x))


## The sound of a foot in this place. Wet streets splash.
static func get_step(block: SceneryBlock) -> StringName:
	if block == null:
		return &"step"
	var theme: String = str(block.get("theme"))
	if theme in OPEN_GROUND and block.style.is_wet:
		return &"step_wet"
	return SURFACES.get(theme, &"step")


func play(sound: StringName) -> void:
	AudioManager.play(sound)


## The air is loudest at the moment the edge arrives, whatever windup the move has.
func _on_swing(attack: AttackData) -> void:
	var id: String = "%s%s" % [player.combat.loadout.melee.id, "" if attack.kind == HitData.Kind.LIGHT else "_heavy"]
	var wait: float = get_swing_delay(id, attack.startup)
	if wait < 0.012:
		play(StringName("swing_%s" % id))
	else:
		get_tree().create_timer(wait, false, true).timeout.connect(play.bind(StringName("swing_%s" % id)))
	if attack.kind != HitData.Kind.LIGHT or randf() < EFFORT_CHANCE:
		play(&"effort")


static func get_swing_delay(id: String, startup: float) -> float:
	return maxf(startup - float(PEAKS.get(id, 0.06)), 0.0)


func _on_drawn(weapon: Resource) -> void:
	if _age > 0.5:
		play(StringName("draw_%s" % weapon.id))


## A parry rings. A heavy one rings deeper, and a roll only leaves the rustle of his coat.
func _on_evaded(result: Hurtbox.Result, hit: HitData) -> void:
	if result != Hurtbox.Result.PARRIED:
		play(&"evade")
		return
	var enemy: Enemy = hit.source as Enemy
	play(&"parry_heavy" if hit.kind == HitData.Kind.HEAVY or enemy != null and enemy.data.is_boss else &"parry")


func _on_hurt(hit: HitData, _amount: float) -> void:
	play(EnemySounds.get_impact(hit))
	play(&"hurt")


## Every tier strikes a higher chord.
func _on_tier(tier: int) -> void:
	play(&"tier")
	if tier > 1:
		play(StringName("tier_up_%d" % mini(tier, 4)))


func _on_fired(weapon: RangedWeaponData, _muzzle: Vector2, _ends: PackedVector2Array) -> void:
	play(weapon.id)
	# The empty case reaches the ground a moment later. A shotgun throws it out only when it is pumped.
	var is_shotgun: bool = weapon.id == &"shotgun"
	get_tree().create_timer(0.86 if is_shotgun else 0.38, false).timeout.connect(func() -> void: AudioManager.play(&"shell_heavy" if is_shotgun else &"shell", 0.0, 0.12))


## What is heard depends on the weapon, how hard it struck, and what it struck.
func _on_hit(target: Hurtbox, hit: HitData, result: Hurtbox.Result) -> void:
	if result != Hurtbox.Result.HIT:
		return
	var at: Vector2 = target.global_position
	var enemy: Enemy = target.get_parent() as Enemy
	if enemy != null and enemy.cut != &"" and enemy.health.is_dead():
		AudioManager.play_at(StringName("sever_%s" % hit.weapon), at)
	if hit.is_execution:
		return
	if target.health.armour > 0.0:
		AudioManager.play_at(&"hit_armour", at)
		return
	if hit.is_fury:
		AudioManager.play_at(&"hit_fury", at)
	if hit.knocks_down or hit.launch > 0.0:
		AudioManager.play_at(&"impact", at)
	if hit.weapon == &"":
		return
	var is_heavy: bool = hit.kind == HitData.Kind.HEAVY
	AudioManager.play_at(StringName("hit_%s%s" % [hit.weapon, "_heavy" if is_heavy else ""]), at)

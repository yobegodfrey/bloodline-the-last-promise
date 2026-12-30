class_name CombatSounds
extends Node
## Plays the sounds of Mabullet's fighting and footsteps. Other scripts can add to it with play().

const STEP_DISTANCE: float = 150.0
## Rain lies on these.
const OPEN_GROUND: Array[String] = ["street", "market", "compound", "bridge"]

@export var player: Player

## What the floor of each place sounds like. Anything else is stone.
const SURFACES: Dictionary = {
	"deck": &"step_metal", "bunker": &"step_metal", "foundry": &"step_metal", "shaft": &"step_metal", "highway": &"step_wood", "pawnshop": &"step_wood",
	"penthouse": &"step_wood", "ring": &"step_soft", "casino": &"step_soft", "lounge": &"step_soft", "dock": &"step_wood", "roof": &"step_gravel", "yard": &"step_gravel", "rail": &"step_gravel", "old_town": &"step_gravel", "refinery": &"step_gravel", "factory": &"step_gravel",
	"lobby": &"step_tile", "corridor": &"step_tile", "records": &"step_tile", "vault": &"step_tile", "club_hall": &"step_wood",
}

var _walked: float = 0.0


func _ready() -> void:
	var combat: PlayerCombat = player.combat
	combat.swing_started.connect(func(attack: AttackData) -> void:
		play(StringName("swing_%s%s" % [combat.loadout.melee.id, "" if attack.kind == HitData.Kind.LIGHT else "_heavy"]))
		if attack.kind != HitData.Kind.LIGHT or randf() < 0.25:
			play(&"effort"))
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
	combat.evaded.connect(func(_r: Hurtbox.Result, _h: HitData) -> void: play(&"evade"))
	combat.bullet_dodged.connect(func(_at: Vector2, is_perfect: bool) -> void:
		play(&"bullet_by")
		if is_perfect:
			play(&"perfect"))
	combat.gun_empty.connect(play.bind(&"empty"))
	combat.reload_started.connect(play.bind(&"reload"))
	combat.health.damaged.connect(func(_h: HitData, _a: float) -> void: play(&"hurt"))
	combat.fury.became_ready.connect(play.bind(&"fury_ready"))
	combat.fury.activated.connect(play.bind(&"fury"))
	player.visual.landed.connect(func() -> void: AudioManager.play(&"land", -6.0))
	combat.fury.denied.connect(play.bind(&"denied"))


func _physics_process(delta: float) -> void:
	if player.is_airborne() or not player.state_machine.is_in(&"Ground"):
		return
	_walked += player.velocity.length() * delta
	if _walked >= STEP_DISTANCE:
		_walked = 0.0
		var block: SceneryBlock = SceneryBlock.find_at(get_tree(), player.global_position.x)
		AudioManager.play(get_step(block), -8.0, 0.15)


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


## Every tier strikes a higher chord.
func _on_tier(tier: int) -> void:
	play(&"tier")
	if tier > 1:
		play(StringName("tier_up_%d" % mini(tier, 4)))


func _on_fired(weapon: RangedWeaponData, _muzzle: Vector2, _ends: PackedVector2Array) -> void:
	play(weapon.id)
	# The empty case reaches the ground a moment later.
	get_tree().create_timer(0.38).timeout.connect(func() -> void: AudioManager.play(&"shell", -8.0, 0.12))


## What is heard depends on the weapon, how hard it struck, and what it struck.
func _on_hit(target: Hurtbox, hit: HitData, result: Hurtbox.Result) -> void:
	if result != Hurtbox.Result.HIT:
		return
	var enemy: Enemy = target.get_parent() as Enemy
	if enemy != null and enemy.cut != &"" and enemy.health.is_dead():
		play(StringName("sever_%s" % hit.weapon))
	if hit.is_execution:
		return
	if target.health.armour > 0.0:
		play(&"hit_armour")
		return
	if hit.is_fury:
		play(&"hit_fury")
	if hit.knocks_down or hit.launch > 0.0:
		play(&"impact")
	if hit.weapon == &"":
		return
	var is_heavy: bool = hit.kind == HitData.Kind.HEAVY
	play(StringName("hit_%s%s" % [hit.weapon, "_heavy" if is_heavy else ""]))

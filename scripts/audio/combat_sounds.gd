class_name CombatSounds
extends Node
## Plays the sounds of Mabullet's fighting and footsteps. Other scripts can add to it with play().

const STEP_DISTANCE: float = 150.0

@export var player: Player

## What the floor of each place sounds like. Anything else is stone.
const SURFACES: Dictionary = {
	"deck": &"step_metal", "bunker": &"step_metal", "foundry": &"step_metal", "shaft": &"step_metal", "highway": &"step_wood", "pawnshop": &"step_wood",
	"penthouse": &"step_wood", "ring": &"step_soft", "casino": &"step_soft", "lounge": &"step_soft", "dock": &"step_wood", "roof": &"step_soft",
}

var _walked: float = 0.0


func _ready() -> void:
	var combat: PlayerCombat = player.combat
	combat.swing_started.connect(func(attack: AttackData) -> void:
		play(&"swing_light" if attack.kind == HitData.Kind.LIGHT else &"swing_heavy")
		if attack.kind != HitData.Kind.LIGHT or randf() < 0.25:
			play(&"effort"))
	combat.hit_landed.connect(_on_hit)
	combat.gun.fired.connect(func(weapon: RangedWeaponData, _m: Vector2, _e: PackedVector2Array) -> void: play(weapon.id))
	combat.evaded.connect(func(_r: Hurtbox.Result, _h: HitData) -> void: play(&"evade"))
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
		var step: StringName = &"step" if block == null else SURFACES.get(block.get("theme"), &"step")
		AudioManager.play(step, -8.0, 0.15)


func play(sound: StringName) -> void:
	AudioManager.play(sound)


func _on_hit(_target: Hurtbox, hit: HitData, result: Hurtbox.Result) -> void:
	if result != Hurtbox.Result.HIT:
		return
	if hit.knocks_down:
		play(&"impact")
	if hit.is_fury:
		play(&"hit_fury")
	if hit.kind == HitData.Kind.RANGED:
		play(&"hit_shot")
	else:
		play(StringName("hit_%s" % player.combat.loadout.melee.id))

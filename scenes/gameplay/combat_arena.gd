extends PlayableStage
## Step 5 test arena: targets, pickups, barrels and debug tools. Not game content.

const RESPAWN_DELAY: float = 1.6

var _dead_time: float = 0.0
var _attacks_button: Button

@onready var feedback: ImpactFeedback = $ImpactFeedback
@onready var dummies: Array[Node] = [$Actors/Plain, $Actors/Armoured, $Actors/Sparring, $Actors/Boss]
@onready var _debug: CombatDebugDraw = $CombatDebugDraw
@onready var _start: Vector2 = player.position


func _ready() -> void:
	super()
	$Hud/Hint.position = SafeArea.get_rect(get_viewport()).position + Vector2(48, 250)
	for barrel: Node in [$Actors/BarrelA, $Actors/BarrelB]:
		barrel.exploded.connect(func(at: Vector2) -> void:
			feedback.explode(at)
			$Sounds.play(&"explosion"))
	# In the pause menu, so phones and controllers can use the tools as well.
	pause_menu.add_button("Debug: show hit volumes", toggle_volumes)
	pause_menu.add_button("Debug: fill Ghost Fury", func() -> void: player.combat.fury.add(GhostFury.MAXIMUM))
	pause_menu.add_button("Debug: refill health and ammunition", refill)
	_attacks_button = pause_menu.add_button("", func() -> void: set_attacks(not $Actors/Sparring.attacks_enabled))
	set_attacks(true)
	InputManager.device_changed.connect(func(_kind: InputManager.DeviceKind) -> void: _refresh_hint())
	_refresh_hint()


func _physics_process(delta: float) -> void:
	_dead_time = _dead_time + delta if player.combat.health.is_dead() else 0.0
	if _dead_time >= RESPAWN_DELAY:
		player.respawn(_start)


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F1:
		toggle_volumes()


func toggle_volumes() -> void:
	_debug.visible = not _debug.visible


func refill() -> void:
	player.combat.health.heal(player.combat.health.maximum)
	player.combat.loadout.refill()


func set_attacks(enabled: bool) -> void:
	$Actors/Sparring.attacks_enabled = enabled
	_attacks_button.text = "Debug: sparring dummy attacks: %s" % ("On" if enabled else "Off")


func _refresh_hint() -> void:
	if InputManager.device_kind == InputManager.DeviceKind.TOUCH:
		$Hud/Hint.text = "Drag from Shoot to aim. Debug tools are in the pause menu."
		return
	var parts: PackedStringArray = []
	for action: StringName in [
		&"attack_light", &"attack_heavy", &"shoot", &"aim", &"reload", &"parry", &"ghost_fury",
		&"switch_melee", &"switch_ranged", &"lock_on",
	]:
		parts.append("%s: %s" % [String(action).capitalize(), InputPrompts.for_action(action)])
	$Hud/Hint.text = "   ".join(parts)

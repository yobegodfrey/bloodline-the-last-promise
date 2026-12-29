class_name PlayerFuryState
extends PlayerState
## Ghost Fury. The gauge is spent on entry and Mabullet cannot be hurt until it ends.

const SAFE_AFTER: float = 0.4

var _elapsed: float = 0.0
var _attack: AttackData
var _opened: bool = false


func enter() -> void:
	_elapsed = 0.0
	_opened = false
	_attack = player.combat.loadout.melee.fury_attack
	player.combat.fury.activate()
	player.visual.play(&"fury", _attack.get_duration(), true)


func exit() -> void:
	player.combat.hitbox.close()
	player.combat.fury.finish()
	player.combat.make_safe(SAFE_AFTER)


func physics_update(delta: float) -> StringName:
	_elapsed += delta
	player.move_on_plane(Vector2.ZERO, 0.0, delta)
	var hitbox: Hitbox = player.combat.hitbox
	if not _opened and _elapsed >= _attack.startup:
		_opened = true
		player.combat.loadout.melee.open(hitbox, _attack)
		hitbox.is_fury = true
		player.combat.swing_started.emit(_attack)
	if hitbox.is_open:
		hitbox.tick(delta)
		if _elapsed >= _attack.startup + _attack.active:
			hitbox.close()
	return &"Ground" if _elapsed >= _attack.get_duration() else &""

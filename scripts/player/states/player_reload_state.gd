class_name PlayerReloadState
extends PlayerState
## Ammunition arrives only at the end, so cancelling a reload gains nothing.

const MOVE_SCALE: float = 0.6

var _elapsed: float = 0.0


func enter() -> void:
	_elapsed = 0.0
	# Standing still to load is the end of any string.
	player.combat.combo.reset(ComboCounter.STOPPED)
	player.visual.play(&"reload", player.combat.loadout.ranged.reload_time, true)
	player.combat.reload_started.emit()
	player.combat.left_open.emit()


func physics_update(delta: float) -> StringName:
	_elapsed += delta
	player.move_on_plane(player.input.get_move(), player.movement.walk_speed * MOVE_SCALE, delta)
	player.face_towards(player.input.get_move().x)
	if _elapsed >= player.combat.loadout.ranged.reload_time:
		player.combat.loadout.reload()
		return &"Ground"
	var next: StringName = check_evasion()
	if next != &"":
		return next
	next = player.combat.check_attacks()
	return next if next != &"Shoot" else &""

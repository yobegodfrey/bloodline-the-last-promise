class_name GhostFury
extends Node
## Mabullet's signature gauge. It can only be spent at exactly 100%.

signal changed(value: float)
signal became_ready
signal activated
## The player asked for it too early.
signal denied

const MAXIMUM: float = 100.0

@export var data: GhostFuryData

## However it is set, everybody who shows it hears of it.
var gauge: float = 0.0:
	set(value):
		if gauge == value:
			return
		gauge = value
		changed.emit(gauge)
var is_active: bool = false

var _time: float = 0.0
var _swing_id: int = 0
var _swing_targets: Array[Hurtbox] = []
## Instance id of a target -> time it last gave gauge.
var _last_gain: Dictionary = {}


func _physics_process(delta: float) -> void:
	_time += delta


func can_activate() -> bool:
	return gauge >= MAXIMUM and not is_active


func activate() -> bool:
	if not can_activate():
		denied.emit()
		return false
	is_active = true
	gauge = 0.0
	activated.emit()
	return true


func finish() -> void:
	is_active = false


## Ghost Fury never refills itself, so nothing is gained while it runs.
func add(amount: float) -> void:
	if is_active or amount <= 0.0 or gauge >= MAXIMUM:
		return
	gauge = minf(gauge + amount, MAXIMUM)
	if gauge >= MAXIMUM:
		became_ready.emit()


## Rewards a landed hit once per swing and target, within the limits in `data`.
func add_for_hit(target: Hurtbox, hit: HitData) -> void:
	if target.team != Hurtbox.Team.ENEMY:
		return
	if hit.swing_id != _swing_id:
		_swing_id = hit.swing_id
		_swing_targets.clear()
	var key: int = target.get_instance_id()
	var cooldown: float = data.boss_cooldown if target.is_boss else data.target_cooldown
	var cooled: bool = _time - _last_gain.get(key, -INF) >= cooldown
	if cooled and not target in _swing_targets and _swing_targets.size() < data.targets_per_swing:
		_swing_targets.append(target)
		_last_gain[key] = _time
		if target.is_boss:
			add(data.boss_hit)
		else:
			add(data.ranged_hit if hit.kind == HitData.Kind.RANGED else data.melee_hit)
	if target.health.is_dead():
		_last_gain.erase(key)
		add(data.takedown)

class_name Boss
extends Enemy
## Shared boss behaviour: an introduction, phases that cannot be skipped, and a defeat.
## What makes each boss different lives in its BossData.

signal introduced(boss: Boss)
signal phase_started(boss: Boss, phase: BossPhase)

const INTRO_TIME: float = 2.2
const PHASE_TIME: float = 1.6

var phase_index: int = 0


func _ready() -> void:
	super()
	_set_phase(0)
	change_state(State.SCRIPTED)
	_announce.call_deferred()


func get_phase() -> BossPhase:
	return data.phases[phase_index]


func get_moves() -> Array[EnemyMove]:
	return get_phase().moves


func get_speed_scale() -> float:
	return get_phase().speed_scale


func get_cooldown() -> float:
	return super() * get_phase().cooldown_scale


func _announce() -> void:
	introduced.emit(self)
	sounded.emit(&"roar")


func _update_state(delta: float) -> void:
	if state != State.SCRIPTED:
		super(delta)
		return
	face_player()
	if time >= (INTRO_TIME if phase_index == 0 else PHASE_TIME):
		change_state(State.ENGAGE)


func _on_damaged(hit: HitData, amount: float) -> void:
	super(hit, amount)
	if health.lower_limit > 0.0 and health.current <= health.lower_limit:
		attack.cancel()
		_set_phase(phase_index + 1)
		change_state(State.SCRIPTED)
		phase_started.emit(self, get_phase())
		sounded.emit(&"roar")


func _set_phase(index: int) -> void:
	phase_index = index
	var is_last: bool = index + 1 >= data.phases.size()
	health.lower_limit = 0.0 if is_last else data.phases[index + 1].starts_at * health.maximum

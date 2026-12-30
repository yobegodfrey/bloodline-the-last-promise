class_name MoveMemory
extends RefCounted
## What Mabullet has done lately. A move used again and again loses its bite, and clever enemies learn to expect it.

## Swings that are remembered, and how often one may be repeated among them.
const LENGTH: int = 14
const FRESH: int = 2
## Actions that are remembered for his habits.
const HABITS: int = 10
## A habit shows once this share of his actions is the same.
const HABIT_SHARE: float = 0.55

var _moves: Array[StringName] = []
var _last_swing: int = -1
var _is_stale: bool = false
var _actions: Array[StringName] = []


## True when this blow has been seen too often. Several targets of one swing count once.
func note(hit: HitData) -> bool:
	if hit.swing_id != _last_swing:
		_last_swing = hit.swing_id
		_is_stale = _moves.count(hit.move) >= FRESH
		_moves.append(hit.move)
		if _moves.size() > LENGTH:
			_moves.pop_front()
	return _is_stale


## Remembers a kind of action: &"light", &"heavy", &"air", &"shoot" or &"roll".
func note_action(kind: StringName) -> void:
	_actions.append(kind)
	if _actions.size() > HABITS:
		_actions.pop_front()


## From 0, no habit at all, to 1, always the same.
func get_habit(kind: StringName) -> float:
	if _actions.size() < HABITS / 2:
		return 0.0
	return clampf((_actions.count(kind) / float(_actions.size()) - HABIT_SHARE) / (1.0 - HABIT_SHARE), 0.0, 1.0)


func clear() -> void:
	_moves.clear()
	_actions.clear()
	_last_swing = -1

class_name ComboCounter
extends Node
## Counts hits that follow one another. The string ends when the time window closes, when Mabullet is hurt, when he
## swings at nothing twice in a row, or when he stops to do something else. A long string heats up in tiers,
## and each tier opens more moves.

signal changed(count: int)
signal tier_reached(tier: int)
## A round number of hits.
signal milestone_reached(count: int)
## `reason` is one of the constants below. Nothing is sent for a string of one hit.
signal ended(count: int, reason: StringName)
## Something special joined the string, such as a weapon switch.
signal tagged(label: String)
## The same move again and again. It hurts less now.
signal stale

const OUT_OF_TIME: StringName = &"time"
const HURT: StringName = &"hurt"
const MISSED: StringName = &"missed"
const STOPPED: StringName = &"stopped"
## Hits needed for each tier. 1 lengthens the light chain, 2 strengthens every ender, 3 and 4 do more of the same.
const TIERS: Array[int] = [8, 18, 32, 50]
const NAMES: Array[String] = ["", "BRUTAL", "SAVAGE", "UNSTOPPABLE", "LEGENDARY"]
const ENDER_BONUS: Array[float] = [1.0, 1.0, 1.25, 1.5, 1.6]
const MILESTONE: int = 25

## Seconds between two hits before the string ends.
@export var window: float = 2.4
## Every tier asks for a slightly quicker rhythm.
@export var window_per_tier: float = -0.12
## Swings at nothing that are forgiven, one after the other.
@export var misses_forgiven: int = 1
## Share of the window that is left after a forgiven miss.
@export var window_after_miss: float = 0.55

var count: int = 0
var best: int = 0

var _time_left: float = 0.0
var _misses: int = 0


func _physics_process(delta: float) -> void:
	if count > 0:
		_time_left -= delta
		if _time_left <= 0.0:
			reset(OUT_OF_TIME)


func add() -> void:
	var before: int = get_tier()
	count += 1
	best = maxi(best, count)
	_misses = 0
	_time_left = maxf(_time_left, get_rhythm())
	changed.emit(count)
	if get_tier() > before:
		tier_reached.emit(get_tier())
	elif count % MILESTONE == 0:
		milestone_reached.emit(count)


func get_rhythm() -> float:
	return window + window_per_tier * get_tier()


## How much of the window is left, from 0 to 1.
func get_time_share() -> float:
	return clampf(_time_left / get_rhythm(), 0.0, 1.0) if count > 0 else 0.0


## Keeps the string alive, for example during a finisher.
func hold(seconds: float) -> void:
	if count > 0:
		_time_left = maxf(_time_left, seconds)


## A swing that touched nobody. The first one only costs time.
func miss() -> void:
	if count == 0:
		return
	_misses += 1
	if _misses > misses_forgiven:
		reset(MISSED)
	else:
		_time_left = minf(_time_left, get_rhythm() * window_after_miss)


func tag(label: String) -> void:
	if count > 0:
		tagged.emit(label)


func get_tier() -> int:
	var tier: int = 0
	for needed: int in TIERS:
		if count >= needed:
			tier += 1
	return tier


func reset(reason: StringName = STOPPED) -> void:
	if count == 0:
		return
	var reached: int = count
	count = 0
	_misses = 0
	_time_left = 0.0
	if reached > 1:
		ended.emit(reached, reason)
	changed.emit(count)

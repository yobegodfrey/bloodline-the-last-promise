class_name Health
extends Node
## Hit points and optional armour.

signal changed(current: float, maximum: float)
signal damaged(hit: HitData, amount: float)
signal died(hit: HitData)
signal armour_broken

## Share of damage that gets through while armour holds.
const ARMOUR_LEAK: float = 0.35

@export var maximum: float = 100.0
@export var maximum_armour: float = 0.0

## Damage cannot push health below this. Bosses use it so no phase can be skipped.
var lower_limit: float = 0.0
var current: float
var armour: float
## The move of the last blow, for anyone who asks how it ended.
var last_move: StringName = &""


func _ready() -> void:
	refill()


func is_dead() -> bool:
	return current <= 0.0


## Applies a hit and returns the damage dealt.
func apply(hit: HitData, damage_scale: float = 1.0) -> float:
	if is_dead():
		return 0.0
	hit.health_before = current
	last_move = hit.move
	var amount: float = maxf(hit.damage * damage_scale, 0.0)
	if armour > 0.0:
		amount *= ARMOUR_LEAK
		armour = maxf(armour - hit.armour_damage, 0.0)
		if armour == 0.0:
			armour_broken.emit()
	amount = minf(amount, maxf(current - lower_limit, 0.0))
	current -= amount
	# Rounding must not leave a hair above the limit, or the next phase would wait for another blow.
	if is_equal_approx(current, lower_limit):
		current = lower_limit
	changed.emit(current, maximum)
	if is_dead():
		died.emit(hit)
	else:
		damaged.emit(hit, amount)
	return amount


func heal(amount: float) -> void:
	if is_dead():
		return
	current = clampf(current + amount, 0.0, maximum)
	changed.emit(current, maximum)


func refill() -> void:
	current = maximum
	armour = maximum_armour
	changed.emit(current, maximum)

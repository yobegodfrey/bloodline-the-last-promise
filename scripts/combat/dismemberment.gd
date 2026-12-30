class_name Dismemberment
extends RefCounted
## Decides whether a killing blow takes something off, and what. It depends on the weapon, the strength and direction of the
## move, how much was left of the enemy, how he stood, and what he wears. EnemyVisual and GoreLayer show the result.

## What each cut takes off, for FigureArt. The rest stays on the body.
const PARTS: Dictionary = {
	&"head": FigureArt.Part.HEAD,
	&"arm": FigureArt.Part.NEAR_ARM | FigureArt.Part.NEAR_HAND,
	&"forearm": FigureArt.Part.NEAR_HAND,
	&"leg": FigureArt.Part.NEAR_THIGH | FigureArt.Part.NEAR_SHIN,
	&"shin": FigureArt.Part.NEAR_SHIN,
	&"waist": FigureArt.WHOLE & ~FigureArt.LEGS,
}
## The joint each cut goes through, for FigureArt.get_joint().
const JOINTS: Dictionary = {&"head": &"neck", &"arm": &"shoulder", &"forearm": &"elbow", &"leg": &"thigh", &"shin": &"knee", &"waist": &"thigh"}
## Which way the edge travels in each move. Moves that push, stab or hit with the haft are missing, because they never cut.
const WAYS: Dictionary = {
	&"slash_a": &"down", &"slash_b": &"up", &"slash_up": &"up", &"overhead": &"down", &"spin": &"across", &"fury": &"across",
	&"k_cross": &"down", &"k_drag": &"across", &"k_flurry": &"across", &"k_iai": &"across", &"k_rise": &"up", &"k_low": &"low", &"k_back": &"across", &"k_air1": &"down",
	&"k_air2": &"up", &"k_air3": &"across", &"k_slam": &"down", &"finish_katana": &"across", &"k_sweep": &"across", &"k_moon": &"up", &"master_katana": &"down", &"s_katana": &"up",
	&"x_hew": &"down", &"x_back": &"across", &"x_wind": &"across", &"x_rise": &"up", &"x_low": &"low", &"x_split": &"down", &"x_air1": &"down", &"x_air2": &"across",
	&"x_slam": &"down", &"finish_axe": &"up", &"x_sweep": &"across", &"x_meteor": &"down", &"master_axe": &"down", &"s_axe": &"down",
}
## What may come off, by weapon and direction. The axe hacks through joints, the katana goes clean through anything.
const TARGETS: Dictionary = {
	&"axe": {&"down": [&"arm", &"head"], &"up": [&"arm", &"head"], &"across": [&"head", &"waist", &"arm"], &"low": [&"leg", &"shin"]},
	&"katana": {&"down": [&"forearm", &"arm", &"head"], &"up": [&"forearm", &"arm", &"head"], &"across": [&"waist", &"head"], &"low": [&"shin", &"leg"]},
}
## Chance of a cut when a heavy blow kills, when a light one does with strength to spare, and during Ghost Fury.
const CHANCES: Dictionary = {&"axe": [0.65, 0.2, 0.5], &"katana": [0.6, 0.3, 0.5]}
## A light blow has to be this many times stronger than what was left of him.
const LIGHT_SPARE: float = 1.5
const HEAVY_SPARE: float = 2.0
const SPARE_BONUS: float = 0.1
## People this large have thick bones.
const LARGE: float = 1.2
const LARGE_LOSS: float = 0.25
## One swing cuts no more people than this, however many it kills.
const MOST_PER_SWING: int = 2
## Difference in height from which head or legs are what the blade reaches.
const HEIGHT_GAP: float = 70.0

## Its own dice, so that looks never change what happens in a fight.
static var rng: RandomNumberGenerator = RandomNumberGenerator.new()
static var _last: StringName = &""


## The part this killing blow takes off, or empty.
static func choose(enemy: Enemy, hit: HitData) -> StringName:
	var chance: float = get_chance(enemy, hit)
	if chance <= 0.0 or rng.randf() >= chance:
		return &""
	var options: Array[StringName] = get_options(enemy, hit)
	# Not the same thing twice in a row, if there is a choice.
	if options.size() > 1:
		options.erase(_last)
	if options.is_empty():
		return &""
	_last = options[rng.randi() % options.size()]
	return _last


## From 0, never, to 1, always.
static func get_chance(enemy: Enemy, hit: HitData) -> float:
	if not SettingsManager.get_value(&"blood") or not SettingsManager.get_value(&"dismemberment"):
		return 0.0
	# Bosses belong to the story and fall in their own way.
	if enemy.data.is_boss or not CHANCES.has(hit.weapon) or not hit.source is Player or hit.order >= MOST_PER_SWING:
		return 0.0
	if hit.is_execution:
		return 1.0
	if not WAYS.has(hit.move):
		return 0.0
	var spare: float = hit.damage / maxf(hit.health_before, 1.0)
	var is_large: bool = enemy.data.size > LARGE
	var chances: Array = CHANCES[hit.weapon]
	if hit.is_fury:
		return chances[2] - (LARGE_LOSS if is_large else 0.0)
	if hit.kind != HitData.Kind.HEAVY:
		return chances[1] if spare >= LIGHT_SPARE and not is_large else 0.0
	return clampf(chances[0] + (SPARE_BONUS if spare >= HEAVY_SPARE else 0.0) - (LARGE_LOSS if is_large else 0.0), 0.0, 1.0)


static func get_options(enemy: Enemy, hit: HitData) -> Array[StringName]:
	var options: Array[StringName] = []
	if hit.is_execution:
		options.assign(FinisherLibrary.MOVES[hit.move].cuts)
		return options
	options.assign(TARGETS[hit.weapon][WAYS[hit.move]])
	var above: float = (hit.source as Player).height - enemy.height
	if enemy.is_down():
		options.assign([&"arm", &"leg", &"head"] if WAYS[hit.move] == &"down" else [&"shin", &"leg"])
	elif above > HEIGHT_GAP:
		options.assign([&"head", &"arm"])
	elif above < -HEIGHT_GAP:
		options.assign([&"shin", &"leg"])
	# Nobody of that size is cut in half, and only a heavy blow does it to anybody. Plates and shields cover what is behind them.
	if enemy.data.size > LARGE or hit.kind != HitData.Kind.HEAVY or enemy.health.maximum_armour > 0.0:
		options.erase(&"waist")
	if enemy.shield_left > 0.0:
		options.erase(&"arm")
		options.erase(&"forearm")
		options.erase(&"waist")
	return options


## The side a cut part falls to: with the blow. In a finisher that ends behind the victim it is the other side, so that
## nothing flies at Mabullet.
static func get_side(hit: HitData) -> float:
	var side: float = signf(hit.knockback.x) if hit.knockback.x != 0.0 else 1.0
	return -side if hit.is_execution and FinisherLibrary.MOVES[hit.move].player.back()[1] > 0.0 else side


## The direction in which a cut part leaves, for a blow toward `side`. Up is negative.
static func get_throw(hit: HitData, side: float) -> Vector2:
	match WAYS.get(hit.move, &"across"):
		&"down":
			return Vector2(0.75 * side, -0.35)
		&"up":
			return Vector2(0.4 * side, -1.0)
		&"low":
			return Vector2(0.8 * side, -0.4)
	return Vector2(0.85 * side, -0.6)


## The angle of the line the edge draws across the body, for a blow toward the right.
static func get_line(hit: HitData) -> float:
	match WAYS.get(hit.move, &"across"):
		&"down":
			return 0.7
		&"up":
			return -0.8
		&"low":
			return 0.12
	return -0.16

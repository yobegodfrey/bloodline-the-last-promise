class_name TouchLayout
extends RefCounted
## Where the touch controls go. Turns the player's own places and sizes into circles that fit any screen and never overlap.
##
## A changed control is stored as {"corner": Vector2, "at": Vector2, "size": float, "fade": float}. "corner" is (0, 0) for the
## top left and (1, 1) for the bottom right; "at" is the way from that corner at 100% size, so a control keeps its distance
## to the nearest corner on every screen shape.

const STICK: StringName = &"stick"
## The two buttons that can take the place of the stick.
const ARROWS: Array[StringName] = [&"move_left", &"move_right"]
const TOP: Vector2 = Vector2(1, 0)
const BOTTOM: Vector2 = Vector2(1, 1)
## Action -> label, corner, way from the corner, radius. The first ones keep their place when there is too little room.
const CONTROLS: Dictionary = {
	STICK: ["Stick", Vector2(0, 1), Vector2(240, -230), 130.0],
	&"move_left": ["Left", Vector2(0, 1), Vector2(142, -190), 98.0],
	&"move_right": ["Right", Vector2(0, 1), Vector2(380, -190), 98.0],
	&"jump": ["Jump", BOTTOM, Vector2(-130, -130), 80.0],
	&"attack_light": ["Light", BOTTOM, Vector2(-320, -120), 86.0],
	&"attack_heavy": ["Heavy", BOTTOM, Vector2(-475, -290), 78.0],
	&"shoot": ["Shoot", BOTTOM, Vector2(-300, -315), 78.0],
	&"dodge": ["Dodge", BOTTOM, Vector2(-130, -325), 74.0],
	&"ghost_fury": ["Fury", BOTTOM, Vector2(-505, -110), 72.0],
	&"parry": ["Guard", BOTTOM, Vector2(-300, -492), 66.0],
	&"interact": ["Interact", BOTTOM, Vector2(-130, -500), 68.0],
	&"pause": ["II", TOP, Vector2(-80, 80), 50.0],
	&"switch_ranged": ["Gun", TOP, Vector2(-220, 80), 50.0],
	&"switch_melee": ["Blade", TOP, Vector2(-360, 80), 50.0],
	&"reload": ["Load", TOP, Vector2(-500, 80), 50.0],
}
const SIZES: Vector2 = Vector2(0.7, 1.6)
const FADES: Vector2 = Vector2(0.2, 1.0)
## Smallest free space between two controls, and between a control and the edge of the usable screen, at 100% size.
const GAP: float = 16.0
const EDGE: float = 20.0
const SEARCH_STEP: float = 16.0
const SEARCH_WAYS: int = 24
const SHRINK: float = 0.93
const SMALLEST: float = 0.3


## The controls on the screen: everything, with either the stick or the two arrows.
static func get_actions(uses_arrows: bool) -> Array[StringName]:
	var result: Array[StringName] = []
	for action: StringName in CONTROLS:
		if not (action == STICK if uses_arrows else action in ARROWS):
			result.append(action)
	return result


## Returns {"fit": float, action: [centre, radius], ...}. When everything cannot fit, all of it shrinks together.
static func solve(custom: Dictionary, area: Rect2, fit: float, uses_arrows: bool = false) -> Dictionary:
	var actions: Array[StringName] = get_actions(uses_arrows)
	while true:
		var placed: Dictionary = {"fit": fit}
		for action: StringName in actions:
			var entry: Dictionary = get_entry(custom, action)
			var radius: float = CONTROLS[action][3] * entry.size * fit
			var point: Vector2 = find_free(placed, action, get_corner(area, entry.corner) + entry.at * fit, radius, area)
			if not point.is_finite():
				break
			placed[action] = [point, radius]
		if placed.size() > actions.size() or fit < SMALLEST:
			return placed
		fit *= SHRINK
	return {}


static func get_corner(area: Rect2, corner: Vector2) -> Vector2:
	return area.position + area.size * corner


## The player's own values for a control, or the original ones. A fade below zero follows the general setting.
static func get_entry(custom: Dictionary, action: StringName) -> Dictionary:
	var entry: Dictionary = {"corner": CONTROLS[action][1], "at": CONTROLS[action][2], "size": 1.0, "fade": -1.0}
	entry.merge(custom.get(action, {}), true)
	return entry


## Measures a place from the nearest corner.
static func place_entry(entry: Dictionary, point: Vector2, area: Rect2, fit: float) -> void:
	var middle: Vector2 = area.get_center()
	entry.corner = Vector2(float(point.x > middle.x), float(point.y > middle.y))
	entry.at = (point - get_corner(area, entry.corner)) / fit


static func is_clear(placed: Dictionary, action: StringName, point: Vector2, radius: float) -> bool:
	for other: Variant in placed:
		if other is StringName and other != action:
			if point.distance_to(placed[other][0]) < radius + placed[other][1] + GAP * placed.fit - 0.01:
				return false
	return true


## The nearest place where nothing is in the way, or an infinite one if there is none.
static func find_free(placed: Dictionary, action: StringName, point: Vector2, radius: float, area: Rect2) -> Vector2:
	var room: Rect2 = area.grow(-radius - EDGE * minf(placed.fit, 1.0))
	if room.size.x < 0.0 or room.size.y < 0.0:
		return Vector2.INF
	point = point.clamp(room.position, room.end)
	if is_clear(placed, action, point, radius):
		return point
	var distance: float = SEARCH_STEP
	while distance < area.size.length():
		for i: int in SEARCH_WAYS:
			var spot: Vector2 = point + Vector2.from_angle(TAU * i / SEARCH_WAYS) * distance
			if room.has_point(spot) and is_clear(placed, action, spot, radius):
				return spot
		distance += SEARCH_STEP
	return Vector2.INF


## Keeps what makes sense of a saved layout. Up to 0.12.0 a place was only a Vector2 from the original corner.
static func clean(raw: Variant) -> Dictionary:
	var result: Dictionary = {}
	if not raw is Dictionary:
		return result
	for key: Variant in raw:
		if not (key is String or key is StringName) or not CONTROLS.has(StringName(key)):
			continue
		var action: StringName = StringName(key)
		var value: Variant = raw[key]
		if value is Vector2:
			value = {"at": value}
		if not value is Dictionary:
			continue
		var entry: Dictionary = get_entry({}, action)
		var at: Variant = value.get("at")
		if at is Vector2 and at.is_finite():
			entry.at = at
			var corner: Variant = value.get("corner")
			if corner is Vector2 and corner.is_finite():
				entry.corner = corner.clamp(Vector2.ZERO, Vector2.ONE).round()
		var size: Variant = value.get("size")
		if (size is float or size is int) and is_finite(size):
			entry.size = clampf(size, SIZES.x, SIZES.y)
		var fade: Variant = value.get("fade")
		if (fade is float or fade is int) and is_finite(fade) and fade >= 0.0:
			entry.fade = clampf(fade, FADES.x, FADES.y)
		if entry != get_entry({}, action):
			result[action] = entry
	return result


static func get_label(action: StringName) -> String:
	return CONTROLS[action][0] if CONTROLS.has(action) else String(action).capitalize()

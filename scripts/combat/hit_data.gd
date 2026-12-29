class_name HitData
extends RefCounted
## One blow, as delivered to a Hurtbox.

enum Kind { LIGHT, HEAVY, RANGED, EXPLOSIVE }

var damage: float = 0.0
var stagger: float = 0.0
var armour_damage: float = 0.0
## Push along the fighting plane, in pixels per second.
var knockback: Vector2 = Vector2.ZERO
var kind: Kind = Kind.LIGHT
var knocks_down: bool = false
var can_parry: bool = false
var is_fury: bool = false
## Same number for everything one swing or trigger pull does.
var swing_id: int = 0
var source: Node2D

static var _last_swing_id: int = 0


static func next_swing_id() -> int:
	_last_swing_id += 1
	return _last_swing_id

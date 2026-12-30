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
var launch: float = 0.0
var slams: bool = false
var hits_downed: bool = false
## The last blow of a finisher. Nothing blocks it.
var is_execution: bool = false
## Which weapon struck, so wounds, sounds and falls can differ. Empty for everything else.
var weapon: StringName = &""
## Same number for everything one swing or trigger pull does.
var swing_id: int = 0
## How many others the same swing has hit before.
var order: int = 0
## Name of the move or gun, so that bosses recognise what they have just seen.
var move: StringName = &""
var source: Node2D
## Health of whoever took it, just before. Set by Health.
var health_before: float = 0.0

static var _last_swing_id: int = 0


static func next_swing_id() -> int:
	_last_swing_id += 1
	return _last_swing_id

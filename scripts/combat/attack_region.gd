class_name AttackRegion
extends RefCounted
## Where a blow lands. The hitbox and the warning on the ground both ask here, so what is drawn is what hurts.
##
## A blow of an enemy goes forward from the middle of his body. Whoever stands behind that line is safe, however close he
## is. Only blows that really go all round, the shock of a slam and a full spin, are marked `both_sides`.

## Half the width of the body that is looked for. Mabullet's.
const BODY: float = 36.0
## A blow this low can be jumped.
const JUMPABLE: float = 70.0


## The places in front of the attacker (x is negative behind him) where the middle of a body is hit, without his own movement.
static func get_span(attack: AttackData, reach: float, body: float = BODY) -> Vector2:
	return Vector2(-reach - body if attack.both_sides else 0.0, reach + body)


## How far he carries the blow forward while it can hit.
static func get_travel(move: EnemyMove) -> float:
	if move.kind == EnemyMove.Kind.CHARGE or move.kind == EnemyMove.Kind.MELEE:
		return move.attack.lunge * move.attack.active
	return 0.0


## The whole ground a coming blow will cover, seen from where he stands now: from x to y in front of him.
static func get_ground(move: EnemyMove) -> Vector2:
	var span: Vector2 = get_span(move.attack, move.reach)
	return Vector2(span.x, span.y + get_travel(move))


static func can_be_jumped(move: EnemyMove) -> bool:
	return move.attack.high <= JUMPABLE

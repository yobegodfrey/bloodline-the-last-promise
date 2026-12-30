class_name Blast
extends RefCounted
## Damages everything around a point, whoever set it off. Height counts as well as distance.


## `player_share` is the part of the damage that Mabullet takes. `label` is given when he set it off: then everyone hurt
## joins his string of hits under that name.
static func detonate(source: Node2D, radius: float, damage: float, player_share: float = 1.0, label: String = "") -> void:
	var swing_id: int = HitData.next_swing_id()
	for target: Hurtbox in source.get_tree().get_nodes_in_group(Hurtbox.GROUP):
		var offset: Vector2 = Vector2(target.global_position.x - source.global_position.x, target.elevation)
		var distance: float = offset.length()
		if distance > radius or target.get_parent() == source:
			continue
		var hit: HitData = HitData.new()
		hit.kind = HitData.Kind.EXPLOSIVE
		hit.damage = damage * remap(distance, 0.0, radius, 1.0, 0.5) * (player_share if target.team == Hurtbox.Team.PLAYER else 1.0)
		hit.stagger = 100.0
		hit.armour_damage = 60.0
		hit.knocks_down = true
		hit.knockback = Vector2(620.0 * (1.0 if offset.x >= 0.0 else -1.0), 0.0)
		hit.swing_id = swing_id
		hit.source = source
		hit.move = &"environment"
		if target.receive(hit) == Hurtbox.Result.HIT and label != "" and target.team == Hurtbox.Team.ENEMY:
			source.get_tree().call_group(&"player_combat", &"credit_environment", target, hit, label)

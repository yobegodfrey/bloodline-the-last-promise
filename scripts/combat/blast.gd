class_name Blast
extends RefCounted
## Damages everything around a point on the fighting plane, whoever set it off.


static func detonate(source: Node2D, radius: float, damage: float) -> void:
	var swing_id: int = HitData.next_swing_id()
	for target: Hurtbox in source.get_tree().get_nodes_in_group(Hurtbox.GROUP):
		var offset: Vector2 = target.global_position - source.global_position
		# Depth counts more than width, because the plane is seen at an angle.
		var distance: float = Vector2(offset.x, offset.y * 1.6).length()
		if distance > radius or target.get_parent() == source:
			continue
		var hit: HitData = HitData.new()
		hit.kind = HitData.Kind.EXPLOSIVE
		hit.damage = damage * remap(distance, 0.0, radius, 1.0, 0.5)
		hit.stagger = 100.0
		hit.armour_damage = 60.0
		hit.knocks_down = true
		hit.knockback = Vector2(620.0 * (1.0 if offset.x >= 0.0 else -1.0), 0.0)
		hit.swing_id = swing_id
		hit.source = source
		target.receive(hit)

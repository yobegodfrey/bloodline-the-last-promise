class_name StowedArt
extends RefCounted
## Weapons that are carried but not in the hand: an axe or a long gun slung across the back, a sword in its scabbard at the
## belt, knives and a pistol on the thigh. They hang from the same body as everything else, so they lean, run and roll with
## him. What is on his near side when he looks one way is on his far side when he looks the other: the scabbard hangs on the
## right hip, the holster on the left thigh.

enum Layer { HIDDEN, BEHIND, FRONT }

const LACQUER: Color = Color(0.13, 0.11, 0.16)
const GOLD: Color = Color(0.85, 0.68, 0.3)
const LEATHER: Color = Color(0.36, 0.23, 0.15)
## Slung over the shoulder: the angle, and where the grip is on the back.
const SLUNG: Dictionary = {
	&"axe": [-2.12, Vector2(16, -14)], &"rifle": [-2.06, Vector2(9, -26)], &"shotgun": [-2.06, Vector2(12, -24)], &"battle_rifle": [-2.06, Vector2(9, -26)],
}
## Hangs on the right hip.
const AT_BELT: Array[StringName] = [&"katana", &"scabbard"]
## Strapped to the left thigh.
const ON_THIGH: Array[StringName] = [&"pistol", &"knives"]


static func can_stow(id: StringName) -> bool:
	return SLUNG.has(id) or id in AT_BELT or id in ON_THIGH


## Whether it hangs on the side that is turned to us.
static func is_front(id: StringName) -> bool:
	if id in AT_BELT:
		return not FigureArt.faces_left
	return id in ON_THIGH and FigureArt.faces_left


## `torso` has the hip at its origin, `thigh` runs from the near hip to the knee along +x.
static func draw(canvas: InkBatch, id: StringName, torso: Transform2D, thigh: Transform2D, layer: Layer) -> void:
	if layer == Layer.HIDDEN:
		return
	if SLUNG.has(id):
		# The strap runs over the chest, so the weapon is seen to hang from something.
		canvas.draw_set_transform_matrix(torso)
		WeaponArt.draw(canvas, torso * Transform2D(SLUNG[id][0], SLUNG[id][1]), id)
	elif id in AT_BELT:
		# Behind him it hangs a little lower and further forward, so that hilt and tip show past the body.
		var at: Transform2D = Transform2D(PI - 0.86, Vector2(13, -1)) if layer == Layer.FRONT else Transform2D(PI - 0.8, Vector2(24, -5))
		_part(canvas, torso * at, [&"scabbard", id == &"katana"], func() -> void: _scabbard(canvas, id == &"katana"))
	else:
		var at: Transform2D = Transform2D(0.0, Vector2(12, 3 if layer == Layer.FRONT else -13))
		_part(canvas, thigh * at, [id], func() -> void: _holster(canvas, id))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _part(canvas: InkBatch, place: Transform2D, what: Array, painter: Callable) -> void:
	var key: int = hash([&"stowed", what, FigureArt.faces_left])
	if not canvas.reuse(key, place):
		canvas.stamp(key, place, painter)


## The mouth of the scabbard is at the origin and its tip along +x. The hilt sticks out the other way.
static func _scabbard(canvas: InkBatch, has_sword: bool) -> void:
	if has_sword:
		InkArt.box(canvas, Rect2(-46, -5, 40, 10), Color(0.6, 0.12, 0.14), 3.0)
		for i: int in 4:
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-42 + i * 9, -3), Vector2(-39 + i * 9, 0), Vector2(-42 + i * 9, 3), Vector2(-45 + i * 9, 0)]), WeaponArt.BONE)
		InkArt.box(canvas, Rect2(-50, -6, 5, 12), GOLD, 2.4)
		InkArt.box(canvas, Rect2(-7, -9, 6, 18), GOLD, 2.4)
	FigureArt.solid(canvas, PackedVector2Array([Vector2(0, -6), Vector2(58, -5), Vector2(112, 4), Vector2(116, 9), Vector2(108, 13), Vector2(56, 6), Vector2(0, 6)]), LACQUER, Vector2(0, 4), 3.0, 0.45)
	InkArt.box(canvas, Rect2(0, -7, 6, 14), GOLD, 2.2)
	InkArt.box(canvas, Rect2(22, -7, 7, 14), LEATHER, 2.2)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(103, 1), Vector2(113, 4), Vector2(116, 9), Vector2(108, 13), Vector2(101, 11)]), GOLD)


static func _holster(canvas: InkBatch, id: StringName) -> void:
	# Two straps round the leg.
	for x: float in [6.0, 24.0]:
		canvas.draw_line(Vector2(x, -13), Vector2(x, 15), InkArt.INK, 6.0)
		canvas.draw_line(Vector2(x, -12), Vector2(x, 14), LEATHER.darkened(0.25), 3.0)
	if id == &"pistol":
		FigureArt.solid(canvas, PackedVector2Array([Vector2(-17, -9), Vector2(-3, -5), Vector2(-3, 7), Vector2(-19, 3)]), GunArt.WALNUT, Vector2(0, 4), 2.6)
		FigureArt.solid(canvas, PackedVector2Array([Vector2(-5, -9), Vector2(30, -7), Vector2(33, 3), Vector2(28, 8), Vector2(-5, 9)]), LEATHER, Vector2(0, 5), 2.8)
		canvas.draw_circle(Vector2(2, 0), 2.4, GOLD)
		return
	for y: float in [-5.0, 5.0]:
		InkArt.box(canvas, Rect2(-19, y - 3.5, 17, 7), Color(0.2, 0.35, 0.3), 2.4)
		FigureArt.solid(canvas, PackedVector2Array([Vector2(-3, y - 5), Vector2(27, y - 4), Vector2(35, y + 1), Vector2(27, y + 4), Vector2(-3, y + 4.5)]), LEATHER, Vector2(0, 3), 2.4)

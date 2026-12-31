class_name MountedGun
extends Node2D
## A heavy gun on a tripod with one belt left in it. Whoever stands behind it holds a whole street, but cannot dodge there.

signal emptied

const BELT: int = 90
const INTERVAL: float = 0.085
const DAMAGE: float = 17.0
const STAGGER: float = 26.0
const RANGE: float = 1900.0
## End of the barrel, and the grip as seen from the middle of the tripod. They follow from WeaponGrip and the stance.
const BARREL: Vector2 = Vector2(146.0, -137.0)
const PIVOT: Vector2 = Vector2(70.0, -120.0)
## Bullets of this size go on through the first in line.
const PIERCES: int = 2
const SPREAD: float = 0.03

var ink: InkBatch = InkBatch.new()

var player: Player
var facing: int = 1
var rounds: int = BELT
var is_manned: bool = false

var _item: Interactable
var _flash: float = 0.0
var _trail: float = 0.0


func _ready() -> void:
	add_to_group(&"mounted_guns")
	position.y = Ledge.PLANE_Y - 1.0
	_item = Throwable.INTERACTABLE.instantiate()
	_item.verb = "Man the gun"
	_item.interacted.connect(_on_taken)
	add_child(_item)


func _process(delta: float) -> void:
	if _flash <= 0.0 and not is_manned:
		return
	_flash = maxf(_flash - delta * 18.0, 0.0)
	queue_redraw()


func _on_taken() -> void:
	if rounds <= 0 or not player.state_machine.current.name in [&"Ground", &"Land"]:
		return
	player.combat.mounted = self
	player.state_machine.change_to(&"Mount")


func set_manned(on: bool) -> void:
	is_manned = on
	_item.set_deferred(&"monitorable", not on and rounds > 0)
	queue_redraw()


## One round. The nearest people on the line are hit, up to PIERCES of them.
func fire() -> void:
	rounds -= 1
	_flash = 1.0
	AudioManager.play_at(&"mounted_gun", global_position)
	var from: float = global_position.x
	var aim: Vector2 = Vector2(facing, randf_range(-SPREAD, SPREAD))
	var reach: float = Ledge.trace(from, -BARREL.y, aim, RANGE)
	var found: Array[Hurtbox] = []
	for box: Hurtbox in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		var along: float = (box.global_position.x - from) * facing
		if box.is_hostile_to(Hurtbox.Team.PLAYER) and not box.health.is_dead() and along > 0.0 and along < reach and box.elevation <= -BARREL.y and box.elevation + box.body_height >= -BARREL.y - 60.0:
			found.append(box)
	found.sort_custom(func(a: Hurtbox, b: Hurtbox) -> bool: return absf(a.global_position.x - from) < absf(b.global_position.x - from))
	_trail = reach
	var swing: int = HitData.next_swing_id()
	for i: int in mini(found.size(), PIERCES):
		var hit: HitData = HitData.new()
		hit.kind = HitData.Kind.RANGED
		hit.damage = DAMAGE
		hit.stagger = STAGGER
		hit.armour_damage = 12.0
		hit.knockback = Vector2(120.0 * facing, 0.0)
		hit.weapon = &"rifle"
		hit.move = &"mounted"
		hit.swing_id = swing
		hit.source = player
		var result: Hurtbox.Result = found[i].receive(hit)
		player.combat.hit_landed.emit(found[i], hit, result)
		if i == PIERCES - 1:
			_trail = absf(found[i].global_position.x - from)
	if rounds <= 0:
		AudioManager.play_at(&"empty", global_position)
		emptied.emit()


## The gun is part of the picture of whoever holds it, so that his hands can close round it. Here it is only drawn while
## nobody does.
func _is_held() -> bool:
	return is_manned and player != null and player.visual.is_on_gun()


func _draw() -> void:
	ink.begin(self)
	var steel: Color = Color(0.3, 0.33, 0.38) if rounds > 0 else Color(0.22, 0.22, 0.25)
	for x: float in [-58.0, 4.0, 62.0]:
		ink.draw_line(Vector2(0, -104), Vector2(x, 0), InkArt.INK, 15.0)
		ink.draw_line(Vector2(0, -104), Vector2(x, 0), steel.lightened(0.15), 7.0)
	InkArt.box(ink, Rect2(-13, -122, 26, 22), steel, 5.0)
	ink.draw_set_transform_matrix(Transform2D(0.0, Vector2(facing, 1), 0.0, Vector2.ZERO))
	if not _is_held():
		WeaponArt.draw(ink, Transform2D(0.0, Vector2(facing, 1), 0.0, Vector2(PIVOT.x * -facing, PIVOT.y)), &"mounted")
		ink.draw_set_transform_matrix(Transform2D(0.0, Vector2(facing, 1), 0.0, Vector2.ZERO))
	# The belt box hangs on the tripod, and the belt climbs out of it.
	InkArt.box(ink, Rect2(2, -112, 42, 40), Color(0.36, 0.4, 0.26), 5.0)
	ink.draw_line(Vector2(6, -96), Vector2(40, -96), Color(0.24, 0.27, 0.17), 2.5)
	for k: int in mini(ceili(rounds / 15.0), 6):
		ink.draw_line(Vector2(6 + k * 6, -124), Vector2(6 + k * 6, -112), Color(0.92, 0.74, 0.32), 4.0)
	if _flash > 0.0:
		var size: float = snappedf(0.6 + 0.6 * _flash, 0.1)
		var tip: Vector2 = Vector2(BARREL.x + 6.0, BARREL.y)
		for layer: Array in [[1.18, InkArt.INK], [1.0, Color(1.0, 0.62, 0.2)], [0.6, Color(1.0, 0.96, 0.75)]]:
			ink.draw_set_transform_matrix(Transform2D(0.0, Vector2(facing, 1) * size * layer[0], 0.0, Vector2(tip.x * facing, tip.y)))
			ink.draw_colored_polygon(PackedVector2Array([Vector2(-6, 0), Vector2(14, -16), Vector2(26, -34), Vector2(34, -14), Vector2(78, 0), Vector2(34, 14), Vector2(26, 34), Vector2(14, 16)]), layer[1])
		ink.draw_set_transform_matrix(Transform2D(0.0, Vector2(facing, 1), 0.0, Vector2.ZERO))
		ink.draw_line(Vector2(tip.x + 60.0, tip.y), Vector2(maxf(_trail, 260.0), tip.y), Color(1.0, 0.92, 0.62, 0.75 * _flash), 6.0)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)
	if not is_manned and rounds > 0:
		ObjectArt.paint_mark(ink, Vector2(0, -190), 0.0)
	ink.flush()

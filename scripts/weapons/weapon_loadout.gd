class_name WeaponLoadout
extends Node
## The weapons Mabullet carries: one melee and one ranged active, with ammunition per gun.

signal melee_changed(weapon: MeleeWeaponData)
signal ranged_changed(weapon: RangedWeaponData)
signal ammo_changed(magazine: int, reserve: int)

@export var melee_weapons: Array[MeleeWeaponData] = []
@export var ranged_weapons: Array[RangedWeaponData] = []

var melee: MeleeWeaponData
var ranged: RangedWeaponData

var _magazines: Dictionary = {}
var _reserves: Dictionary = {}


func _ready() -> void:
	melee = melee_weapons[0]
	ranged = ranged_weapons[0]
	refill()


func cycle_melee() -> void:
	melee = melee_weapons[(melee_weapons.find(melee) + 1) % melee_weapons.size()]
	melee_changed.emit(melee)


func cycle_ranged() -> void:
	ranged = ranged_weapons[(ranged_weapons.find(ranged) + 1) % ranged_weapons.size()]
	ranged_changed.emit(ranged)
	_emit_ammo()


func get_magazine() -> int:
	return _magazines[ranged.id]


func get_reserve() -> int:
	return _reserves[ranged.id]


func take_round() -> bool:
	if get_magazine() <= 0:
		return false
	_magazines[ranged.id] -= 1
	_emit_ammo()
	return true


func can_reload() -> bool:
	return get_magazine() < ranged.magazine and get_reserve() > 0


func reload() -> void:
	var moved: int = mini(ranged.magazine - get_magazine(), get_reserve())
	_magazines[ranged.id] += moved
	_reserves[ranged.id] -= moved
	_emit_ammo()


## Adds a share of every gun's full reserve. Returns false if nothing was needed.
func add_ammo(share: float) -> bool:
	var added: bool = false
	for weapon: RangedWeaponData in ranged_weapons:
		if _reserves[weapon.id] < weapon.reserve:
			added = true
		_reserves[weapon.id] = mini(_reserves[weapon.id] + ceili(weapon.reserve * share), weapon.reserve)
	_emit_ammo()
	return added


func refill() -> void:
	for weapon: RangedWeaponData in ranged_weapons:
		_magazines[weapon.id] = weapon.magazine
		_reserves[weapon.id] = weapon.reserve
	_emit_ammo()


func _emit_ammo() -> void:
	ammo_changed.emit(get_magazine(), get_reserve())

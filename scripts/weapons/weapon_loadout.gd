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
## The unchanged weapon resources. The arrays above hold copies with mastery and upgrades applied.
var _melee_bases: Array[MeleeWeaponData] = []
var _ranged_bases: Array[RangedWeaponData] = []
var _reserves: Dictionary = {}


func _ready() -> void:
	_melee_bases = melee_weapons.duplicate()
	_ranged_bases = ranged_weapons.duplicate()
	_build()
	melee = melee_weapons[0]
	ranged = ranged_weapons[0]
	refill()


## Applies newly earned mastery or upgrades. The weapons in hand and their ammunition stay the same.
func rebuild() -> void:
	var melee_index: int = melee_weapons.find(melee)
	var ranged_index: int = ranged_weapons.find(ranged)
	_build()
	melee = melee_weapons[melee_index]
	ranged = ranged_weapons[ranged_index]
	melee_changed.emit(melee)
	ranged_changed.emit(ranged)
	_emit_ammo()


func _build() -> void:
	for i: int in _melee_bases.size():
		melee_weapons[i] = _improve(_melee_bases[i])
	for i: int in _ranged_bases.size():
		ranged_weapons[i] = _improve(_ranged_bases[i])


func _improve(weapon: Resource) -> Resource:
	return WeaponProgress.build(weapon, SaveManager.get_xp(weapon.id), SaveManager.get_upgrades(weapon.id))


## Puts a weapon in his hands.
func select(id: StringName) -> void:
	for weapon: MeleeWeaponData in melee_weapons:
		if weapon.id == id:
			melee = weapon
			melee_changed.emit(weapon)
	for weapon: RangedWeaponData in ranged_weapons:
		if weapon.id == id:
			ranged = weapon
			ranged_changed.emit(weapon)
			_emit_ammo()


func cycle_melee(step: int = 1) -> void:
	choose_melee(get_melee_index(step))


## Place of the blade that is `step` further in the row, which has no end.
func get_melee_index(step: int = 0) -> int:
	return posmod(melee_weapons.find(melee) + step, melee_weapons.size())


func choose_melee(index: int) -> void:
	melee = melee_weapons[index]
	melee_changed.emit(melee)


func cycle_ranged() -> void:
	if ranged_weapons.size() < 2:
		return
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


## Takes every round, also from the magazines.
func empty() -> void:
	for weapon: RangedWeaponData in ranged_weapons:
		_magazines[weapon.id] = 0
		_reserves[weapon.id] = 0
	_emit_ammo()


func refill() -> void:
	for weapon: RangedWeaponData in ranged_weapons:
		_magazines[weapon.id] = weapon.magazine
		_reserves[weapon.id] = weapon.reserve
	_emit_ammo()


## Everything that belongs in a save.
func to_data() -> Dictionary:
	var ammo: Dictionary = {}
	for id: StringName in _magazines:
		ammo[String(id)] = [_magazines[id], _reserves[id]]
	return {"melee": String(melee.id), "ranged": String(ranged.id), "ammo": ammo}


## Restores saved weapons. Unknown or damaged entries keep a full load.
func from_data(data: Dictionary) -> void:
	refill()
	for weapon: MeleeWeaponData in melee_weapons:
		if String(weapon.id) == str(data.get("melee")):
			melee = weapon
			melee_changed.emit(weapon)
	for weapon: RangedWeaponData in ranged_weapons:
		if String(weapon.id) == str(data.get("ranged")):
			ranged = weapon
			ranged_changed.emit(weapon)
		var saved: Variant = data.get("ammo", {}).get(String(weapon.id))
		if saved is Array and saved.size() == 2 and saved.all(func(v: Variant) -> bool: return v is float or v is int):
			_magazines[weapon.id] = clampi(int(saved[0]), 0, weapon.magazine)
			_reserves[weapon.id] = clampi(int(saved[1]), 0, weapon.reserve)
	_emit_ammo()


func _emit_ammo() -> void:
	ammo_changed.emit(get_magazine(), get_reserve())

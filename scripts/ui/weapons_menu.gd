class_name WeaponsMenu
extends MenuScreen
## Lists the six weapons. Choosing one opens its details, mastery and upgrades.

## Every weapon resource, in the order the switch buttons follow.
const WEAPONS: Array[Resource] = [
	preload("res://resources/weapons/katana.tres"), preload("res://resources/weapons/axe.tres"), preload("res://resources/weapons/knives.tres"),
	preload("res://resources/weapons/pistol.tres"), preload("res://resources/weapons/rifle.tres"), preload("res://resources/weapons/shotgun.tres"),
]

## The weapons in use when opened during play, or null in the main menu.
var loadout: WeaponLoadout

var _details: WeaponDetailsMenu = WeaponDetailsMenu.new()
var _parts: Label
var _buttons: Array[Button] = []


func _ready() -> void:
	super()
	_details.loadout = loadout
	add_submenu(_details)
	_details.closed.connect(_refresh)


func open() -> void:
	_refresh()
	super()


func _title() -> String:
	return "Weapons"


func _build() -> void:
	_parts = add_label()
	for weapon: Resource in WEAPONS:
		_buttons.append(add_button("", func() -> void: _details.show_weapon(weapon)))
	add_button("Back", close)


func _refresh() -> void:
	_parts.text = "Parts: %d" % int(SaveManager.data.parts)
	for i: int in WEAPONS.size():
		var weapon: Resource = WEAPONS[i]
		_buttons[i].text = "%s   |   Mastery %d of %d%s" % [
			weapon.display_name, WeaponProgress.get_stage(SaveManager.get_xp(weapon.id)), WeaponProgress.LAST_STAGE,
			"   |   Carried" if _details.is_carried(weapon) else "",
		]

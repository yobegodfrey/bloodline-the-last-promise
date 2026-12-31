class_name WeaponsMenu
extends MenuScreen
## Lists the seven weapons. Choosing one opens its details, mastery and upgrades.

## Every weapon resource, in the order the switch buttons follow.
const WEAPONS: Array[Resource] = [
	preload("res://resources/weapons/katana.tres"), preload("res://resources/weapons/axe.tres"), preload("res://resources/weapons/knives.tres"),
	preload("res://resources/weapons/fists.tres"),
	preload("res://resources/weapons/pistol.tres"), preload("res://resources/weapons/rifle.tres"), preload("res://resources/weapons/shotgun.tres"),
]

## The weapons in use when opened during play, or null in the main menu.
var loadout: WeaponLoadout

var _details: WeaponDetailsMenu = WeaponDetailsMenu.new()
var _parts: ComicCaption
var _buttons: Array[ComicButton] = []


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


func _get_scene() -> Dictionary:
	return get_scene(&"katana", "Which one\ntonight?")


## Mabullet with a weapon in his hand.
static func get_scene(weapon: StringName, words: String) -> Dictionary:
	return {
		"actor": &"mabullet", "bust": false, "size": 3.7, "at": Vector2(0.42, 0.98), "weapon": weapon, "bubble": words, "voice": &"voice_mabullet", "acts": [&"roll_neck", &"shift"],
		"top": Color(0.07, 0.16, 0.24), "bottom": Color(0.16, 0.5, 0.52), "skyline": ["#0f2f40", 0.45, "#ffd890"], "edge": Color(0.2, 0.62, 0.62), "pose": {"arm_f": 0.75, "elbow_f": 0.75, "weapon": -0.3},
	}


func _build() -> void:
	_parts = add_caption()
	var grid: GridContainer = add_grid(2)
	for weapon: Resource in WEAPONS:
		var card: ComicButton = add_card("", func() -> void: _details.show_weapon(weapon), CardArt.weapon(weapon.id, Color(0.24, 0.36, 0.5) if weapon is MeleeWeaponData else Color(0.5, 0.26, 0.24)), 216.0, grid)
		card.focus_entered.connect(func() -> void: backdrop.scene.weapon = weapon.id)
		_buttons.append(card)
	add_back()


func _refresh() -> void:
	_parts.text = "Parts: %d" % int(SaveManager.data.parts)
	for i: int in WEAPONS.size():
		var weapon: Resource = WEAPONS[i]
		_buttons[i].text = "%s   |   Mastery %d of %d%s" % [
			weapon.display_name, WeaponProgress.get_stage(SaveManager.get_xp(weapon.id)), WeaponProgress.LAST_STAGE,
			"   |   Carried" if _details.is_carried(weapon) else "",
		]

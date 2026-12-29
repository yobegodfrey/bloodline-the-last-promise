class_name WeaponDetailsMenu
extends MenuScreen
## One weapon: statistics, mastery rewards, upgrades, and carrying it.

var loadout: WeaponLoadout

var _weapon: Resource
var _heading: Label
var _picture: Control = Control.new()
var _rewards: Label
var _status: Label
var _carry: Button
var _upgrades: Array[Button] = []


func show_weapon(weapon: Resource) -> void:
	_weapon = weapon
	_status.text = ""
	_refresh()
	_last_focus = null
	open()


func is_carried(weapon: Resource) -> bool:
	if loadout != null:
		return weapon.id in [loadout.melee.id, loadout.ranged.id]
	return String(weapon.id) in [SaveManager.data.loadout.melee, SaveManager.data.loadout.ranged]


## The numbers shown as bars: name -> value from 0 to 100 or a little more.
static func get_scores(weapon: Resource) -> Dictionary:
	if weapon is MeleeWeaponData:
		return {"Damage": weapon.damage, "Speed": weapon.attack_speed, "Range": weapon.attack_range, "Stagger": weapon.stagger}
	return {"Damage": weapon.damage, "Fire rate": weapon.fire_rate, "Range": weapon.fire_range, "Magazine": float(weapon.magazine)}


func _title() -> String:
	return "Weapon"


func _build() -> void:
	_heading = add_label()
	_heading.modulate = ACCENT
	_picture.custom_minimum_size.y = 270.0
	_picture.draw.connect(_draw_picture)
	content.add_child(_picture)
	_carry = add_button("", _carry_weapon)
	for i: int in 3:
		_upgrades.append(add_button("", _buy.bind(i)))
	_status = add_label()
	_status.modulate = ACCENT
	_rewards = add_label()
	add_button("Back", close)


func _get_current() -> Resource:
	return WeaponProgress.build(_weapon, SaveManager.get_xp(_weapon.id), SaveManager.get_upgrades(_weapon.id))


func _refresh() -> void:
	var xp: int = SaveManager.get_xp(_weapon.id)
	var stage: int = WeaponProgress.get_stage(xp)
	var next: String = "complete" if stage == WeaponProgress.LAST_STAGE else "%d of %d to the next" % [xp, WeaponProgress.STAGE_XP[stage]]
	_heading.text = "%s     Mastery %d (%s)     Parts: %d" % [_weapon.display_name, stage, next, int(SaveManager.data.parts)]
	_carry.text = "Carried now" if is_carried(_weapon) else "Carry this weapon"
	var upgrades: Dictionary = WeaponProgress.get_upgrades(_weapon)
	for i: int in 3:
		var id: String = upgrades.keys()[i]
		var owned: bool = id in SaveManager.get_upgrades(_weapon.id)
		_upgrades[i].text = "%s:  %s   |   %s" % [upgrades[id][0], upgrades[id][1], "Fitted" if owned else "%d parts" % upgrades[id][2]]
	var lines: PackedStringArray = ["Mastery grows as you land hits with this weapon."]
	var rewards: Array[String] = WeaponProgress.get_rewards(_weapon)
	for i: int in rewards.size():
		lines.append("%s  %d.  %s" % ["[x]" if stage > i else "[  ]", i + 1, rewards[i]])
	_rewards.text = "\n".join(lines)
	_picture.queue_redraw()


func _carry_weapon() -> void:
	var slot: String = "melee" if _weapon is MeleeWeaponData else "ranged"
	SaveManager.data.loadout[slot] = String(_weapon.id)
	if loadout != null:
		loadout.select(_weapon.id)
	else:
		SaveManager.save()
	_status.text = "%s is ready." % _weapon.display_name
	_refresh()


func _buy(index: int) -> void:
	var id: String = WeaponProgress.get_upgrades(_weapon).keys()[index]
	if id in SaveManager.get_upgrades(_weapon.id):
		_status.text = "Already fitted."
	elif SaveManager.buy_upgrade(_weapon, id):
		_status.text = "%s fitted." % WeaponProgress.get_upgrades(_weapon)[id][0]
		if loadout != null:
			loadout.rebuild()
	else:
		_status.text = "Not enough parts. Enemies, bosses and new stars give parts."
		AudioManager.play(&"denied")
	_refresh()


func _draw_picture() -> void:
	if _weapon == null:
		return
	var current: Resource = _get_current()
	var ink: InkBatch = InkBatch.new()
	ink.begin(_picture)
	WeaponArt.draw(ink, Transform2D(-0.25, Vector2(2.4, 2.4), 0.0, Vector2(130, 170)), _weapon.id)
	ink.flush()
	var base: Dictionary = get_scores(_weapon)
	var now: Dictionary = get_scores(current)
	var y: float = 20.0
	for score: String in now:
		_picture.draw_string(ThemeDB.fallback_font, Vector2(470, y + 26), score, HORIZONTAL_ALIGNMENT_LEFT, -1, 28)
		_picture.draw_rect(Rect2(620, y, 330, 30), Color(0, 0, 0, 0.6))
		# What was earned is shown in gold after the original value.
		_picture.draw_rect(Rect2(620, y, 3.0 * minf(now[score], 110.0), 30), WeaponProgress.GOLD)
		_picture.draw_rect(Rect2(620, y, 3.0 * minf(base[score], 110.0), 30), Color(0.75, 0.25, 0.25))
		y += 58.0

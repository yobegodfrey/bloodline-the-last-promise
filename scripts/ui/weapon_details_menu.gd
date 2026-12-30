class_name WeaponDetailsMenu
extends MenuScreen
## One weapon: statistics, mastery rewards, upgrades, and carrying it.

var loadout: WeaponLoadout

var _weapon: Resource
var _heading: ComicCaption
var _picture: Control = Control.new()
var _rewards: ComicChecklist = ComicChecklist.new()
var _status: ComicCaption
var _carry: Button
var _upgrades: Array[Button] = []


func show_weapon(weapon: Resource) -> void:
	_weapon = weapon
	_status.text = ""
	_refresh()
	backdrop.scene.weapon = weapon.id
	title.words = weapon.display_name
	title.queue_redraw()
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


func _get_scene() -> Dictionary:
	return WeaponsMenu.get_scene(&"katana", "Let me look\nat it.")


func _build() -> void:
	_heading = add_caption()
	_picture.custom_minimum_size.y = 270.0
	_picture.draw.connect(_draw_picture)
	content.add_child(_picture)
	_carry = add_button("", _carry_weapon)
	for i: int in 3:
		_upgrades.append(add_button("", _buy.bind(i)))
	_status = add_caption()
	add_label("Mastery grows as you land hits with this weapon.")
	content.add_child(_rewards)
	add_button("Back", close)


func _get_current() -> Resource:
	return WeaponProgress.build(_weapon, SaveManager.get_xp(_weapon.id), SaveManager.get_upgrades(_weapon.id))


func _refresh() -> void:
	var xp: int = SaveManager.get_xp(_weapon.id)
	var stage: int = WeaponProgress.get_stage(xp)
	var next: String = "complete" if stage == WeaponProgress.LAST_STAGE else "%d of %d to the next" % [xp, WeaponProgress.STAGE_XP[stage]]
	_heading.text = "Mastery %d (%s)     Parts: %d" % [stage, next, int(SaveManager.data.parts)]
	_carry.text = "Carried now" if is_carried(_weapon) else "Carry this weapon"
	var upgrades: Dictionary = WeaponProgress.get_upgrades(_weapon)
	for i: int in 3:
		var id: String = upgrades.keys()[i]
		var owned: bool = id in SaveManager.get_upgrades(_weapon.id)
		_upgrades[i].text = "%s:  %s   |   %s" % [upgrades[id][0], upgrades[id][1], "Fitted" if owned else "%d parts" % upgrades[id][2]]
	var lines: Dictionary = {}
	var rewards: Array[String] = WeaponProgress.get_rewards(_weapon)
	for i: int in rewards.size():
		lines["%d.  %s" % [i + 1, rewards[i]]] = stage > i
	_rewards.show_items(lines)
	_status.visible = _status.text != ""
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
	var room: Vector2 = _picture.size
	var frame: Rect2 = Rect2(14, 12, room.x * 0.42, room.y - 30)
	ink.draw_rect(frame.grow(8.0), InkArt.INK)
	CardArt.weapon(_weapon.id, Color(0.2, 0.42, 0.46)).call(ink, Transform2D(0.0, frame.get_center()), Rect2(-frame.size * 0.5, frame.size), 0.0, 0.0)
	ink.draw_set_transform_matrix(Transform2D.IDENTITY)
	ink.draw_rect(frame, ComicButton.PAPER, false, 5.0)
	var base: Dictionary = get_scores(_weapon)
	var now: Dictionary = get_scores(current)
	var from: float = frame.end.x + 190.0
	var wide: float = room.x - from - 30.0
	var y: float = 24.0
	for score: String in now:
		InkLetters.draw(ink, score, Vector2(frame.end.x + 28.0, y + 2.0), 24.0, ComicButton.PAPER)
		ink.draw_rect(Rect2(from - 6, y - 6, wide + 12, 42), InkArt.INK)
		ink.draw_rect(Rect2(from, y, wide, 30), Color(0.3, 0.28, 0.38))
		# What was earned is shown in gold after the original value.
		ink.draw_rect(Rect2(from, y, wide * minf(now[score], 110.0) / 110.0, 30), WeaponProgress.GOLD)
		ink.draw_rect(Rect2(from, y, wide * minf(base[score], 110.0) / 110.0, 30), ComicButton.RED)
		for i: int in range(1, 11):
			ink.draw_line(Vector2(from + wide * i / 11.0 + 4, y), Vector2(from + wide * i / 11.0 - 4, y + 30), InkArt.INK, 4.0)
		y += 58.0
	ink.flush()

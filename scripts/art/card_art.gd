class_name CardArt
extends RefCounted
## Pictures for the cards of the menus. Each function returns a painter for ComicButton.art, which draws inside a box around the origin.


## A page out of a level: its sky, its roofs and the boss who waits there. Nobody is shown before the level is open.
static func level(data: Dictionary, is_open: Callable) -> Callable:
	var backdrop: Dictionary = SceneryStyle.get_data(data.id).get("backdrop", {})
	var sky: Array = backdrop.get("sky", ["#1a1430", "#6a3050"])
	var row: Array = backdrop.get("middle", ["city", "#3a1424", 200])
	var boss: StringName = _find_boss(data.boss)
	var number: String = str(int(String(data.id).trim_prefix("level_")))
	return func(ink: InkBatch, place: Transform2D, box: Rect2, heat: float, time: float) -> void:
		var top: Color = Color(sky[0]).lightened(0.12)
		var foot: Color = Color(sky[1]).lightened(0.18)
		ink.draw_set_transform_matrix(place)
		ink.draw_polygon(PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]), PackedColorArray([top, top, foot, foot]))
		var mark: int = ink.get_mark()
		_rays(ink, Vector2(box.end.x - box.size.y * 0.62, box.get_center().y), box.size.x, Color(1, 1, 1, 0.07 + 0.05 * heat), time * 0.2 * heat)
		MenuBackdrop._paint_city(ink, box, [Color(row[1]).lightened(0.04), 0.28, backdrop.get("light", "#ffd180")], String(data.id).hash() % 1000)
		if is_open.call():
			_head(ink, place, boss, Vector2(box.end.x - box.size.y * 0.62, box.position.y + box.size.y * (0.5 - 0.03 * heat)), box.size.y * (0.33 + 0.02 * heat), &"angry")
		ink.clip_since(mark, place, box)
		InkLetters.draw(ink, number, box.position + Vector2(16, 12), box.size.y * 0.42, ComicButton.PAPER, 7.0, Vector2(6, 7), ComicButton.RED, place)


static func head(id: StringName, mood: StringName, back: Color) -> Callable:
	return func(ink: InkBatch, place: Transform2D, box: Rect2, heat: float, time: float) -> void:
		ink.draw_set_transform_matrix(place)
		ink.draw_rect(box, back)
		var mark: int = ink.get_mark()
		_rays(ink, box.get_center(), box.size.length(), Color(1, 1, 1, 0.1), time * 0.3 * heat)
		_dots(ink, box, back)
		_head(ink, place, id, box.get_center() + Vector2(0, -box.size.y * 0.03 * heat), box.size.y * (0.3 + 0.02 * heat), mood)
		ink.clip_since(mark, place, box)


## A controller, a keyboard or a mouse on a coloured page.
static func device(icon: StringName, back: Color) -> Callable:
	return func(ink: InkBatch, place: Transform2D, box: Rect2, heat: float, time: float) -> void:
		ink.draw_set_transform_matrix(place)
		ink.draw_rect(box, back.lightened(0.12 * heat))
		_dots(ink, box, back)
		var large: float = minf(box.size.x * 0.32, box.size.y * 0.42) * (1.0 + 0.06 * heat)
		var at: Vector2 = box.get_center() + Vector2(0, sin(time * 5.0) * 3.0 * heat)
		MenuIcons.draw(ink, place * Transform2D(-0.08, Vector2.ONE * large, 0.0, at + Vector2(7, 9)), icon, Color(InkArt.INK, 0.8))
		MenuIcons.draw(ink, place * Transform2D(-0.08, Vector2.ONE * large, 0.0, at), icon, ComicButton.PAPER)


static func weapon(id: StringName, tint: Color) -> Callable:
	return func(ink: InkBatch, place: Transform2D, box: Rect2, heat: float, time: float) -> void:
		ink.draw_set_transform_matrix(place)
		ink.draw_rect(box, tint)
		var mark: int = ink.get_mark()
		_rays(ink, box.get_center(), box.size.length(), Color(1, 1, 1, 0.09 + 0.08 * heat), time * 0.3 * heat)
		_dots(ink, box, tint)
		# Each is as large as its box allows, with its middle in the middle.
		var turn: float = (-0.13 if box.size.x > box.size.y * 2.2 else -0.42) - 0.06 * heat
		WeaponArt.draw(ink, place * WeaponArt.fit(id, box.grow(-4.0), turn), id)
		ink.clip_since(mark, place, box)


## Boss names in the campaign leave out "The".
static func _find_boss(title: String) -> StringName:
	for id: StringName in Cast.NAMES:
		if String(Cast.NAMES[id]).trim_prefix("The ") == title.trim_prefix("The "):
			return id
	return &"thug"


static func _head(ink: InkBatch, place: Transform2D, id: StringName, at: Vector2, radius: float, mood: StringName) -> void:
	ComicArt._bust(ink, place, id, at, Vector2(-radius, radius), mood)
	ink.draw_set_transform_matrix(place)


static func _rays(ink: InkBatch, at: Vector2, reach: float, color: Color, turn: float) -> void:
	for i: int in 12:
		var from: float = TAU * i / 12.0 + turn
		SceneryLife._add_triangle(ink, at, at + Vector2.from_angle(from) * reach, at + Vector2.from_angle(from + 0.26) * reach, color)


static func _dots(ink: InkBatch, box: Rect2, back: Color) -> void:
	for row: int in 5:
		var y: float = box.end.y - 6.0 - row * 15.0
		var x: float = box.position.x + (row % 2) * 9.0
		while x < box.end.x:
			ink.draw_circle(Vector2(x, y), 6.5 - row * 1.1, Color(back.darkened(0.35), 0.6))
			x += 18.0

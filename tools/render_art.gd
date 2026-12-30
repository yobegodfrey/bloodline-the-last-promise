extends Node
## Renders the app icons, the loading picture and the model sheets from the game's own art. It needs a window:
## Godot --path . res://tools/render_art.tscn

const RED: Color = Color(0.74, 0.17, 0.17)
const DARK: Color = Color(0.09, 0.07, 0.13)
const MOODS: Array[StringName] = [&"neutral", &"determined", &"happy", &"laughing", &"tender", &"worried", &"sad", &"angry", &"shocked"]
const BOSSES: Array[StringName] = [
	&"street_enforcer", &"gang_lieutenant", &"warehouse_boss", &"butcher", &"rico", &"commander_hayes", &"razor", &"dockmaster", &"collector", &"blackout",
	&"victor_cross", &"don_alessandro",
]
const WEAPONS: Array[StringName] = [&"chain", &"hand_cannon", &"hook", &"cleaver", &"smg", &"baton", &"machete", &"hook", &"cane", &"baton", &"katana", &"cane"]

var ink: InkBatch = InkBatch.new()


func _ready() -> void:
	await _render("res://assets/ui/icon/icon.png", Vector2i(512, 512), false, func(size: Vector2) -> void:
		_icon_back(size)
		_icon_front(size, 1.0))
	await _render("res://assets/ui/icon/launcher.png", Vector2i(192, 192), false, func(size: Vector2) -> void:
		_icon_back(size)
		_icon_front(size, 1.0))
	await _render("res://assets/ui/icon/adaptive_background.png", Vector2i(432, 432), false, _icon_back)
	# Phones cut adaptive icons into a circle, so the picture stays inside the middle two thirds.
	await _render("res://assets/ui/icon/adaptive_foreground.png", Vector2i(432, 432), true, _icon_front.bind(0.7))
	await _render("res://assets/ui/icon/adaptive_monochrome.png", Vector2i(432, 432), true, _icon_mark)
	await _render("res://assets/ui/icon/loading.png", Vector2i(1200, 500), true, _loading)
	await _render("res://documentation/model_sheet_mabullet.png", Vector2i(2000, 1500), false, _sheet_mabullet)
	await _render("res://documentation/model_sheet_cast.png", Vector2i(2000, 1500), false, _sheet_cast)
	get_tree().quit()


func _render(path: String, size: Vector2i, transparent: bool, painter: Callable) -> void:
	var view: SubViewport = SubViewport.new()
	view.size = size
	view.transparent_bg = transparent
	view.msaa_2d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var canvas: Node2D = Node2D.new()
	canvas.draw.connect(func() -> void:
		ink.begin(canvas)
		painter.call(Vector2(size))
		ink.flush())
	view.add_child(canvas)
	add_child(view)
	for i: int in 3:
		await RenderingServer.frame_post_draw
	print(path.get_file(), " ", error_string(view.get_texture().get_image().save_png(path)))
	view.queue_free()


func _icon_back(size: Vector2) -> void:
	ink.draw_rect(Rect2(Vector2.ZERO, size), RED)
	for i: int in 18:
		var way: Vector2 = Vector2.from_angle(TAU * i / 18.0)
		var side: Vector2 = Vector2.from_angle(TAU * (i + 0.5) / 18.0)
		ink.draw_colored_polygon(PackedVector2Array([size * 0.5, size * 0.5 + way * size.x, size * 0.5 + side * size.x]), Color(0.55, 0.1, 0.14))


func _icon_front(size: Vector2, share: float) -> void:
	var unit: float = size.x * share
	var middle: Vector2 = size * 0.5
	WeaponArt.draw(ink, Transform2D(-0.92, Vector2.ONE * unit / 118.0, 0.0, middle + Vector2(-0.3, 0.36) * unit), &"katana")
	ComicArt._bust(ink, Transform2D.IDENTITY, &"mabullet", middle + Vector2(0.0, -0.06) * unit, Vector2.ONE * unit * 0.27, &"determined")


## One flat shape, which Android tints to match the phone's theme.
func _icon_mark(size: Vector2) -> void:
	var unit: float = size.x * 0.6
	ink.draw_set_transform(size * 0.5, 0.0, Vector2.ONE * unit / 2.4)
	ink.draw_colored_polygon(HeadArt.get_face(), Color.WHITE)
	ink.draw_line(Vector2(-0.95, -0.42), Vector2(0.9, -0.6), Color.WHITE, 0.42)
	for i: int in 4:
		ink.draw_line(Vector2(-0.8, -0.4), Vector2(-1.25 + i * 0.13, 0.45 + i * 0.16), Color.WHITE, 0.15)


func _loading(size: Vector2) -> void:
	InkLetters.draw_centred(ink, "BLOODLINE", Vector2(size.x * 0.5, 170), 190.0, Color(1.0, 0.8, 0.3), 14.0, Vector2(12, 14), ComicButton.RED)
	ink.draw_line(Vector2(70, 304), Vector2(1130, 286), Color(0.88, 0.14, 0.16), 12.0)
	InkLetters.draw_centred(ink, "THE LAST PROMISE", Vector2(size.x * 0.5, 390), 84.0, ComicButton.PAPER, 9.0, Vector2(7, 8), ComicButton.RED)


func _sheet_mabullet(size: Vector2) -> void:
	ink.draw_rect(Rect2(Vector2.ZERO, size), Color(0.86, 0.83, 0.77))
	InkArt.text(ink, Vector2(size.x * 0.5, 1486), "MABULLET", 48, RED, 12)
	var look: FigureLook = Cast.get_look(&"mabullet")
	var poses: Array = [
		["Unarmed", {"drop": 1.0, "arm_f": 0.08, "elbow_f": 0.2, "arm_b": -0.05, "elbow_b": 0.2, "leg_f": 0.1, "leg_b": -0.12}, &""],
		["Katana", {"arm_b": 0.43, "elbow_b": 1.35}, &"katana"], ["Axe", {"arm_f": 0.75, "elbow_f": 2.0, "weapon": -2.3}, &"axe"],
		["Knives", {"drop": 17.0, "lean": 0.22, "arm_f": 1.0, "elbow_f": 1.0, "arm_b": 1.25, "elbow_b": 0.9, "weapon": -0.2}, &"knives"],
		["Pistol", {"arm_f": 1.57, "elbow_f": 0.0, "weapon": 0.0, "arm_b": 1.1, "elbow_b": 0.7}, &"pistol"],
		["Rifle", {"arm_f": 1.25, "elbow_f": 0.35, "weapon": 0.0, "arm_b": 1.45, "elbow_b": 0.1, "lean": 0.12}, &"rifle"],
		["Shotgun", {"arm_f": 1.25, "elbow_f": 0.35, "weapon": 0.0, "arm_b": 1.45, "elbow_b": 0.1, "lean": 0.12}, &"shotgun"],
	]
	for i: int in poses.size():
		var at: Vector2 = Vector2(200 + (i % 4) * 500, 400 + int(i / 4.0) * 400) if i < 4 else Vector2(300 + (i - 4) * 640, 800)
		var pose: PackedFloat32Array = Pose.make(poses[i][1])
		if WeaponGrip.is_gun(poses[i][2]):
			GunPose.aim(pose, look.bulk, poses[i][2], 0.0, WeaponGrip.get_grip(poses[i][2]).line)
		if poses[i][2] != &"axe":
			WeaponGrip.attach(pose, look.bulk, poses[i][2])
		FigureArt.draw(ink, Transform2D(0.0, Vector2(1.45, 1.45), 0.0, at), look, pose, poses[i][2], 0.0, &"determined", &"knife" if poses[i][2] == &"knives" else &"")
		InkArt.text(ink, at + Vector2(0, 54), poses[i][0], 30, DARK, 0, 260.0)
	for i: int in 6:
		var stride: PackedFloat32Array = Pose.stride(i * PI / 3.0, 0.95, 0.3)
		FigureArt.draw(ink, Transform2D(0.0, Vector2(1.05, 1.05), 0.0, Vector2(180 + i * 320, 1100)), look, stride, &"katana")
	InkArt.text(ink, Vector2(1000, 1142), "Run", 30, DARK, 0)
	for i: int in MOODS.size():
		var at: Vector2 = Vector2(130 + i * 218, 1290)
		ink.draw_circle(at, 100.0, Color(0.95, 0.75, 0.4) if i % 2 == 0 else Color(0.6, 0.75, 0.8))
		FigureArt.draw_head(ink, Transform2D(0.0, Vector2(70, 70), 0.0, at + Vector2(0, 10)), look, MOODS[i])
		ink.draw_set_transform_matrix(Transform2D.IDENTITY)
		InkArt.text(ink, at + Vector2(0, 142), String(MOODS[i]).capitalize(), 28, DARK, 0, 210.0)


func _sheet_cast(size: Vector2) -> void:
	ink.draw_rect(Rect2(Vector2.ZERO, size), Color(0.86, 0.83, 0.77))
	var rows: Array = [
		[&"nia", &"dez", &"neighbour", &"witness", &"announcer", &"street_fighter", &"gunman", &"bruiser", &"assassin", &"elite_fighter"],
		[&"shield_bearer", &"rifleman", &"grenadier", &"heavy_gunner", &"duelist", &"mini_boss"] + BOSSES.slice(0, 4), BOSSES.slice(4),
	]
	for row: int in rows.size():
		for i: int in rows[row].size():
			var id: StringName = rows[row][i]
			var at: Vector2 = Vector2((i + 0.5) * size.x / rows[row].size(), 430 + row * 490)
			var scale_: float = 1.15 if id == &"nia" else 1.65
			var weapon: StringName = WEAPONS[BOSSES.find(id)] if id in BOSSES else &""
			FigureArt.draw(ink, Transform2D(0.0, Vector2(scale_, scale_), 0.0, at), Cast.get_look(id), Pose.make({"arm_f": 0.4, "elbow_f": 0.5, "weapon": 0.9}), weapon, 0.0, &"neutral")
			InkArt.text(ink, at + Vector2(0, 40), String(Cast.NAMES.get(id, String(id).capitalize())).trim_prefix("The "), 24, DARK, 0, 250.0)

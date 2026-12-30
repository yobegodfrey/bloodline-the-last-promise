extends LevelSuite
## Graphics profiles, reuse of drawings and effects, screen shapes, and limits on what a busy fight may cost.

const SHAPES: Dictionary = {
	"16:9": Vector2i(1920, 1080), "18:9": Vector2i(2160, 1080), "19.5:9": Vector2i(2340, 1080), "20:9": Vector2i(2400, 1080), "tablet 4:3": Vector2i(1440, 1080),
}


func run() -> void:
	SettingsManager.set_value(&"hit_stop", false)
	_test_profiles()
	_test_stamps()
	await _test_pool()
	await _test_screens()
	await _test_repeated_loading()
	await _test_districts()


func _test_profiles() -> void:
	var root: Window = get_tree().root
	SettingsManager.set_value(&"performance_mode", false)
	check(root.msaa_2d == Viewport.MSAA_2X, "Quality has smooth edges")
	SettingsManager.set_value(&"performance_mode", true)
	check(root.msaa_2d == Viewport.MSAA_DISABLED, "Performance does without")
	check(GraphicsManager.get_scale_mode(true, 1440) == Window.CONTENT_SCALE_MODE_VIEWPORT, "and draws fewer pixels on very sharp screens")
	check(GraphicsManager.get_scale_mode(true, 1080) == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS, "but changes nothing at 1080 lines")
	check(GraphicsManager.get_scale_mode(false, 1440) == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS, "Quality always uses every pixel")
	SettingsManager.set_value(&"performance_mode", false)
	check(GraphicsManager.is_weak(2 * 1024 * 1024 * 1024) and not GraphicsManager.is_weak(6 * 1024 * 1024 * 1024) and not GraphicsManager.is_weak(-1), "small phones start with Performance")
	check(GraphicsManager.get_limit(false, 60.0) == 0 and GraphicsManager.get_limit(false, -1.0) == 0, "a 60 Hz screen sets its own pace")
	check(GraphicsManager.get_limit(false, 120.0) == 60 and GraphicsManager.get_limit(true, 60.0) == 30, "faster screens and the battery saver are limited")
	check(not GraphicsManager._label.visible, "the frame rate is hidden at first")
	SettingsManager.set_value(&"show_fps", true)
	check(GraphicsManager._label.visible, "and can be shown")
	SettingsManager.set_value(&"show_fps", false)


## A stored drawing has exactly the shapes and colours of a fresh one.
func _test_stamps() -> void:
	var look: FigureLook = Cast.get_look(&"mabullet")
	var place: Transform2D = Transform2D(0.4, Vector2(1.3, 1.3), 0.0, Vector2(200, 300))
	var results: Array = []
	InkBatch._stamps.clear()
	for i: int in 2:
		var ink: InkBatch = InkBatch.new()
		FigureArt.draw(ink, place, look, Pose.make(), &"katana")
		results.append([ink._points, ink._colors])
	check(results[0][0].size() > 500 and results[0] == results[1], "a reused figure is identical, %d points" % results[0][0].size())
	var other: InkBatch = InkBatch.new()
	FigureArt.draw(other, place, look, Pose.make(), &"katana", 0.0, &"happy")
	check(other._points != results[0][0], "another mood is another drawing")
	other = InkBatch.new()
	FigureArt.draw(other, place, Cast.get_look(&"butcher"), Pose.make(), &"katana")
	check(other._colors != results[0][1], "and so is another person")


func _test_pool() -> void:
	var parent: Node2D = Node2D.new()
	add_child(parent)
	for i: int in 60:
		ImpactEffect.spawn(parent, Vector2.ZERO, ImpactEffect.Style.STAB, Color.WHITE, 30.0)
		ShotEffect.spawn(parent, Vector2.ZERO, PackedVector2Array([Vector2(300, 0)]), &"rifle")
		await frames(4)
	check(parent.get_child_count() < 24, "effects are used again, %d objects for 120 effects" % parent.get_child_count())
	parent.queue_free()
	await frames(2)
	parent = Node2D.new()
	add_child(parent)
	ImpactEffect.spawn(parent, Vector2.ZERO, ImpactEffect.Style.STAB, Color.WHITE, 30.0)
	check(parent.get_child_count() == 1, "effects of a scene that is gone are never used")
	parent.queue_free()
	await frames(2)


func _test_screens() -> void:
	var root: Window = get_tree().root
	var before: Vector2i = root.size
	level_id = "level_04"
	SaveManager.start_new(1)
	SaveManager.begin_level(level_id, 1)
	SaveManager.data.checkpoint = "round_one"
	await open_level()
	for i: int in 60:
		if level.dialogue.is_playing():
			level.dialogue._can_skip = true
			level.dialogue.skip()
		await frames(1)
	for shape: String in SHAPES:
		root.size = SHAPES[shape]
		await frames(3)
		var view: Rect2 = level.get_viewport().get_visible_rect()
		check(absf(view.size.aspect() - Vector2(SHAPES[shape]).aspect()) < 0.02, "%s: the picture fills the screen" % shape)
		level.touch.refresh()
		for button: TouchButton in level.touch.buttons:
			check(view.grow(1.0).encloses(Rect2(button.position - Vector2.ONE * button.radius, Vector2.ONE * button.radius * 2.0)), "%s: %s is on the screen" % [shape, button.action])
			check(TouchLayout.is_clear(level.touch.placed, button.action, button.home, button.radius), "%s: %s overlaps nothing" % [shape, button.action])
		var half: float = view.size.x * 0.5
		var camera: float = level.camera.global_position.x
		check(camera - half >= level._area.x - 1.0 and camera + half <= level._area.y + 1.0, "%s: the camera shows only the stage" % shape)
	root.size = before
	await close_level()


## Opening levels again and again must not leave anything behind.
func _test_repeated_loading() -> void:
	SaveManager.start_new(1)
	var counts: Array[int] = []
	for i: int in 6:
		level_id = "level_%02d" % (2 + i % 2)
		SaveManager.begin_level(level_id, 1)
		await open_level()
		await frames(5)
		await close_level()
		await frames(5)
		if i >= 2:
			counts.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	check(counts.max() - counts.min() <= 2, "no nodes are left behind, %s" % [counts])
	check(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) <= 2, "and none are orphaned, %d" % Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


## Going through the districts of a level leaves nothing behind, however many there are, and none takes long to build.
func _test_districts() -> void:
	SaveManager.start_new(1)
	SaveManager.begin_level("level_05", 1)
	var level: Level = (load("res://scenes/levels/level_05.tscn") as PackedScene).instantiate()
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(level)
	await frames(3)
	var counts: Array[int] = []
	var slowest: float = 0.0
	for round_: int in 2:
		for district: Dictionary in level.stage.districts:
			var start: int = Time.get_ticks_usec()
			level.stage._enter(district, StageScript.BASE)
			slowest = maxf(slowest, (Time.get_ticks_usec() - start) / 1000.0)
			await frames(2)
			level.stage.leave()
			await frames(2)
		counts.append(level.find_children("*", "", true, false).size())
	check(counts[0] == counts[1], "districts leave nothing behind, %s" % [counts])
	check(slowest < 120.0, "the slowest one is built in %.0f ms, behind the curtain" % slowest)
	level.queue_free()
	get_tree().paused = false
	await frames(3)

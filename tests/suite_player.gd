extends TestSuite
## Movement, states, collision, chords and camera in the real test stage.

var stage: Node
var player: Player


func run() -> void:
	stage = (load("res://scenes/gameplay/movement_test.tscn") as PackedScene).instantiate()
	add_child(stage)
	# The stage must obey pausing even though this suite does not.
	stage.process_mode = Node.PROCESS_MODE_PAUSABLE
	player = stage.player
	await frames(2)
	await _test_ground_movement()
	await _test_pad_running()
	await _test_jump()
	await _test_dodge()
	await _test_chords_and_triggers()
	await _test_interaction()
	await _test_collision_and_camera()


func _reset(at: Vector2 = Vector2(500, 820)) -> void:
	player.position = at
	player.velocity = Vector2.ZERO
	player.input.clear()
	await frames(20)


func _test_ground_movement() -> void:
	await _reset()
	check(player.visual.animation == &"idle", "starts idle")
	send_key(KEY_D, true)
	await frames(30)
	var walk_speed: float = player.velocity.x
	check(is_equal_approx(walk_speed, player.movement.walk_speed), "reaches walking speed")
	check(player.visual.animation == &"walk" and player.facing == 1, "walks facing right")
	send_key(KEY_SHIFT, true)
	await frames(15)
	check(is_equal_approx(player.velocity.x, player.movement.run_speed), "shift runs")
	check(player.visual.animation == &"run", "run animation")
	send_key(KEY_SHIFT, false)
	send_key(KEY_D, false)
	await frames(15)
	check(player.velocity.is_zero_approx(), "stops when released")
	var depth: float = player.position.y
	send_key(KEY_W, true)
	await frames(15)
	send_key(KEY_W, false)
	check(player.position.y < depth, "up moves deeper into the scene")
	check(player.facing == 1, "depth movement keeps the facing")
	send_key(KEY_A, true)
	await frames(10)
	send_key(KEY_A, false)
	check(player.facing == -1, "turns left")


func _test_pad_running() -> void:
	await _reset()
	send_axis(JOY_AXIS_LEFT_X, 1.0)
	await tap_button(JOY_BUTTON_LEFT_STICK)
	await frames(20)
	check(player.visual.animation == &"run", "one L3 click keeps running")
	send_axis(JOY_AXIS_LEFT_X, 0.0)
	await frames(20)
	send_axis(JOY_AXIS_LEFT_X, 0.6)
	await frames(20)
	check(player.visual.animation == &"walk", "releasing the stick ends the run")
	check(player.velocity.x < player.movement.walk_speed, "a half-pushed stick walks slower")
	send_axis(JOY_AXIS_LEFT_X, 0.0)


func _test_jump() -> void:
	await _reset()
	var ground: Vector2 = player.position
	await tap_button(JOY_BUTTON_A)
	var peak: float = 0.0
	var ticks: int = 0
	while player.state_machine.current.name == &"Jump" and ticks < 120:
		peak = maxf(peak, player.height)
		ticks += 1
		await frames(1)
	check(peak > 150.0 and peak < 220.0, "jump peak is about 190 px, was %d" % peak)
	check(ticks < 120 and player.height == 0.0, "lands on the ground")
	check(player.position.is_equal_approx(ground), "jumping does not change ground position")
	await frames(15)
	check(player.state_machine.current.name == &"Ground", "recovers after landing")

	await tap_key(KEY_SPACE)
	while player.vertical_speed > 0.0 or player.height > 60.0:
		await frames(1)
	await tap_key(KEY_SPACE)
	await frames(6)
	check(player.state_machine.current.name == &"Jump", "a jump pressed just before landing is kept")
	await frames(70)


func _test_dodge() -> void:
	await _reset(Vector2(1000, 850))
	player.facing = 1
	var start: float = player.position.x
	send_button(JOY_BUTTON_B, true)
	await frames(6)
	check(player.state_machine.current.name == &"Dodge", "B dodges")
	check(player.is_invulnerable, "the dodge has a safe window")
	send_button(JOY_BUTTON_B, false)
	await frames(17)
	check(player.state_machine.current.name == &"Ground", "the dodge ends")
	check(not player.is_invulnerable, "invulnerability ends")
	check(player.position.x - start > 200.0, "the dodge covers distance")
	await tap_button(JOY_BUTTON_B)
	check(player.state_machine.current.name == &"Ground", "cooldown stops dodge spam")
	await frames(40)
	check(player.state_machine.current.name == &"Ground", "an expired press is not used later")


func _test_chords_and_triggers() -> void:
	await _reset(Vector2(2500, 850))
	var seen: Array[StringName] = []
	player.input.action_pressed.connect(func(action: StringName) -> void: seen.append(action))
	await tap_button(JOY_BUTTON_Y)
	send_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await frames(2)
	await tap_button(JOY_BUTTON_Y)
	await tap_button(JOY_BUTTON_X)
	await tap_button(JOY_BUTTON_B)
	send_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await frames(2)
	check(seen == [&"attack_heavy", &"ghost_fury", &"reload", &"parry"], "aim chords, got %s" % [seen])
	check(player.state_machine.current.name == &"Ground", "the parry chord does not dodge")
	seen.clear()
	for value: float in [0.4, 0.7, 1.0, 0.5, 0.0, 0.9, 0.0]:
		send_axis(JOY_AXIS_TRIGGER_RIGHT, value)
		await frames(1)
	check(seen == [&"shoot", &"shoot"], "a trigger pull counts once, got %s" % [seen])


func _test_interaction() -> void:
	await _reset(Vector2(950, 720))
	var used: Array[bool] = []
	var sign_post: Interactable = stage.get_node("Actors/Sign")
	sign_post.interacted.connect(func() -> void: used.append(true))
	check(sign_post.get_node("Prompt").visible, "the prompt appears nearby")
	await tap_button(JOY_BUTTON_X)
	check(used.size() == 1, "light attack interacts on a pad")
	await tap_key(KEY_E)
	check(used.size() == 2, "E interacts on a keyboard")
	await tap_key(KEY_J)
	check(used.size() == 2, "J still attacks on a keyboard")
	await _reset(Vector2(2500, 850))
	check(not sign_post.get_node("Prompt").visible, "the prompt hides when far away")


func _test_collision_and_camera() -> void:
	var camera: GameCamera = stage.get_node("GameCamera")
	await _reset(Vector2(1450, 760))
	send_key(KEY_D, true)
	await frames(60)
	check(player.position.x < 1610.0, "a crate blocks the way")
	send_key(KEY_D, false)
	await _reset(Vector2(60, 660))
	send_key(KEY_A, true)
	send_key(KEY_W, true)
	await frames(60)
	check(player.position.x >= 30.0 and player.position.y >= 640.0, "walls hold at the far corner")
	var half: float = get_viewport().get_visible_rect().size.x * 0.5
	check(camera.position.x >= half - 0.5, "the camera stops at the left edge")
	send_key(KEY_A, false)
	send_key(KEY_W, false)
	await _reset(Vector2(5300, 1000))
	send_key(KEY_D, true)
	send_key(KEY_S, true)
	await frames(60)
	send_key(KEY_D, false)
	send_key(KEY_S, false)
	check(player.position.x <= 5400.0 and player.position.y <= 1030.0, "walls hold at the near corner")
	check(camera.position.x <= 5400.0 - half + 0.5, "the camera stops at the right edge")

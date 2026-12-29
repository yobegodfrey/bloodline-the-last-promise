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
	var place: Vector2 = player.position
	for key: Key in [KEY_W, KEY_S]:
		send_key(key, true)
		await frames(15)
		send_key(key, false)
	check(player.position == place and place.y == Ledge.PLANE_Y, "up and down never leave the line")
	check(player.facing == 1, "and keep the facing")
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
	check(is_equal_approx(player.position.x, ground.x), "jumping does not change ground position")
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
	check(player.state_machine.current.name != &"Dodge", "the parry chord does not dodge")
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
	await _test_ledges()
	await _reset(Vector2(60, 860))
	send_key(KEY_A, true)
	await frames(60)
	check(player.position.x >= 30.0, "the wall holds at the left end")
	var half: float = get_viewport().get_visible_rect().size.x * 0.5
	check(camera.position.x >= half - 0.5, "the camera stops at the left edge")
	send_key(KEY_A, false)
	await _reset(Vector2(5300, 860))
	send_key(KEY_D, true)
	await frames(60)
	send_key(KEY_D, false)
	check(player.position.x <= 5400.0, "and at the right end")
	check(camera.position.x <= 5400.0 - half + 0.5, "the camera stops at the right edge")


## Climbing, jumping up, walking off, dropping through, and never getting stuck.
func _test_ledges() -> void:
	# CrateA: 130 high, from 1610 to 1790.
	await _reset(Vector2(1500, 860))
	send_key(KEY_D, true)
	var climbed: bool = false
	for i: int in 60:
		climbed = climbed or player.state_machine.current.name == &"Climb"
		if player.floor_height == 130.0:
			break
		await frames(1)
	check(climbed and player.height == 130.0, "walking against a crate climbs it")
	check(player.state_machine.current.name == &"Ground", "and he stands on top")
	await frames(60)
	send_key(KEY_D, false)
	check(player.position.x > 1800.0 and player.height == 0.0, "walking on drops off the far side")
	await _reset(Vector2(1500, 860))
	send_key(KEY_D, true)
	await frames(6)
	send_key(KEY_D, false)
	await frames(30)
	check(player.height == 0.0 or player.height == 130.0, "letting go never leaves him hanging")
	# Scaffold: thin, 168 high, from 2270 to 2730.
	await _reset(Vector2(2500, 860))
	await tap_key(KEY_SPACE)
	await frames(50)
	check(player.height == 168.0, "a jump lands on a thin platform from below, height %.0f" % player.height)
	send_key(KEY_S, true)
	await frames(10)
	check(player.height == 168.0, "down alone keeps him there")
	await tap_key(KEY_SPACE)
	send_key(KEY_S, false)
	await frames(40)
	check(player.height == 0.0, "down and jump drops through")
	# A crate cannot be dropped through.
	player.respawn(Vector2(1700, 860))
	player.height = 130.0
	await frames(3)
	check(not player.drop_down() and player.height == 130.0, "solid things hold")
	# Step (130) and then CrateB (250).
	await _reset(Vector2(2950, 860))
	send_key(KEY_D, true)
	await frames(80)
	check(player.floor_height >= 250.0 or player.position.x > 3420.0, "one step leads to the next, height %.0f at %.0f" % [player.height, player.position.x])
	send_key(KEY_D, false)
	# From the tall side a jump is needed first.
	await _reset(Vector2(3500, 860))
	send_key(KEY_A, true)
	await frames(30)
	check(player.height == 0.0 and player.position.x > 3400.0, "too high to climb from the ground")
	await tap_key(KEY_SPACE)
	await frames(50)
	check(player.floor_height >= 250.0 or player.position.x < 3200.0, "but not after a jump")
	send_key(KEY_A, false)
	# Put inside something solid, he is set down beside it.
	player.respawn(Vector2(3300, 860))
	await frames(3)
	check(Ledge.find_wall(player.position.x, player.height) == null, "he never stays inside something solid")
	await frames(20)

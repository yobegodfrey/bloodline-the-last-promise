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
	await _test_no_walk()
	await _test_jump()
	await _test_dodge()
	await _test_roll()
	await _test_roll_into_walls()
	await _test_roll_follow_ups()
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
	check(is_equal_approx(player.velocity.x, player.movement.run_speed), "a direction alone runs")
	check(player.visual.animation == &"run" and player.facing == 1, "and he looks like it, facing right")
	await _test_steps()
	player.position.x = 500.0
	send_key(KEY_SHIFT, true)
	await frames(15)
	check(is_equal_approx(player.velocity.x, player.movement.run_speed), "shift changes nothing")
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
	for push: float in [1.0, 0.7, 0.5]:
		send_axis(JOY_AXIS_LEFT_X, push)
		await tap_button(JOY_BUTTON_LEFT_STICK)
		await frames(20)
		check(player.visual.animation == &"run" and is_equal_approx(player.velocity.x, player.movement.run_speed), "a stick pushed %.1f runs at full speed" % push)
	send_axis(JOY_AXIS_LEFT_X, 0.0)
	await frames(20)
	check(player.visual.animation == &"idle" and player.velocity.is_zero_approx(), "and he stands when it is let go")
	# Up and down on a stick are never quite straight.
	send_axis(JOY_AXIS_LEFT_Y, 1.0)
	send_axis(JOY_AXIS_LEFT_X, 0.35)
	await frames(10)
	check(player.velocity.is_zero_approx(), "a stick held down for a low attack does not carry him off")
	send_axis(JOY_AXIS_LEFT_X, 0.0)
	send_axis(JOY_AXIS_LEFT_Y, 0.0)
	await frames(4)


## No action, no animation and no speed of a walk is left, whatever he does between two runs.
func _test_no_walk() -> void:
	check(not InputMap.has_action(&"sprint") and not InputMap.has_action(&"walk"), "there is no run or walk button")
	check(not &"walk_speed" in player.movement, "and no walking speed")
	var seen: Dictionary = {}
	var running: int = 0
	for step: Array in [[KEY_D, 20], [KEY_SPACE, 60], [KEY_J, 40], [KEY_L, 50], [KEY_K, 60], [KEY_A, 20], [KEY_D, 20], [KEY_F, 40]]:
		send_key(step[0], true)
		for i: int in step[1]:
			await frames(1)
			seen[player.visual.animation] = true
			running = running + 1 if player.state_machine.is_in(&"Ground") and player.wall == null and player.input.get_run() != Vector2.ZERO else 0
			if running > 14:
				check(is_equal_approx(absf(player.velocity.x), player.movement.run_speed), "after %s he runs at full speed" % OS.get_keycode_string(step[0]))
		if step[0] != KEY_D:
			send_key(step[0], false)
	send_key(KEY_D, false)
	await frames(30)
	check(seen.has(&"run") and not seen.has(&"walk"), "he only ever runs: %s" % [seen.keys()])


## His feet keep pace with the street.
func _test_steps() -> void:
	var steps: Array[float] = []
	var note: Callable = func() -> void: steps.append(player.position.x)
	player.visual.stepped.connect(note)
	await frames(70)
	player.visual.stepped.disconnect(note)
	check(steps.size() >= 3, "he takes steps, %d" % steps.size())
	for i: int in range(1, steps.size()):
		check(absf(steps[i] - steps[i - 1] - PlayerVisual.RUN_STEP) < 24.0, "one step covers its ground, %.0f" % (steps[i] - steps[i - 1]))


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
	await frames(23)
	check(player.state_machine.current.name == &"Ground", "the dodge ends")
	check(not player.is_invulnerable, "invulnerability ends")
	check(player.position.x - start > 200.0, "the dodge covers distance")
	await tap_button(JOY_BUTTON_B)
	check(player.state_machine.current.name == &"Ground", "cooldown stops dodge spam")
	await frames(40)
	check(player.state_machine.current.name == &"Ground", "an expired press is not used later")


func _roll(at: float, facing: int, held: Key, runs: bool = false) -> void:
	await _reset(Vector2(at, 860))
	player.facing = facing
	if runs:
		send_key(KEY_SHIFT, true)
		send_key(held, true)
		await frames(20)
	elif held != KEY_NONE:
		send_key(held, true)
	send_key(KEY_L, true)
	while not player.state_machine.is_in(&"Dodge"):
		await frames(1)
	send_key(KEY_L, false)


## From standing and running, to both sides, and against the way he faces: he always travels while he turns.
func _test_roll() -> void:
	for sample: Array in [[1, KEY_NONE, false, 1], [-1, KEY_NONE, false, -1], [1, KEY_A, false, -1], [-1, KEY_D, false, 1], [1, KEY_D, true, 1], [-1, KEY_A, true, -1]]:
		var name_text: String = "roll %s" % [sample]
		var way: int = sample[3]
		await _roll(1000.0, sample[0], sample[1], sample[2])
		var start: float = player.position.x
		var last: float = start
		var turn: float = 0.0
		var stood_still: int = 0
		var went_back: int = 0
		var off_ground: float = 0.0
		var curled: bool = false
		var travelled_in_turn: float = 0.0
		check(player.facing == way, "%s: he faces the way he goes" % name_text)
		while player.state_machine.is_in(&"Dodge"):
			await frames(1)
			var step: float = (player.position.x - last) * way
			last = player.position.x
			stood_still += int(step < 4.0)
			went_back += int(player.visual.roll_turn < turn)
			if turn > 0.0 and turn < 1.0:
				travelled_in_turn += step
			turn = player.visual.roll_turn
			if turn > 0.12 and turn < 0.88:
				var pose: PackedFloat32Array = player.visual._pose
				var place: Transform2D = RollArt.get_place(pose, turn)
				off_ground = maxf(off_ground, absf(RollArt.get_lowest(RollArt.get_joints(pose), place) - RollArt.GROUND))
				check(pose[Pose.ROOT] == 0.0 and pose[Pose.HIP_DROP] > 40.0, "%s: tucked, not spun about his feet" % name_text)
			curled = curled or player.combat.hurtbox.body_height < 150.0
			check(player.facing == way, "%s: he keeps facing the way he goes" % name_text)
		send_key(sample[1], false)
		send_key(KEY_SHIFT, false)
		check(stood_still == 0 and went_back == 0, "%s: he never turns on the spot" % name_text)
		check(turn == 1.0, "%s: one whole turn" % name_text)
		check(travelled_in_turn > 200.0, "%s: %.0f pixels while turning" % [name_text, travelled_in_turn])
		check(absf(last - start) < 480.0, "%s: and not too far, %.0f" % [name_text, absf(last - start)])
		check(off_ground < 1.0, "%s: always on the ground, off by %.1f" % [name_text, off_ground])
		check(curled and player.combat.hurtbox.body_height == 210.0, "%s: he is a smaller target, then his full size again" % name_text)
		check(player.state_machine.is_in(&"Ground") and not player.is_invulnerable, "%s: and stands" % name_text)


## CrateB is 250 high, so it cannot be climbed over by accident while rolling.
func _test_roll_into_walls() -> void:
	var crate: Ledge = null
	for ledge: Ledge in get_tree().get_nodes_in_group(Ledge.GROUP):
		if ledge.is_solid and (crate == null or ledge.height > crate.height):
			crate = ledge
	for side: int in [1, -1]:
		var edge: float = crate.position.x - side * (crate.width * 0.5 + Ledge.BODY)
		for gap: float in [0.0, 60.0, 130.0, 220.0, 300.0]:
			player.respawn(Vector2(edge - side * gap, 860))
			await frames(3)
			# The step beside it is in the way on one side.
			if player.floor_height > 0.0 or Ledge.find_wall(player.position.x, 0.0) != null or absf(player.position.x - edge + side * gap) > 2.0:
				continue
			player.facing = side
			player.state_machine.change_to(&"Dodge")
			var ticks: int = 0
			var biggest_jump: float = 0.0
			var last_turn: float = 0.0
			while player.state_machine.is_in(&"Dodge") and ticks < 60:
				await frames(1)
				ticks += 1
				biggest_jump = maxf(biggest_jump, absf(player.visual.roll_turn - last_turn))
				last_turn = player.visual.roll_turn
				check((edge - player.position.x) * side >= -1.5, "roll at a wall %.0f away: he stays outside" % gap)
			check(ticks < 32, "roll at a wall %.0f away: ends in time" % gap)
			check(last_turn == 0.0 or last_turn == 1.0, "roll at a wall %.0f away: he ends on his feet, turn %.2f" % [gap, last_turn])
			check(biggest_jump < 0.12, "roll at a wall %.0f away: nothing snaps, %.2f" % [gap, biggest_jump])
			if gap == 0.0:
				check(last_turn == 0.0, "right against a wall he only ducks")


## Presses made during the roll are kept, and answered the moment his feet are down.
func _test_roll_follow_ups() -> void:
	for sample: Array in [[KEY_J, &"Attack"], [KEY_K, &"Attack"], [KEY_NONE, &"Ground"]]:
		await _roll(1000.0, 1, KEY_NONE)
		await frames(3)
		if sample[0] != KEY_NONE:
			await tap_key(sample[0])
		check(player.state_machine.is_in(&"Dodge") and player.visual.roll_turn < 0.6, "an early press does not cut the roll short")
		var turn: float = 0.0
		while player.state_machine.is_in(&"Dodge"):
			await frames(1)
			turn = player.visual.roll_turn
		check(turn == 1.0, "he comes all the way round first")
		check(player.state_machine.current.name == sample[1], "then %s follows" % sample[1])
		await frames(60)
	# With the stick held he runs on sooner than he would stand up.
	var times: Array[int] = []
	for held: Key in [KEY_NONE, KEY_D]:
		await _roll(1000.0, 1, held)
		times.append(0)
		while player.state_machine.is_in(&"Dodge"):
			await frames(1)
			times[-1] += 1
		send_key(held, false)
	check(times[1] < times[0], "he flows into a run, %s ticks" % [times])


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
	check(not sign_post.prompt.is_wanted(), "the prompt folds away when far")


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
	check(climbed and player.height == 130.0, "running against a crate climbs it")
	check(player.state_machine.current.name == &"Ground", "and he stands on top")
	await frames(60)
	send_key(KEY_D, false)
	check(player.position.x > 1800.0 and player.height == 0.0, "running on drops off the far side")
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

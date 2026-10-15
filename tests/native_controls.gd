extends SceneTree

var failures = 0

func _initialize() -> void:
	_run.call_deferred()

func check(label: String, ok: bool) -> void:
	print("CONTROLS ", label, ": ", "PASS" if ok else "FAIL")
	if not ok:
		failures += 1

func touch(controls: Node, index: int, point: Vector2, pressed: bool, canceled = false) -> void:
	var event = InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	event.canceled = canceled
	controls.get_viewport().push_input(event, true)

func _run() -> void:
	root.get_node("Profile").suppress_save = true
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	while not game.arena_ready:
		await process_frame
	await game.start_mode("practice", false, "schoolyard")
	game.touch.set_active(true)
	var controls = game.touch
	check("Touch handler is registered with the engine", controls.is_processing_input())
	var base: Vector2 = controls._stick.rest
	touch(controls, 0, base, true)
	controls._update_stick(base + Vector2(500, 0))
	check("Joystick remains anchored and knob is clamped", controls._stick.origin == base and is_equal_approx(controls._stick.knob.distance_to(base), controls._stick.radius))
	check("Full drag runs at 1.45 times walking speed", is_equal_approx(controls.movement_input().length(), 1.45))
	controls._update_stick(base + Vector2(controls._stick.radius * 0.5, 0))
	check("Half drag retains analog walking speed", is_equal_approx(controls.movement_input().length(), 0.5))
	Input.action_press("sprint")
	check("Shift sprint uses the same speed multiplier", is_equal_approx(controls.movement_input().length(), 0.725))
	Input.action_release("sprint")
	touch(controls, 1, controls._run.position + controls._run.size * 0.5, true)
	touch(controls, 1, Vector2.ZERO, false)
	check("Run button toggles without stealing movement finger", controls._run_latched and controls._stick_index == 0)
	touch(controls, 2, Vector2(1100, 300), true)
	check("Camera finger is independent", controls._look_index == 2 and controls._stick_index == 0)
	touch(controls, 0, base, false, true)
	check("Canceled movement releases input", controls._stick_index == -1 and controls.move_vector == Vector2.ZERO)
	controls._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check("Focus loss clears sprint and all fingers", not controls._run_latched and controls._look_index == -1 and controls._pressed.is_empty())
	var attack: Control = controls._buttons[1]
	var jump: Control = controls._buttons[0]
	check("Attack is largest, normal jump is above it, powers stay left", attack.size.x > jump.size.x and jump.size.x > controls._power_slots[0].size.x and jump.position.y < attack.position.y and is_equal_approx(jump.position.x + jump.size.x * 0.5, attack.position.x + attack.size.x * 0.5) and controls._power_slots[0].position.x < attack.position.x and controls._power_slots[1].position.x < attack.position.x)
	for spec in [[attack, "hit"], [jump, "jump"], [controls._power_slots[0], "power_1"], [controls._power_slots[1], "power_2"]]:
		var button: Control = spec[0]
		var center: Vector2 = button.position + button.size * 0.5
		touch(controls, 12, center, true)
		check("Touching %s presses its gameplay action" % spec[1], Input.is_action_pressed(spec[1]))
		touch(controls, 12, center, false)
		check("Releasing %s clears its gameplay action" % spec[1], not Input.is_action_pressed(spec[1]))
	var previous = game.arena_id
	var rounds = 0 if "--controls-only" in OS.get_cmdline_user_args() else 16
	for i in rounds:
		await game.start_mode("quick", false)
		check("Random match %d loads a different arena" % i, game.arena_ready and not game.arena_loading and game.arena_id != previous)
		previous = game.arena_id
	print("CONTROLS_FAILURES=", failures)
	quit(0 if failures == 0 else 1)

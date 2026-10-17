extends SceneTree
## Render the actual screens in a separate process, leaving the editor preview alone.

var failures = 0
var captures: Array[Dictionary] = []
var suffix = "-phone" if "--phone" in OS.get_cmdline_user_args() else ""

func _initialize() -> void:
	_run.call_deferred()

func _check(name: String, passed: bool) -> void:
	if not passed:
		failures += 1
	print("UI_BEHAVIOR ", name, ": ", "PASS" if passed else "FAIL")

func _capture(g: Node3D, id: String) -> void:
	for i in 24:
		# Frozen fixtures still need the live HUD's layout pass after text wraps.
		if not g.is_processing() and g.match_state.phase == g.MatchState.Phase.PLAYING:
			g.hud.update(1.0 / 60.0)
		await process_frame
	await RenderingServer.frame_post_draw
	var path = "res://.audit/ui-redesign/visual/" + id + suffix + ".png"
	var error = g.get_viewport().get_texture().get_image().save_png(path)
	var bounds = g.get_viewport().get_visible_rect()
	var outside: Array[String] = []
	for node in g.menu.root.find_children("*", "Button", true, false):
		if node.is_visible_in_tree() and not _inside_scroll(node) and not bounds.grow(2).encloses(node.get_global_rect()):
			outside.append(str(node.get_path()))
	var ok = error == OK and outside.is_empty()
	if not ok:
		failures += 1
	captures.append({"name": id, "saved": error == OK, "outside": outside})
	print("UI_VISUAL ", id, ": ", "PASS" if ok else "FAIL", " ", outside)

func _check_touch_rules(g: Node3D, label: String) -> void:
	var panel: Control = g.hud._rules_panel
	var joystick_top: float = g.touch._stick.rest.y - g.touch._stick.radius
	_check(label + " clears the joystick", panel.get_global_rect().end.y + 12.0 <= joystick_top)
	_check(label + " fits wrapped content", panel.size.y <= panel.get_combined_minimum_size().y + 2.0)

func _inside_scroll(node: Node) -> bool:
	var parent = node.get_parent()
	while parent != null:
		if parent is ScrollContainer:
			return true
		parent = parent.get_parent()
	return false

func _press(screen: Control, text: String) -> void:
	for button in screen.find_children("*", "Button", true, false):
		if button.text == text:
			if button.toggle_mode:
				button.button_pressed = not button.button_pressed
			button.pressed.emit()
			return
	failures += 1
	push_error("Missing UI button: " + text)

func _click(view: Viewport, button: Button) -> void:
	var point = button.get_global_rect().get_center()
	var motion = InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	view.push_input(motion, true)
	for down in [true, false]:
		var event = InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		view.push_input(event, true)
		await process_frame

func _run() -> void:
	root.get_node("Profile").suppress_save = true
	DirAccess.make_dir_recursive_absolute("res://.audit/ui-redesign/visual")
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	while not g.arena_ready:
		await process_frame
	for id in ["home", "play", "shop", "locker", "ranks", "missions", "settings"]:
		g.menu.show_screen(id)
		await _capture(g, id)
	var home: Control = g.menu.screens["home"]
	_check("Home identifies solo play and bot opponents", home._play.text == "PLAY SOLO" and home._solo_label.text == "SOLO · 49 BOTS")
	g.menu.show_screen("home")
	var gift_visible: bool = home._daily_chip.visible
	home._daily_chip.visible = true
	await _capture(g, "home-daily-gift")
	for button in home.find_children("*", "Button", true, false):
		if button.text == "MISSIONS":
			await _click(g.get_viewport(), button)
			break
	_check("Daily gift overlay leaves navigation clickable", g.menu.current == "missions")
	home._daily_chip.visible = gift_visible
	for name in ["shop", "locker", "settings"]:
		g.menu.show_screen(name)
		var screen: Control = g.menu.screens[name]
		var spec := [name]
		for tab in range(1, screen.TABS.size()):
			_press(screen, screen.TABS[tab])
			await _capture(g, "%s-tab-%d" % [spec[0], tab])
	g.menu.show_screen("play")
	_press(g.menu.screens["play"], "Network options")
	await _capture(g, "play-network-options")
	g.menu.show_screen("ranks")
	_press(g.menu.screens["ranks"], "Rank tiers")
	await _capture(g, "rank-tiers")
	g.menu.show_screen("shop")
	var shop: Control = g.menu.screens["shop"]
	_press(shop, "FEATURED")
	shop._grid.get_child(0).pressed.emit()
	await _capture(g, "shop-selection")
	g.menu.show_screen("lobby", {"code": "LB1-192.168.1.100-24567", "names": PackedStringArray(["MICA", "LONG PLAYER NAME"]), "capacity": 50, "host": true})
	await _capture(g, "lobby")
	await g.start_mode("survival", false, "schoolyard")
	g.set_physics_process(false)
	g.set_process(false)
	g.match_state.phase = g.MatchState.Phase.PLAYING
	g.hud.update(0.0)
	g.menu.show_screen("pause")
	await _capture(g, "pause")
	_check("Pause hides gameplay HUD behind its panel", not g.hud.root.visible)
	_press(g.menu.screens["pause"], "SETTINGS")
	await _capture(g, "settings-in-match")
	_check("In-match settings has a visible touch exit", g.menu._back.is_visible_in_tree() and g.menu.screens["settings"]._return.is_visible_in_tree() and g.menu.screens["settings"]._return.text == "BACK TO PAUSE")
	_check("Settings header does not overlap gameplay HUD", not g.hud.root.visible)
	_press(g.menu.screens["settings"], "BACK TO PAUSE")
	_check("Settings exit returns to the pause menu", g.menu.current == "pause")
	_press(g.menu.screens["pause"], "RESUME")
	_check("Resume restores gameplay HUD", g.menu.current == "" and g.hud.root.visible)
	g.menu.show_standings()
	await _capture(g, "standings")
	g.rules.assign(["TAG", "RED LIGHT", "GIANT", "ICE FLOOR", "DARKNESS"])
	g.menu.show_screen("pause")
	await _capture(g, "pause-five-rules")
	g.rules.assign(["TAG"])
	g.menu.hide_all()
	root.get_node("Settings").touch_mode = 1
	g.touch.set_active(true)
	g.hud.reset()
	for i in 20:
		g.hud.update(1.0 / 60.0)
		await process_frame
	await _capture(g, "touch")
	g.rules.assign(["TAG", "RED LIGHT"])
	g.hud.bell_rang("RED LIGHT", "")
	g.hud.announce("RULE CHECK", "Keep the playground clear.", Color.GOLD, 3, "bell")
	await _capture(g, "touch-rule-update")
	_check_touch_rules(g, "Two-rule update panel")
	var view = g.get_viewport().get_visible_rect()
	_check("Rule updates stay at the side of the arena", g.hud._update_title.text == "RED LIGHT" and g.hud._rules_panel.get_global_rect().end.x < view.size.x * 0.35)
	_check("Gameplay alerts stay under the right minimap", g.hud._alerts.get_global_rect().position.x > view.size.x * 0.6)
	g.rules.assign(["TAG", "RED LIGHT", "GIANT", "ICE FLOOR", "DARKNESS"])
	g.hud.bell_rang("DARKNESS", "")
	await _capture(g, "touch-max-rules")
	_check("Touch panel includes TAG and four modifiers", g.hud._rule_rows.size() == 5)
	_check_touch_rules(g, "Five-rule update panel")
	g.player.coins = 40
	g.player.last_penalty = "STILL IT AT ZERO!"
	g.match_state.eliminate(0)
	g._eliminate_actor(g.player)
	g.leave_after_elimination()
	await create_timer(3.0).timeout
	await _capture(g, "results")
	var file = FileAccess.open("res://.audit/ui-redesign/visual/results" + suffix + ".json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"captures": captures, "failures": failures}, "\t"))
	print("UI_VISUAL_FAILURES=", failures)
	g.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)

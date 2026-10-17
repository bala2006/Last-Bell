extends "res://src/ui/screens/screen.gd"
## Settings: graphics, controls (with key rebinding), audio and game options.
## Every change applies immediately and is saved.

const TABS := ["GRAPHICS", "CONTROLS", "AUDIO", "GAME"]

var _tab = 0
var _body: VBoxContainer
var _binding_action = ""
var _binding_buttons: Dictionary = {}
var _confirm_reset = false
var _return: Button


func build() -> void:
	title = "SETTINGS"
	showcase = "wide"
	var m = content(96, 40, 24)
	var col = UiKit.vbox(12)
	col.custom_minimum_size.x = 760
	col.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	m.add_child(col)
	col.add_child(tab_bar(TABS, func(i: int) -> void:
		_tab = i
		_render()))
	var panel = UiKit.panel(UiKit.PANEL_SOFT, 22, 18, 1)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(panel)
	var panel_body = UiKit.vbox(12)
	panel.add_child(panel_body)
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel_body.add_child(scroll)
	_body = UiKit.vbox(8)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_body)
	var footer = UiKit.hbox(14)
	panel_body.add_child(footer)
	var saved = UiKit.label("Changes save automatically", 14, UiKit.MUTED, 500)
	saved.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	saved.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(saved)
	_return = UiKit.button("BACK", UiKit.PANEL_LIGHT, Vector2(190, 48), "back", 17)
	_return.pressed.connect(menu.back)
	footer.add_child(_return)


func on_show(_args: Dictionary) -> void:
	overlay = g.match_state.phase in [g.MatchState.Phase.PLAYING, g.MatchState.Phase.PAUSED]
	_return.text = "BACK TO PAUSE" if overlay else "DONE"
	_confirm_reset = false
	_render()
	_return.grab_focus()


func on_hide() -> void:
	_binding_action = ""


func _row(label_text: String, hint := "") -> HBoxContainer:
	var panel = UiKit.panel(UiKit.PANEL_LIGHT.darkened(0.28), 14, 14, 0)
	_body.add_child(panel)
	var row = UiKit.hbox(12)
	panel.add_child(row)
	var col = UiKit.vbox(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	col.add_child(UiKit.label(label_text.capitalize(), 18, UiKit.TEXT, 600))
	if hint != "":
		var h = UiKit.label(hint, 13, UiKit.MUTED, 500)
		h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(h)
	return row


func _choice(row: HBoxContainer, options: Array, selected: int, on_pick: Callable) -> void:
	var group = UiKit.hbox(6)
	row.add_child(group)
	for i in options.size():
		var b = UiKit.button(str(options[i]), UiKit.GOLD if i == selected else UiKit.PANEL_LIGHT, Vector2(0, 48), "", 15)
		if i == selected:
			b.add_theme_color_override("font_color", Color("#2a1a04"))
		var index = i
		b.pressed.connect(func() -> void:
			on_pick.call(index)
			Settings.commit()
			_render())
		group.add_child(b)


func _toggle(row: HBoxContainer, value: bool, on_set: Callable) -> void:
	_choice(row, ["OFF", "ON"], 1 if value else 0, func(i: int) -> void: on_set.call(i == 1))


func _slider(row: HBoxContainer, value: float, low: float, high: float, on_set: Callable, percent := true) -> void:
	var slider = HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(260, 40)
	var readout = UiKit.label("", 17, UiKit.GOLD, 700)
	readout.custom_minimum_size.x = 64
	var show = func(v: float) -> void: readout.text = ("%d%%" % roundi(v * 100.0)) if percent else ("%.2fx" % v)
	show.call(value)
	slider.value_changed.connect(func(v: float) -> void:
		show.call(v)
		on_set.call(v)
		Settings.apply())
	slider.drag_ended.connect(func(_changed: bool) -> void:
		Settings.save_settings()
		Sfx.play("click"))
	row.add_child(slider)
	row.add_child(readout)


func _render() -> void:
	clear(_body)
	_binding_buttons.clear()
	match _tab:
		0:
			var q = _row("QUALITY", "Current: %s. Auto matches your device." % Settings.quality_name())
			_choice(q, ["AUTO", "LOW", "MED", "HIGH", "ULTRA"], Settings.quality + 1, func(i: int) -> void: Settings.quality = i - 1)
			_toggle(_row("STEADY FRAME PACING", "Use a steady 30 FPS when 60 FPS cannot be sustained."), Settings.adaptive_frame_pacing, func(v: bool) -> void: Settings.adaptive_frame_pacing = v)
			var fps = _row("FRAME RATE LIMIT", "Lower limits save battery on phones.")
			_choice(fps, ["30", "60", "90", "120", "MAX"], maxi(0, Settings.FPS_OPTIONS.find(Settings.fps_limit)), func(i: int) -> void: Settings.fps_limit = Settings.FPS_OPTIONS[i])
			_toggle(_row("SHOW FPS"), Settings.show_fps, func(v: bool) -> void: Settings.show_fps = v)
			_toggle(_row("CAMERA SHAKE"), Settings.camera_shake, func(v: bool) -> void: Settings.camera_shake = v)
		1:
			_slider(_row("MOUSE / STICK SENSITIVITY"), Settings.look_sensitivity, 0.2, 3.0, func(v: float) -> void: Settings.look_sensitivity = v, false)
			_slider(_row("TOUCH LOOK SENSITIVITY"), Settings.touch_look_sensitivity, 0.2, 3.0, func(v: float) -> void: Settings.touch_look_sensitivity = v, false)
			_toggle(_row("INVERT LOOK Y"), Settings.invert_y, func(v: bool) -> void: Settings.invert_y = v)
			_choice(_row("TOUCH CONTROLS", "Auto shows them on phones and tablets."), ["AUTO", "ON", "OFF"], Settings.touch_mode, func(i: int) -> void: Settings.touch_mode = i)
			var head = UiKit.hbox(10)
			_body.add_child(head)
			head.add_child(UiKit.label("KEYBOARD & MOUSE", 20, UiKit.MUTED, 700))
			head.add_child(UiKit.spacer(0, 0, true))
			var reset = UiKit.button("RESET KEYS", UiKit.PANEL_LIGHT, Vector2(0, 44), "", 16)
			reset.pressed.connect(func() -> void:
				Settings.reset_bindings()
				_render())
			head.add_child(reset)
			var grid = GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override("h_separation", 12)
			grid.add_theme_constant_override("v_separation", 8)
			_body.add_child(grid)
			for action: String in Settings.REMAPPABLE:
				var r = UiKit.panel(UiKit.PANEL, 14, 10, 2)
				r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var rr = UiKit.hbox(10)
				r.add_child(rr)
				var l = UiKit.label(Settings.REMAPPABLE[action], 17, UiKit.TEXT, 700)
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				rr.add_child(l)
				var b = UiKit.button(Settings.binding_name(action), UiKit.PANEL_LIGHT, Vector2(130, 44), "", 16)
				b.pressed.connect(func() -> void: _begin_binding(action))
				rr.add_child(b)
				_binding_buttons[action] = b
				grid.add_child(r)
			var note = UiKit.label("Gamepad: left stick move, right stick look, A jump, X tag, B pass, LB/RB powers, Start pause.", 14, UiKit.MUTED)
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_body.add_child(note)
		2:
			_slider(_row("MASTER VOLUME"), Settings.master_volume, 0.0, 1.0, func(v: float) -> void: Settings.master_volume = v)
			_slider(_row("MUSIC"), Settings.music_volume, 0.0, 1.0, func(v: float) -> void: Settings.music_volume = v)
			_slider(_row("SOUND EFFECTS"), Settings.sfx_volume, 0.0, 1.0, func(v: float) -> void: Settings.sfx_volume = v)
		3:
			_toggle(_row("HAPTICS", "Vibration on hits, tags and rewards (phones)."), Settings.haptics, func(v: bool) -> void: Settings.haptics = v)
			var row = _row("RESET PROGRESS", "Deletes Bells, items, levels and rank on this device. This cannot be undone.")
			var reset = UiKit.button("TAP AGAIN TO CONFIRM" if _confirm_reset else "RESET", UiKit.RED.darkened(0.2), Vector2(0, 48), "close", 16)
			reset.pressed.connect(func() -> void:
				if _confirm_reset:
					Profile.reset()
					g.apply_player_look()
					menu.toast("Progress reset.", UiKit.RED, "close")
					_confirm_reset = false
				else:
					_confirm_reset = true
				_render())
			row.add_child(reset)
			var about = UiKit.label("LAST BELL  ·  Schoolyard party royale", 14, UiKit.MUTED, 500)
			_body.add_child(about)


func _begin_binding(action: String) -> void:
	_binding_action = action
	_binding_buttons[action].text = "PRESS..."


func _input(event: InputEvent) -> void:
	if _binding_action == "" or not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode != KEY_ESCAPE:
			var key = InputEventKey.new()
			key.physical_keycode = event.physical_keycode if event.physical_keycode != 0 else event.keycode
			Settings.rebind(_binding_action, key)
		_binding_action = ""
		get_viewport().set_input_as_handled()
		_render()
	elif event is InputEventMouseButton and event.pressed and event.button_index <= MOUSE_BUTTON_MIDDLE:
		var button = InputEventMouseButton.new()
		button.button_index = event.button_index
		Settings.rebind(_binding_action, button)
		_binding_action = ""
		get_viewport().set_input_as_handled()
		_render()

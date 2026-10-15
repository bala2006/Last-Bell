extends "res://src/ui/screens/screen.gd"
## In-match pause: resume, active rules recap, settings and quit.

const Rules = preload("res://src/data/rules.gd")

var _rules_box: VBoxContainer
var _note: Label
var _resume: Button
var _rules_scroll: ScrollContainer


func build() -> void:
	title = "PAUSED"
	overlay = true
	can_go_back = true
	var dim = ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.1, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel = UiKit.panel(UiKit.PANEL, 28, 26, 3, UiKit.GOLD)
	panel.custom_minimum_size = Vector2(520, 0)
	center.add_child(panel)
	var col = UiKit.vbox(12)
	panel.add_child(col)
	var head = UiKit.title_label("PAUSED", 48, UiKit.GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	_note = UiKit.label("", 16, UiKit.MUTED)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_note)
	col.add_child(UiKit.label("RULES IN PLAY", 16, UiKit.MUTED, 700))
	_rules_box = UiKit.vbox(6)
	_rules_scroll = ScrollContainer.new()
	_rules_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_rules_scroll)
	_rules_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rules_scroll.add_child(_rules_box)
	_resume = UiKit.button("RESUME", UiKit.GOLD, Vector2(0, 64), "play", 26)
	_resume.pressed.connect(func() -> void: g.resume_match())
	col.add_child(_resume)
	var row = UiKit.hbox(10)
	col.add_child(row)
	var standings = UiKit.button("STANDINGS", UiKit.PANEL_LIGHT, Vector2(0, 54), "podium", 18)
	standings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	standings.pressed.connect(func() -> void: menu.show_standings())
	row.add_child(standings)
	var settings = UiKit.button("SETTINGS", UiKit.PANEL_LIGHT, Vector2(0, 54), "gear", 18)
	settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings.pressed.connect(func() -> void: menu.show_screen("settings"))
	row.add_child(settings)
	var quit = UiKit.button("LEAVE MATCH", UiKit.PANEL_LIGHT, Vector2(0, 54), "home", 18)
	quit.pressed.connect(func() -> void: g.quit_to_menu())
	col.add_child(quit)


func on_show(_args: Dictionary) -> void:
	_note.text = "Online play keeps running while this menu is open." if g.network.mode != "offline" else "The match, bots and timers are paused. Leaving now gives no rewards."
	clear(_rules_box)
	_rules_scroll.custom_minimum_size.y = clampi(g.rules.size() * 56, 56, 200)
	for rule: String in g.rules:
		var info = Rules.info(rule)
		var chip = UiKit.panel(Color(Rules.color(rule), 0.18), 14, 10, 2, Rules.color(rule))
		var r = UiKit.hbox(10)
		chip.add_child(r)
		r.add_child(UiKit.icon(info["icon"], 30, Rules.color(rule)))
		var c = UiKit.vbox(0)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(c)
		c.add_child(UiKit.label(rule, 17, UiKit.TEXT, 700))
		var d = UiKit.label(info["desc"], 14, UiKit.MUTED)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		c.add_child(d)
		_rules_box.add_child(chip)
	_resume.grab_focus()

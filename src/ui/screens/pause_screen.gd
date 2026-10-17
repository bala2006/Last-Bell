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
	var margins = content(28, 40, 28)
	var center = CenterContainer.new()
	margins.add_child(center)
	var panel = UiKit.panel(UiKit.PANEL, 26, 24, 1)
	panel.custom_minimum_size = Vector2(800, 0)
	center.add_child(panel)
	var col = UiKit.vbox(16)
	panel.add_child(col)
	var header = UiKit.hbox(12)
	col.add_child(header)
	header.add_child(UiKit.icon("pause", 34, UiKit.GOLD))
	header.add_child(UiKit.title_label("TAKE A BREATHER", 34, UiKit.TEXT))
	_note = UiKit.label("", 15, UiKit.MUTED, 500)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_note)
	var body = UiKit.hbox(20)
	col.add_child(body)
	var actions = UiKit.vbox(10)
	actions.custom_minimum_size.x = 250
	body.add_child(actions)
	_resume = UiKit.button("RESUME", UiKit.GOLD, Vector2(0, 60), "play", 24)
	_resume.pressed.connect(func() -> void: g.resume_match())
	actions.add_child(_resume)
	var settings = UiKit.button("SETTINGS", UiKit.PANEL_LIGHT, Vector2(0, 48), "gear", 17)
	settings.pressed.connect(func() -> void: menu.show_screen("settings"))
	actions.add_child(settings)
	var standings = UiKit.button("STANDINGS", UiKit.PANEL_LIGHT, Vector2(0, 48), "podium", 17)
	standings.pressed.connect(func() -> void: menu.show_standings())
	actions.add_child(standings)
	actions.add_child(UiKit.spacer(0, 8, true))
	var quit = UiKit.button("LEAVE MATCH", UiKit.DARK, Vector2(0, 48), "home", 17)
	quit.add_theme_color_override("font_color", UiKit.MUTED)
	quit.pressed.connect(func() -> void: g.quit_to_menu())
	actions.add_child(quit)
	var recap = UiKit.panel(UiKit.DARK, 18, 16, 0)
	recap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(recap)
	var rules_col = UiKit.vbox(10)
	recap.add_child(rules_col)
	rules_col.add_child(UiKit.label("RULES IN PLAY", 13, UiKit.MUTED, 600))
	_rules_box = UiKit.vbox(6)
	_rules_scroll = ScrollContainer.new()
	_rules_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rules_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rules_col.add_child(_rules_scroll)
	_rules_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rules_scroll.add_child(_rules_box)


func on_show(_args: Dictionary) -> void:
	_note.text = "Your room keeps playing while this menu is open." if g.network.mode != "offline" else "Your match is paused. Leave now to return home without match rewards."
	clear(_rules_box)
	_rules_scroll.custom_minimum_size.y = clampi(g.rules.size() * 62, 200, 300)
	if g.rules.is_empty():
		_rules_box.add_child(UiKit.label("The next bell brings a new rule.", 16, UiKit.MUTED, 500))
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

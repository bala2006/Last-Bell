extends "res://src/ui/screens/screen.gd"
## Home: logo, player card (level, XP, rank), mode picker, PLAY, and the main nav.
## The player's avatar poses in the 3D schoolyard on the right.

const Modes = preload("res://src/data/modes.gd")
const Ranks = preload("res://src/data/ranks.gd")
const ProfileModel = preload("res://src/core/profile_model.gd")

var _mode_index = 0
var _mode_icon: Control
var _mode_name: Label
var _mode_desc: Label
var _mode_tag: Label
var _name_label: Label
var _level_label: Label
var _xp_bar: ProgressBar
var _xp_label: Label
var _rank_icon: Control
var _rank_label: Label
var _rank_bar: ProgressBar
var _daily_chip: Button
var _missions_dot: Control
var _play: Button
var _solo_label: Label
var _daily_margin: MarginContainer


func build() -> void:
	title = ""
	can_go_back = false
	showcase = "home"
	var m = content(88, 40, 24)
	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	scroll.custom_minimum_size.x = 480
	m.add_child(scroll)
	var layout = UiKit.vbox(10)
	layout.custom_minimum_size.x = 480
	layout.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	scroll.add_child(layout)
	var logo_row = UiKit.hbox(12)
	layout.add_child(logo_row)
	var bell = UiKit.icon("bell", 56, UiKit.GOLD)
	logo_row.add_child(bell)
	var logo_col = UiKit.vbox(-3)
	logo_row.add_child(logo_col)
	logo_col.add_child(UiKit.title_label("LAST BELL", 48, UiKit.GOLD))
	logo_col.add_child(UiKit.label("THE PLAYGROUND MAKES THE RULES", 14, UiKit.MUTED, 500))
	layout.add_child(_player_card())
	layout.add_child(_mode_card())
	_play = UiKit.button("PLAY SOLO", UiKit.GOLD, Vector2(0, 68), "play", 30)
	_play.add_theme_color_override("font_color", Color("#2a1a04"))
	_play.add_theme_color_override("font_hover_color", Color("#2a1a04"))
	_play.add_theme_color_override("font_pressed_color", Color("#2a1a04"))
	_play.icon = UiKit.Icon.texture("play", 64, Color("#2a1a04"))
	_play.pressed.connect(func() -> void: g.start_mode(Modes.ORDER[_mode_index]))
	layout.add_child(_play)
	var arena_note = UiKit.label("Four arenas. A new rule at every bell.", 14, UiKit.MUTED, 500)
	arena_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(arena_note)
	var online = UiKit.button("FRIENDS  ·  LOCAL WI-FI", UiKit.PANEL_LIGHT, Vector2(0, 48), "wifi", 18)
	online.tooltip_text = "Host or join a room on the same network"
	online.pressed.connect(func() -> void: menu.show_screen("play"))
	layout.add_child(online)
	var nav = UiKit.hbox(8)
	layout.add_child(nav)
	for spec in [["SHOP", "cart", "shop"], ["LOCKER", "shirt", "locker"], ["RANKS", "rank", "ranks"], ["MISSIONS", "missions", "missions"]]:
		var b = UiKit.button(spec[0], UiKit.PANEL, Vector2(114, 64), spec[1], 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width", 23)
		var target: String = spec[2]
		b.pressed.connect(func() -> void: menu.show_screen(target))
		nav.add_child(b)
		if target == "missions":
			_missions_dot = _dot()
			b.add_child(_missions_dot)
	_daily_chip = UiKit.button("DAILY GIFT  ·  CLAIM", UiKit.PANEL, Vector2(0, 48), "gift", 17)
	_daily_chip.pressed.connect(func() -> void: menu.show_screen("missions"))
	_daily_margin = content(0, 40, 24)
	_daily_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_daily_chip.size_flags_horizontal = Control.SIZE_SHRINK_END
	_daily_chip.size_flags_vertical = Control.SIZE_SHRINK_END
	_daily_margin.add_child(_daily_chip)


func _dot() -> Control:
	var dot = Panel.new()
	dot.add_theme_stylebox_override("panel", UiKit.style(UiKit.RED, 99, 3, UiKit.TEXT, 0))
	dot.custom_minimum_size = Vector2(18, 18)
	dot.size = Vector2(18, 18)
	dot.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE)
	dot.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	dot.position += Vector2(-4, 5)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return dot


func _player_card() -> Control:
	var card = UiKit.panel(UiKit.PANEL_SOFT, 18, 14, 1)
	var row = UiKit.hbox(12)
	card.add_child(row)
	var level = Panel.new()
	level.custom_minimum_size = Vector2(52, 52)
	level.add_theme_stylebox_override("panel", UiKit.style(UiKit.BLUE.darkened(0.5), 16, 1, UiKit.CYAN, 0))
	_level_label = UiKit.label("1", 25, UiKit.TEXT, 650)
	_level_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	level.add_child(_level_label)
	row.add_child(level)
	var col = UiKit.vbox(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	_name_label = UiKit.label("YOU", 20, UiKit.TEXT, 600)
	_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name_label.custom_minimum_size.x = 150
	col.add_child(_name_label)
	_xp_bar = UiKit.progress(UiKit.CYAN, 7)
	col.add_child(_xp_bar)
	_xp_label = UiKit.label("0 / 120 XP", 12, UiKit.MUTED, 500)
	col.add_child(_xp_label)
	var rank = UiKit.vbox(2)
	rank.custom_minimum_size.x = 120
	row.add_child(rank)
	var rank_top = UiKit.hbox(6)
	rank.add_child(rank_top)
	_rank_icon = UiKit.icon("rank", 24, UiKit.GOLD)
	rank_top.add_child(_rank_icon)
	_rank_label = UiKit.label("ROOKIE", 14, UiKit.TEXT, 600)
	_rank_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rank_top.add_child(_rank_label)
	_rank_bar = UiKit.progress(UiKit.GOLD, 6)
	rank.add_child(_rank_bar)
	return card


func _mode_card() -> Control:
	var card = UiKit.panel(UiKit.PANEL, 20, 14, 1)
	var stack = UiKit.vbox(7)
	card.add_child(stack)
	var eyebrow = UiKit.hbox(8)
	stack.add_child(eyebrow)
	_solo_label = UiKit.label("SOLO · 49 BOTS", 12, UiKit.MUTED, 500)
	_solo_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eyebrow.add_child(_solo_label)
	_mode_tag = UiKit.label("RANKED", 12, UiKit.GOLD, 600)
	eyebrow.add_child(_mode_tag)
	var row = UiKit.hbox(10)
	stack.add_child(row)
	var prev = UiKit.button("", UiKit.PANEL_LIGHT, Vector2(46, 48), "back", 16)
	prev.tooltip_text = "Previous mode"
	prev.pressed.connect(func() -> void: _cycle(-1))
	row.add_child(prev)
	_mode_icon = UiKit.icon("crown", 32, UiKit.GOLD)
	row.add_child(_mode_icon)
	var col = UiKit.vbox(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	_mode_name = UiKit.label("SURVIVAL RECESS", 22, UiKit.TEXT, 650)
	col.add_child(_mode_name)
	var next = UiKit.button("", UiKit.PANEL_LIGHT, Vector2(46, 48), "play", 16)
	next.tooltip_text = "Next mode"
	next.pressed.connect(func() -> void: _cycle(1))
	row.add_child(next)
	_mode_desc = UiKit.label("", 14, UiKit.MUTED, 500)
	_mode_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_mode_desc)
	return card


func _cycle(direction: int) -> void:
	_mode_index = posmod(_mode_index + direction, Modes.ORDER.size())
	_refresh_mode()
	UiKit.pop(_mode_icon, 0.6, 0.25)


func _refresh_mode() -> void:
	var mode = Modes.get_mode(Modes.ORDER[_mode_index])
	_mode_icon.set("kind", mode["icon"])
	_mode_icon.set("color", Color(mode["color"]))
	_mode_name.text = mode["name"]
	_mode_desc.text = mode["desc"]
	_solo_label.text = "SOLO · %d BOTS" % (mode["players"] - 1)
	_mode_tag.text = "RANKED" if mode["ranked"] else "PRACTICE"
	_mode_tag.add_theme_color_override("font_color", UiKit.GOLD if mode["ranked"] else UiKit.GREEN)


func on_show(_args: Dictionary) -> void:
	var model = Profile.model
	model.ensure_day(Profile.today())
	_name_label.text = model.data["name"]
	_level_label.text = str(model.level())
	_xp_bar.value = float(model.xp()) / ProfileModel.xp_needed(model.level())
	_xp_label.text = "%d / %d XP" % [model.xp(), ProfileModel.xp_needed(model.level())]
	var rank: Dictionary = model.rank()
	_rank_label.text = rank["name"]
	_rank_icon.set("color", rank["color"])
	_rank_bar.value = rank["progress"]
	_refresh_mode()
	_daily_chip.visible = model.daily_state(Profile.today())["can_claim"]
	var claimable = false
	for mission in model.missions():
		if mission["done"] and not mission["claimed"]:
			claimable = true
	_missions_dot.visible = claimable or _daily_chip.visible
	UiKit.slide_in(_play, Vector2(-30, 0), 0.35, 0.1)
	_play.grab_focus()

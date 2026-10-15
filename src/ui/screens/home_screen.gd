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


func build() -> void:
	title = ""
	can_go_back = false
	showcase = "home"
	var m = content(92, 44, 26)
	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	scroll.custom_minimum_size.x = 470
	m.add_child(scroll)
	var layout = UiKit.vbox(14)
	layout.custom_minimum_size.x = 470
	layout.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	scroll.add_child(layout)
	var logo_row = UiKit.hbox(12)
	layout.add_child(logo_row)
	var bell = UiKit.icon("bell", 64, UiKit.GOLD)
	logo_row.add_child(bell)
	var logo_col = UiKit.vbox(-6)
	logo_row.add_child(logo_col)
	logo_col.add_child(UiKit.title_label("LAST BELL", 62, UiKit.GOLD))
	logo_col.add_child(UiKit.label("SCHOOLYARD PARTY ROYALE", 18, Color.WHITE, 700, 8))
	layout.add_child(_player_card())
	layout.add_child(_mode_card())
	_play = UiKit.button("PLAY", UiKit.GOLD, Vector2(0, 86), "play", 40)
	_play.add_theme_color_override("font_color", Color("#2a1a04"))
	_play.add_theme_color_override("font_hover_color", Color("#2a1a04"))
	_play.add_theme_color_override("font_pressed_color", Color("#2a1a04"))
	_play.icon = UiKit.Icon.texture("play", 64, Color("#2a1a04"))
	_play.pressed.connect(func() -> void: g.start_mode(Modes.ORDER[_mode_index]))
	layout.add_child(_play)
	var arena_note = UiKit.label("RANDOM ARENA · A fresh playground every match", 14, UiKit.MUTED)
	arena_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(arena_note)
	var online = UiKit.button("PLAY WITH FRIENDS", UiKit.BLUE.darkened(0.1), Vector2(0, 54), "wifi", 20)
	online.pressed.connect(func() -> void: menu.show_screen("play"))
	layout.add_child(online)
	layout.add_child(UiKit.spacer(0, 0, true))
	var nav = UiKit.hbox(10)
	layout.add_child(nav)
	for spec in [["SHOP", "cart", "shop", UiKit.PINK], ["LOCKER", "shirt", "locker", UiKit.PURPLE], ["RANKS", "rank", "ranks", UiKit.CYAN.darkened(0.25)], ["MISSIONS", "missions", "missions", UiKit.GREEN.darkened(0.25)]]:
		var b = UiKit.button(spec[0], spec[3], Vector2(108, 64), spec[1], 16)
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width", 26)
		var target: String = spec[2]
		b.pressed.connect(func() -> void: menu.show_screen(target))
		nav.add_child(b)
		if target == "missions":
			_missions_dot = _dot()
			b.add_child(_missions_dot)
	_daily_chip = UiKit.button("DAILY REWARD READY!", UiKit.ORANGE, Vector2(0, 50), "gift", 18)
	_daily_chip.pressed.connect(func() -> void: menu.show_screen("missions"))
	add_child(_daily_chip)
	_daily_chip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE)
	_daily_chip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_daily_chip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_daily_chip.position += Vector2(-40, -36)
	UiKit.pulse(_daily_chip, 1.05, 1.0)


func _dot() -> Control:
	var dot = Panel.new()
	dot.add_theme_stylebox_override("panel", UiKit.style(UiKit.RED, 99, 3, Color.WHITE, 0))
	dot.custom_minimum_size = Vector2(18, 18)
	dot.size = Vector2(18, 18)
	dot.position = Vector2(92, -6)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return dot


func _player_card() -> Control:
	var card = UiKit.panel(UiKit.PANEL, 20, 16, 2)
	var row = UiKit.hbox(14)
	card.add_child(row)
	var level = Panel.new()
	level.custom_minimum_size = Vector2(64, 64)
	level.add_theme_stylebox_override("panel", UiKit.style(UiKit.BLUE, 99, 4, Color.WHITE, 0))
	_level_label = UiKit.label("1", 30, Color.WHITE, 700)
	_level_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	level.add_child(_level_label)
	row.add_child(level)
	var col = UiKit.vbox(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	_name_label = UiKit.label("YOU", 24, Color.WHITE, 700)
	col.add_child(_name_label)
	_xp_bar = UiKit.progress(UiKit.CYAN, 12)
	col.add_child(_xp_bar)
	_xp_label = UiKit.label("0 / 120 XP", 14, UiKit.MUTED)
	col.add_child(_xp_label)
	var rank = UiKit.vbox(2)
	rank.custom_minimum_size.x = 120
	row.add_child(rank)
	var rank_top = UiKit.hbox(6)
	rank.add_child(rank_top)
	_rank_icon = UiKit.icon("rank", 30, UiKit.GOLD)
	rank_top.add_child(_rank_icon)
	_rank_label = UiKit.label("ROOKIE", 16, Color.WHITE, 700)
	_rank_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rank_top.add_child(_rank_label)
	_rank_bar = UiKit.progress(UiKit.GOLD, 8)
	rank.add_child(_rank_bar)
	return card


func _mode_card() -> Control:
	var card = UiKit.panel(UiKit.PANEL_SOFT, 20, 14, 2)
	var row = UiKit.hbox(10)
	card.add_child(row)
	var prev = UiKit.button("", UiKit.PANEL_LIGHT, Vector2(48, 64), "back", 18)
	prev.pressed.connect(func() -> void: _cycle(-1))
	row.add_child(prev)
	_mode_icon = UiKit.icon("crown", 48, UiKit.GOLD)
	row.add_child(_mode_icon)
	var col = UiKit.vbox(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var title_row = UiKit.hbox(8)
	col.add_child(title_row)
	_mode_name = UiKit.label("SURVIVAL", 24, Color.WHITE, 700)
	title_row.add_child(_mode_name)
	_mode_tag = UiKit.label("RANKED", 13, UiKit.GOLD, 700)
	_mode_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(_mode_tag)
	_mode_desc = UiKit.label("", 15, UiKit.MUTED)
	_mode_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_mode_desc)
	var next = UiKit.button("", UiKit.PANEL_LIGHT, Vector2(48, 64), "play", 18)
	next.pressed.connect(func() -> void: _cycle(1))
	row.add_child(next)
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

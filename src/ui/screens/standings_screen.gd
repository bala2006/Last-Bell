extends "res://src/ui/screens/screen.gd"
## Shared match table. Headers and rows use the same padded column widths.

const COLUMNS := [["#", 42], ["PLAYER", 0], ["PTS", 44], ["TAGS", 44], ["MISS", 44], ["STATUS", 88]]
var _list: VBoxContainer
var _you: VBoxContainer

func build() -> void:
	title = "STANDINGS"
	overlay = true
	var dim = ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.08, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel = UiKit.panel(UiKit.PANEL, 24, 22, 2)
	panel.custom_minimum_size = Vector2(860, 580)
	center.add_child(panel)
	var col = UiKit.vbox(10)
	panel.add_child(col)
	var head = UiKit.hbox(10)
	col.add_child(head)
	head.add_child(UiKit.icon("podium", 32, UiKit.GOLD))
	head.add_child(UiKit.title_label("STANDINGS", 32))
	head.add_child(UiKit.spacer(0, 0, true))
	var back = UiKit.button("BACK TO PLAY", UiKit.GOLD, Vector2(180, 50), "play", 18)
	back.pressed.connect(func() -> void: menu.back())
	head.add_child(back)
	col.add_child(UiKit.label("Survivors first. Your row is pinned below.", 16, UiKit.MUTED, 500))
	col.add_child(UiKit.margin(header_row(), 0, 0, 12, 0))
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.get_v_scroll_bar().custom_minimum_size.x = 12
	col.add_child(scroll)
	_list = UiKit.vbox(3)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_you = UiKit.vbox(0)
	col.add_child(UiKit.margin(_you, 0, 0, 12, 0))

static func header_row() -> Control:
	var row = UiKit.hbox(8)
	for i in COLUMNS.size():
		var spec: Array = COLUMNS[i]
		var l = UiKit.label(spec[0], 14, UiKit.MUTED, 500)
		l.custom_minimum_size.x = spec[1]
		if i == 1:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		elif i in [2, 3, 4]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(l)
	return UiKit.margin(row, 10, 3, 10, 3)

static func player_row(row: Dictionary) -> Control:
	var you: bool = row["local"]
	var chip = UiKit.panel(UiKit.PANEL_LIGHT.darkened(0.12) if you else UiKit.DARK, 10, 10, 2 if you else 0, UiKit.GOLD)
	chip.custom_minimum_size.y = 44
	var r = UiKit.hbox(8)
	chip.add_child(r)
	var rank: int = row["rank"]
	var place = UiKit.label("#%d" % rank, 17, UiKit.GOLD if rank <= 3 else UiKit.MUTED, 600)
	place.custom_minimum_size.x = COLUMNS[0][1]
	r.add_child(place)
	var player = UiKit.hbox(8)
	player.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	player.custom_minimum_size.x = 90
	r.add_child(player)
	var swatch = ColorRect.new()
	swatch.color = row["color"]
	swatch.custom_minimum_size = Vector2(8, 22)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	player.add_child(swatch)
	var display_name = str(row["name"])
	var name = UiKit.label(display_name + (" · YOU" if you and display_name != "YOU" else ""), 17, UiKit.TEXT if row["alive"] else UiKit.MUTED, 600 if you else 500)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name.tooltip_text = str(row["name"])
	player.add_child(name)
	var values: Array = [row["score"], row["tags"], row["mistakes"]]
	for i in values.size():
		var l = UiKit.label(str(values[i]), 17, UiKit.TEXT, 500)
		l.custom_minimum_size.x = COLUMNS[i + 2][1]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		r.add_child(l)
	var status = UiKit.label(str(row["status"]), 14, UiKit.GREEN if row["alive"] else UiKit.MUTED, 600)
	status.custom_minimum_size.x = COLUMNS[5][1]
	r.add_child(status)
	return chip

func on_show(_args: Dictionary) -> void:
	clear(_list)
	clear(_you)
	for row in g.standings_rows():
		_list.add_child(player_row(row))
		if row["local"]:
			_you.add_child(player_row(row))

func on_hide() -> void:
	if g.match_state.phase == g.MatchState.Phase.PAUSED and not menu.has_screen_open("pause"):
		g.resume_match()

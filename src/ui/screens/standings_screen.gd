extends "res://src/ui/screens/screen.gd"
## Live match standings (Tab). Survivors first, then eliminated players by survival.

var _list: VBoxContainer


func build() -> void:
	title = "STANDINGS"
	overlay = true
	var dim = ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.1, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel = UiKit.panel(UiKit.PANEL, 26, 22, 2)
	panel.custom_minimum_size = Vector2(760, 560)
	center.add_child(panel)
	var col = UiKit.vbox(10)
	panel.add_child(col)
	var head = UiKit.hbox(10)
	col.add_child(head)
	head.add_child(UiKit.icon("podium", 34, UiKit.GOLD))
	head.add_child(UiKit.title_label("STANDINGS", 34))
	head.add_child(UiKit.spacer(0, 0, true))
	var back = UiKit.button("BACK", UiKit.GREEN.darkened(0.2), Vector2(140, 50), "play", 18)
	back.pressed.connect(func() -> void: menu.back())
	head.add_child(back)
	col.add_child(header_row())
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_list = UiKit.vbox(4)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)


static func header_row() -> Control:
	var row = UiKit.hbox(6)
	for spec in [["#", 40], ["PLAYER", 0], ["PTS", 44], ["TAGS", 44], ["MISS", 44], ["STATUS", 92]]:
		var l = UiKit.label(spec[0], 14, UiKit.MUTED, 700)
		if spec[1] == 0:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			l.custom_minimum_size.x = spec[1]
		row.add_child(l)
	return row


static func player_row(row: Dictionary) -> Control:
	var you: bool = row["local"]
	var chip = UiKit.panel(Color(UiKit.GOLD, 0.22) if you else Color(0, 0, 0, 0.18), 12, 8, 2 if you else 0, UiKit.GOLD)
	var r = UiKit.hbox(6)
	chip.add_child(r)
	var rank: int = row["rank"]
	var place = UiKit.label("#%d" % rank, 17, UiKit.GOLD if rank <= 3 else UiKit.MUTED, 700)
	place.custom_minimum_size.x = 40
	r.add_child(place)
	var swatch = ColorRect.new()
	swatch.color = row["color"]
	swatch.custom_minimum_size = Vector2(12, 24)
	r.add_child(swatch)
	var name = UiKit.label(("YOU · " if you else "") + str(row["name"]), 17, Color.WHITE if row["alive"] else UiKit.MUTED, 700 if you else 600)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.custom_minimum_size.x = 90
	name.clip_text = true
	r.add_child(name)
	for value in [row["score"], row["tags"], row["mistakes"]]:
		var l = UiKit.label(str(value), 17, Color.WHITE, 600)
		l.custom_minimum_size.x = 44
		r.add_child(l)
	var status = UiKit.label(row["status"], 15, UiKit.GREEN if row["alive"] else UiKit.PINK, 700)
	status.custom_minimum_size.x = 92
	r.add_child(status)
	return chip


func on_show(_args: Dictionary) -> void:
	clear(_list)
	for row in g.standings_rows():
		_list.add_child(player_row(row))


func on_hide() -> void:
	if g.match_state.phase == g.MatchState.Phase.PAUSED and not menu.has_screen_open("pause"):
		g.resume_match()

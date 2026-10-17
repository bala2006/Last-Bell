extends "res://src/ui/screens/screen.gd"
## Match results: placement reveal, then a staged reward sequence — Bells count up,
## XP bar fills (with level-up pops), RP change and rank promotion, completed missions.

const ProfileModel = preload("res://src/core/profile_model.gd")
const StandingsScreen = preload("res://src/ui/screens/standings_screen.gd")
const Powers = preload("res://src/data/powers.gd")

var _place: Label
var _place_sub: Label
var _headline: Label
var _stats: GridContainer
var _coin_total: Label
var _breakdown: VBoxContainer
var _level: Label
var _xp_bar: ProgressBar
var _xp_label: Label
var _rank_row: HBoxContainer
var _rank_icon: Control
var _rank_name: Label
var _rp_delta: Label
var _rank_bar: ProgressBar
var _extras: VBoxContainer
var _standings: VBoxContainer
var _standings_title: Label
var _you: VBoxContainer
var _again: Button
var _home: Button
var _sequence: Tween
var _report: Dictionary = {}


func build() -> void:
	title = ""
	showcase = "wide"
	can_go_back = false
	top_bar = false
	var m = content(30, 40, 24)
	var row = UiKit.hbox(20)
	m.add_child(row)
	var left_frame = UiKit.vbox(12)
	left_frame.custom_minimum_size.x = 500
	row.add_child(left_frame)
	var summary_panel = UiKit.panel(UiKit.PANEL_SOFT, 22, 18, 1)
	summary_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_frame.add_child(summary_panel)
	var summary = ScrollContainer.new()
	summary.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	summary.size_flags_vertical = Control.SIZE_EXPAND_FILL
	summary_panel.add_child(summary)
	var left = UiKit.vbox(10)
	left.custom_minimum_size.x = 450
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.add_child(left)
	_headline = UiKit.label("", 16, UiKit.MUTED, 600)
	left.add_child(_headline)
	_place = UiKit.title_label("#1", 78, UiKit.GOLD)
	left.add_child(_place)
	_place_sub = UiKit.label("", 16, UiKit.TEXT, 500)
	_place_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(_place_sub)
	_stats = GridContainer.new()
	_stats.columns = 2
	_stats.add_theme_constant_override("h_separation", 8)
	_stats.add_theme_constant_override("v_separation", 6)
	left.add_child(_stats)
	var rewards = UiKit.panel(UiKit.DARK, 18, 14, 0)
	left.add_child(rewards)
	var rcol = UiKit.vbox(10)
	rewards.add_child(rcol)
	var coin_row = UiKit.hbox(10)
	rcol.add_child(coin_row)
	coin_row.add_child(UiKit.icon("coin", 46, UiKit.GOLD))
	_coin_total = UiKit.label("+0", 40, UiKit.GOLD, 700)
	coin_row.add_child(_coin_total)
	coin_row.add_child(UiKit.label("BELLS", 20, UiKit.TEXT, 700))
	_breakdown = UiKit.vbox(2)
	rcol.add_child(_breakdown)
	var xp_row = UiKit.hbox(10)
	rcol.add_child(xp_row)
	var lvl = Panel.new()
	lvl.custom_minimum_size = Vector2(52, 52)
	lvl.add_theme_stylebox_override("panel", UiKit.style(UiKit.BLUE.darkened(0.45), 16, 1, UiKit.CYAN, 0))
	_level = UiKit.label("1", 24, UiKit.TEXT, 700)
	_level.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lvl.add_child(_level)
	xp_row.add_child(lvl)
	var xcol = UiKit.vbox(2)
	xcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_row.add_child(xcol)
	_xp_bar = UiKit.progress(UiKit.CYAN, 14)
	xcol.add_child(_xp_bar)
	_xp_label = UiKit.label("", 15, UiKit.MUTED, 600)
	xcol.add_child(_xp_label)
	_rank_row = UiKit.hbox(10)
	rcol.add_child(_rank_row)
	_rank_icon = UiKit.icon("rank", 46, UiKit.GOLD)
	_rank_row.add_child(_rank_icon)
	var rk = UiKit.vbox(2)
	rk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rank_row.add_child(rk)
	var rk_top = UiKit.hbox(8)
	rk.add_child(rk_top)
	_rank_name = UiKit.label("ROOKIE", 20, UiKit.TEXT, 700)
	rk_top.add_child(_rank_name)
	_rp_delta = UiKit.label("", 20, UiKit.GREEN, 700)
	rk_top.add_child(_rp_delta)
	_rank_bar = UiKit.progress(UiKit.GOLD, 10)
	rk.add_child(_rank_bar)
	_extras = UiKit.vbox(6)
	left.add_child(_extras)
	left_frame.add_child(UiKit.spacer(0, 0, false))
	var buttons = UiKit.hbox(12)
	left_frame.add_child(buttons)
	_again = UiKit.button("PLAY AGAIN", UiKit.GOLD, Vector2(280, 60), "play", 23)
	_again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_again.add_theme_color_override("font_color", Color("#2a1a04"))
	_again.icon = UiKit.Icon.texture("play", 64, Color("#2a1a04"))
	_again.pressed.connect(g.play_again)
	buttons.add_child(_again)
	_home = UiKit.button("HOME", UiKit.PANEL_LIGHT, Vector2(190, 60), "home", 19)
	_home.pressed.connect(func() -> void:
		if g.network.mode != "offline":
			g.leave_room()
		else:
			menu.show_screen("home"))
	buttons.add_child(_home)
	var right = UiKit.panel(UiKit.PANEL_SOFT, 22, 16, 1)
	right.custom_minimum_size = Vector2(520, 0)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	var scol = UiKit.vbox(8)
	right.add_child(scol)
	_standings_title = UiKit.label("FINAL STANDINGS", 19, UiKit.TEXT, 600)
	scol.add_child(_standings_title)
	scol.add_child(UiKit.margin(StandingsScreen.header_row(), 0, 0, 12, 0))
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.get_v_scroll_bar().custom_minimum_size.x = 12
	scol.add_child(scroll)
	_standings = UiKit.vbox(4)
	_standings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_standings)
	_you = UiKit.vbox(0)
	scol.add_child(UiKit.margin(_you, 0, 0, 12, 0))


func on_show(args: Dictionary) -> void:
	_report = args.get("report", {})
	var rewards: Dictionary = args.get("rewards", {})
	if _sequence != null and _sequence.is_valid():
		_sequence.kill()
	var place: int = _report.get("place", 1)
	var players: int = _report.get("players", 50)
	var won: bool = _report.get("won", false)
	_headline.text = g.mode["name"]
	_place.text = "#%d" % place
	_place.add_theme_color_override("font_color", UiKit.GOLD if place == 1 else (UiKit.CYAN if place <= 3 else (UiKit.GREEN if place <= 10 else UiKit.TEXT)))
	if won:
		_place_sub.text = "VICTORY! LAST ONE STANDING!"
	elif place <= 3:
		_place_sub.text = "PODIUM FINISH! out of %d" % players
	elif place <= 10:
		_place_sub.text = "TOP 10! out of %d" % players
	else:
		_place_sub.text = "out of %d" % players
		if _report.get("winner", "") != "":
			_place_sub.text += " · %s won" % _report["winner"]
	if not _report.get("complete", true):
		_place_sub.text += " · Match still in progress"
	var pot = int(_report.get("prize_pool", 0))
	if pot > 0:
		_place_sub.text += ("\nWINNER BONUS: %s BELLS" if won else "\nEARNED BELLS KEPT. WINNER'S POOL: %s") % UiKit.format_number(pot)
	clear(_stats)
	for spec in [["tag", "%d TAGS" % _report.get("tags", 0)], ["check", "%d CHECKPOINTS" % _report.get("checkpoints", 0)], ["timer", UiKit.format_time(float(_report.get("survived", 0.0)))], ["bolt", "x%d BEST COMBO" % (1 + int(_report.get("combo_max", 0)) / 3)]]:
		_stats.add_child(UiKit.chip(spec[1], UiKit.DARK, spec[0], UiKit.CYAN, 13))
	clear(_breakdown)
	for pair in rewards.get("breakdown", []):
		if int(pair[1]) <= 0:
			continue
		var r = UiKit.hbox(8)
		var l = UiKit.label(pair[0], 16, UiKit.MUTED)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(l)
		r.add_child(UiKit.label("+%d" % pair[1], 16, UiKit.GOLD, 700))
		r.modulate.a = 0.0
		_breakdown.add_child(r)
	clear(_standings)
	clear(_you)
	_standings_title.text = "FINAL STANDINGS" if _report.get("complete", true) else "MATCH STANDINGS"
	for row in g.standings_rows():
		_standings.add_child(StandingsScreen.player_row(row))
		if row["local"]:
			_you.add_child(StandingsScreen.player_row(row))
	clear(_extras)
	_coin_total.text = "+0"
	var level_before: int = rewards.get("level_before", 1)
	_level.text = str(level_before)
	_xp_bar.value = float(rewards.get("xp_before", 0)) / ProfileModel.xp_needed(level_before)
	_xp_label.text = "+%d XP" % rewards.get("xp", 0)
	var before: Dictionary = rewards.get("rank_before", Profile.model.rank())
	var after: Dictionary = rewards.get("rank_after", Profile.model.rank())
	_rank_row.visible = rewards.get("ranked", false)
	_rank_icon.set("color", before["color"])
	_rank_name.text = before["name"]
	_rank_bar.value = before["progress"]
	_rp_delta.text = ""
	_again.disabled = g.network.mode == "client"
	_again.text = "WAIT FOR HOST" if g.network.mode == "client" else ("ROOM AGAIN" if g.network.mode == "host" else "PLAY AGAIN")
	_home.text = "HOME" if g.network.mode == "offline" else "LEAVE ROOM"
	_play_sequence(rewards, before, after)
	if not _again.disabled:
		_again.grab_focus()
	UiKit.pop(_place, 1.05, 0.3)
	Sfx.play("finish" if place > 3 else "rank_up")


func _play_sequence(rewards: Dictionary, before: Dictionary, after: Dictionary) -> void:
	var t = create_tween()
	_sequence = t
	t.tween_interval(0.6)
	for i in _breakdown.get_child_count():
		var r: Control = _breakdown.get_child(i)
		t.tween_property(r, "modulate:a", 1.0, 0.15)
		t.tween_callback(Sfx.play.bind("coin", 1.0 + i * 0.1, -4.0))
	var total: int = rewards.get("coins", 0)
	t.tween_callback(func() -> void: UiKit.count_to(_coin_total, 0, total, 1.0, "+%d", "coin"))
	t.tween_interval(1.1)
	t.tween_callback(func() -> void:
		Sfx.play("coin_big")
		UiKit.pop(_coin_total, 1.3, 0.25))
	var level = int(rewards.get("level_before", 1))
	for up: Dictionary in rewards.get("levelups", []):
		t.tween_property(_xp_bar, "value", 1.0, 0.45)
		var info = up
		var next_level = level + 1
		t.tween_callback(func() -> void:
			_level.text = str(next_level)
			UiKit.pop(_level.get_parent(), 1.6, 0.35)
			Sfx.play("level_up")
			Settings.vibrate(60)
			_xp_bar.value = 0.0
			var text = "LEVEL %d!  +%d BELLS" % [info["level"], info["coins"]]
			for id: String in info["unlocks"]:
				text += "  ·  NEW POWER: " + Powers.POWERS[id]["name"]
			_extra(text, UiKit.CYAN, "up"))
		level = next_level
	t.tween_property(_xp_bar, "value", float(Profile.model.xp()) / ProfileModel.xp_needed(Profile.model.level()), 0.5)
	if rewards.get("ranked", false):
		var delta: int = rewards.get("rp_delta", 0)
		t.tween_interval(0.2)
		t.tween_callback(func() -> void:
			_rp_delta.text = ("+%d RP" % delta) if delta >= 0 else ("%d RP" % delta)
			_rp_delta.add_theme_color_override("font_color", UiKit.GREEN if delta >= 0 else UiKit.PINK)
			UiKit.pop(_rp_delta, 1.6, 0.3))
		if after["name"] != before["name"]:
			var promoted: bool = int(after["rp"]) > int(before["rp"])
			t.tween_property(_rank_bar, "value", 1.0 if promoted else 0.0, 0.4)
			t.tween_callback(func() -> void:
				_rank_name.text = after["name"]
				_rank_icon.set("color", after["color"])
				_rank_bar.value = 0.0 if promoted else 1.0
				UiKit.pop(_rank_icon, 2.0, 0.45)
				Sfx.play("rank_up" if promoted else "rank_down")
				if promoted:
					g.fx.confetti(g.player.body.global_position + Vector3(0, 2.5, 0), 90)
					_extra("RANK UP! " + after["name"], after["color"], "rank"))
		t.tween_property(_rank_bar, "value", after["progress"], 0.5)
	for text: String in rewards.get("missions_done", []):
		t.tween_callback(func() -> void:
			Sfx.play("milestone")
			_extra("MISSION COMPLETE: " + text + " · claim it in Missions", UiKit.GREEN, "missions"))
		t.tween_interval(0.3)



func on_hide() -> void:
	if _sequence != null and _sequence.is_valid():
		_sequence.kill()


func _extra(text: String, color: Color, icon: String) -> void:
	var chip = UiKit.panel(Color(color.darkened(0.65), 0.95), 12, 10, 0)
	var row = UiKit.hbox(8)
	chip.add_child(row)
	row.add_child(UiKit.icon(icon, 22, color))
	var label = UiKit.label(text, 14, UiKit.TEXT, 500)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	_extras.add_child(chip)
	UiKit.pop(chip, 0.6, 0.3)

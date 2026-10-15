extends "res://src/ui/screens/screen.gd"
## Rank badge, RP progress, tier ladder, career stats and the weekly Recess League.
## The league is an offline ladder of seeded bot rivals; there is no online backend.

const Ranks = preload("res://src/data/ranks.gd")
const ProfileModel = preload("res://src/core/profile_model.gd")
const RIVALS := ["Hopscotch Hero", "Slide King", "Bench Boss", "Chalk Wizard", "Swing Queen", "Tag Titan", "Lunch Lord", "Recess Rex", "Bell Ringer", "Hall Pass", "Monkey Bars", "Jump Rope", "Sandbox Sam", "Kickball Kid", "Dodge Duke", "Four Square", "Tetherball", "Field Day", "Snack Attack", "Gym Class", "Pop Quiz", "Yard Duty", "Bus Line", "Show N Tell"]

var _badge: Control
var _rank_name: Label
var _rp_label: Label
var _rp_bar: ProgressBar
var _next_label: Label
var _stats: GridContainer
var _ladder: VBoxContainer
var _league: VBoxContainer
var _league_page: VBoxContainer
var _tier_page: ScrollContainer
var _you: VBoxContainer


func build() -> void:
	title = "RANKS & LEAGUE"
	showcase = "wide"
	var m = content(96, 40, 24)
	var row = UiKit.hbox(20)
	m.add_child(row)
	var left = UiKit.panel(UiKit.PANEL, 22, 22, 2)
	left.custom_minimum_size.x = 290
	row.add_child(left)
	var lcol = UiKit.vbox(10)
	left.add_child(lcol)
	_badge = UiKit.icon("rank", 72, UiKit.GOLD)
	_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lcol.add_child(_badge)
	_rank_name = UiKit.title_label("ROOKIE", 30)
	_rank_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lcol.add_child(_rank_name)
	_rp_label = UiKit.label("0 RP", 24, UiKit.GOLD, 600)
	_rp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lcol.add_child(_rp_label)
	_rp_bar = UiKit.progress(UiKit.GOLD, 10)
	lcol.add_child(_rp_bar)
	_next_label = UiKit.label("", 16, UiKit.MUTED, 500)
	_next_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lcol.add_child(_next_label)
	lcol.add_child(UiKit.spacer(0, 12))
	lcol.add_child(UiKit.label("YOUR CAREER", 17, UiKit.TEXT, 600))
	_stats = GridContainer.new()
	_stats.columns = 2
	_stats.add_theme_constant_override("h_separation", 30)
	_stats.add_theme_constant_override("v_separation", 10)
	lcol.add_child(_stats)
	var right = UiKit.panel(UiKit.PANEL, 22, 20, 2)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	var rcol = UiKit.vbox(12)
	right.add_child(rcol)
	_league_page = UiKit.vbox(10)
	_tier_page = ScrollContainer.new()
	_tier_page.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tier_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rcol.add_child(tab_bar(["Recess league", "Rank tiers"], func(i: int) -> void:
		_league_page.visible = i == 0
		_tier_page.visible = i == 1))
	rcol.add_child(_league_page)
	rcol.add_child(_tier_page)
	_tier_page.visible = false
	_league_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var note = UiKit.label("Weekly bot rivals · Offline league · Earn RP in ranked modes to climb.", 17, UiKit.MUTED, 500)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_league_page.add_child(note)
	var header = UiKit.hbox(12)
	for spec in [["PLACE", 58], ["PLAYER", 0], ["RANK", 150], ["RP", 88]]:
		var label = UiKit.label(spec[0], 14, UiKit.MUTED, 500)
		label.custom_minimum_size.x = spec[1]
		if spec[1] == 0:
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if spec[0] == "RP":
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		header.add_child(label)
	_league_page.add_child(UiKit.margin(header, 12, 0, 24, 0))
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.get_v_scroll_bar().custom_minimum_size.x = 12
	_league_page.add_child(scroll)
	_league = UiKit.vbox(4)
	_league.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_league)
	_you = UiKit.vbox(0)
	_league_page.add_child(UiKit.margin(_you, 0, 0, 12, 0))
	_ladder = UiKit.vbox(8)
	_ladder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tier_page.add_child(_ladder)


func on_show(_args: Dictionary) -> void:
	var model = Profile.model
	var rank: Dictionary = model.rank()
	_badge.set("color", rank["color"])
	_rank_name.text = rank["name"]
	_rank_name.add_theme_color_override("font_color", rank["color"])
	_rp_label.text = "%s RP" % UiKit.format_number(model.rp())
	_rp_bar.value = rank["progress"]
	(_rp_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = rank["color"]
	_next_label.text = "%d RP to the next rank" % maxi(0, int(rank["next"]) - model.rp()) if rank["tier"] < Ranks.TIERS.size() - 1 else "Top of the yard!"
	UiKit.pop(_badge, 0.6, 0.4)
	clear(_stats)
	var stats: Dictionary = model.data["stats"]
	for pair in [["Matches", stats["matches"]], ["Wins", stats["wins"]], ["Top 3", stats["top3"]], ["Top 10", stats["top10"]], ["Best place", "#%d" % stats["best_place"] if int(stats["best_place"]) > 0 else "-"], ["Best RP", model.data["best_rp"]], ["Tags", stats["tags"]], ["Bells earned", stats["coins"]]]:
		_stats.add_child(UiKit.label(pair[0], 16, UiKit.MUTED))
		var v = UiKit.label(str(pair[1]), 16, UiKit.TEXT, 700)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_stats.add_child(v)
	clear(_ladder)
	for i in range(Ranks.TIERS.size() - 1, -1, -1):
		var tier: Dictionary = Ranks.TIERS[i]
		var current: bool = i == rank["tier"]
		var chip = UiKit.panel(Color(Color(tier["color"]), 0.28) if current else Color(0, 0, 0, 0.18), 12, 8, 2 if current else 0, Color(tier["color"]))
		var row = UiKit.hbox(8)
		chip.add_child(row)
		row.add_child(UiKit.icon("rank", 24, Color(tier["color"])))
		row.add_child(UiKit.label(tier["name"], 16, UiKit.TEXT if current else UiKit.MUTED, 700))
		row.add_child(UiKit.spacer(0, 0, true))
		row.add_child(UiKit.label("%d+" % tier["min"], 14, UiKit.MUTED))
		_ladder.add_child(chip)
	clear(_league)
	clear(_you)
	var entries = league_entries(model.rp(), ProfileModel.day_number(Profile.today()) / 7)
	entries.append({"name": model.data["name"], "rp": model.rp(), "you": true})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["rp"]) > int(b["rp"]))
	for i in entries.size():
		_league.add_child(_league_row(entries[i], i + 1))
		if entries[i].get("you", false):
			_you.add_child(_league_row(entries[i], i + 1))


func _league_row(entry: Dictionary, place: int) -> Control:
	var you: bool = entry.get("you", false)
	var chip = UiKit.panel(UiKit.PANEL_LIGHT if you else UiKit.DARK, 12, 12, 2 if you else 0, UiKit.GOLD)
	chip.custom_minimum_size.y = 48
	var row = UiKit.hbox(12)
	chip.add_child(row)
	var position = UiKit.label("#%d" % place, 18, UiKit.GOLD if place <= 3 else UiKit.MUTED, 600)
	position.custom_minimum_size.x = 58
	row.add_child(position)
	var display_name = str(entry["name"])
	var name = UiKit.label(display_name + (" · YOU" if you and display_name != "YOU" else ""), 18, UiKit.TEXT, 600 if you else 500)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(name)
	var info = Ranks.info(int(entry["rp"]))
	var rank = UiKit.label(str(info["name"]), 16, info["color"], 500)
	rank.custom_minimum_size.x = 150
	row.add_child(rank)
	var points = UiKit.label(UiKit.format_number(int(entry["rp"])), 18, UiKit.TEXT, 600)
	points.custom_minimum_size.x = 88
	points.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(points)
	return chip



## Deterministic weekly rivals spread around the player's RP so the climb stays close.
static func league_entries(rp: int, week: int) -> Array[Dictionary]:
	var rng = RandomNumberGenerator.new()
	rng.seed = hash("league:%d" % week)
	var out: Array[Dictionary] = []
	for i in 19:
		var spread = rng.randf_range(-1.0, 1.0)
		var value = maxi(0, roundi(rp + spread * maxf(180.0, rp * 0.45) + rng.randf_range(-20.0, 60.0)))
		out.append({"name": RIVALS[(i + week) % RIVALS.size()], "rp": value})
	return out

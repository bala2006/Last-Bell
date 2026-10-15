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


func build() -> void:
	title = "RANKS"
	showcase = "wide"
	var m = content(96, 40, 24)
	var row = UiKit.hbox(18)
	m.add_child(row)
	var left = UiKit.panel(UiKit.PANEL, 24, 22, 2)
	left.custom_minimum_size.x = 360
	row.add_child(left)
	var lcol = UiKit.vbox(10)
	lcol.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(lcol)
	_badge = UiKit.icon("rank", 150, UiKit.GOLD)
	_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lcol.add_child(_badge)
	_rank_name = UiKit.title_label("ROOKIE", 40)
	_rank_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lcol.add_child(_rank_name)
	_rp_label = UiKit.label("0 RP", 22, UiKit.GOLD, 700)
	_rp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lcol.add_child(_rp_label)
	_rp_bar = UiKit.progress(UiKit.GOLD, 16)
	lcol.add_child(_rp_bar)
	_next_label = UiKit.label("", 15, UiKit.MUTED)
	_next_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lcol.add_child(_next_label)
	_stats = GridContainer.new()
	_stats.columns = 2
	_stats.add_theme_constant_override("h_separation", 24)
	_stats.add_theme_constant_override("v_separation", 6)
	lcol.add_child(_stats)
	var mid = UiKit.panel(UiKit.PANEL_SOFT, 24, 18, 2)
	mid.custom_minimum_size.x = 280
	row.add_child(mid)
	var mcol = UiKit.vbox(8)
	mid.add_child(mcol)
	mcol.add_child(UiKit.label("TIERS", 20, Color.WHITE, 700))
	_ladder = UiKit.vbox(6)
	mcol.add_child(_ladder)
	var right = UiKit.panel(UiKit.PANEL, 24, 18, 2)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	var rcol = UiKit.vbox(8)
	right.add_child(rcol)
	var head = UiKit.hbox(8)
	rcol.add_child(head)
	head.add_child(UiKit.icon("podium", 28, UiKit.GOLD))
	head.add_child(UiKit.label("RECESS LEAGUE · THIS WEEK", 20, Color.WHITE, 700))
	var note = UiKit.label("Offline ladder against bot rivals. Climb it by earning RP in ranked modes.", 14, UiKit.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rcol.add_child(note)
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rcol.add_child(scroll)
	_league = UiKit.vbox(4)
	_league.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_league)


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
		_stats.add_child(UiKit.label(pair[0], 15, UiKit.MUTED))
		var v = UiKit.label(str(pair[1]), 15, Color.WHITE, 700)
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
		row.add_child(UiKit.label(tier["name"], 16, Color.WHITE if current else UiKit.MUTED, 700))
		row.add_child(UiKit.spacer(0, 0, true))
		row.add_child(UiKit.label("%d+" % tier["min"], 14, UiKit.MUTED))
		_ladder.add_child(chip)
	clear(_league)
	var entries = league_entries(model.rp(), ProfileModel.day_number(Profile.today()) / 7)
	entries.append({"name": model.data["name"], "rp": model.rp(), "you": true})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["rp"]) > int(b["rp"]))
	for i in entries.size():
		var e: Dictionary = entries[i]
		var you: bool = e.get("you", false)
		var chip = UiKit.panel(Color(UiKit.GOLD, 0.25) if you else Color(0, 0, 0, 0.18), 12, 8, 2 if you else 0, UiKit.GOLD)
		var row = UiKit.hbox(10)
		chip.add_child(row)
		var place = UiKit.label("#%d" % (i + 1), 16, UiKit.GOLD if i < 3 else UiKit.MUTED, 700)
		place.custom_minimum_size.x = 44
		row.add_child(place)
		var info = Ranks.info(int(e["rp"]))
		row.add_child(UiKit.icon("rank", 22, info["color"]))
		var name = UiKit.label(("YOU · " if you else "") + str(e["name"]), 16, Color.WHITE, 700 if you else 600)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name)
		row.add_child(UiKit.label("%s RP" % UiKit.format_number(int(e["rp"])), 15, UiKit.MUTED, 600))
		_league.add_child(chip)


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

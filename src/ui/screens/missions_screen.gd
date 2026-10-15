extends "res://src/ui/screens/screen.gd"
## Daily missions, the 7-day login calendar and upcoming level rewards.

const Missions = preload("res://src/data/missions.gd")
const Powers = preload("res://src/data/powers.gd")
const ProfileModel = preload("res://src/core/profile_model.gd")

var _missions: VBoxContainer
var _calendar: HBoxContainer
var _road: HBoxContainer
var _reset_label: Label
var _xp_label: Label


func build() -> void:
	title = "MISSIONS"
	showcase = "wide"
	var m = content(96, 40, 24)
	var col = UiKit.vbox(14)
	m.add_child(col)
	var daily = UiKit.panel(UiKit.PANEL, 22, 18, 2)
	col.add_child(daily)
	var dcol = UiKit.vbox(10)
	daily.add_child(dcol)
	var head = UiKit.hbox(8)
	dcol.add_child(head)
	head.add_child(UiKit.icon("calendar", 28, UiKit.ORANGE))
	head.add_child(UiKit.label("DAILY LOGIN", 22, Color.WHITE, 700))
	_calendar = UiKit.hbox(10)
	dcol.add_child(_calendar)
	var row = UiKit.hbox(14)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(row)
	var mission_panel = UiKit.panel(UiKit.PANEL, 22, 18, 2)
	mission_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(mission_panel)
	var mcol = UiKit.vbox(10)
	mission_panel.add_child(mcol)
	var mhead = UiKit.hbox(8)
	mcol.add_child(mhead)
	mhead.add_child(UiKit.icon("missions", 28, UiKit.GREEN))
	mhead.add_child(UiKit.label("TODAY'S MISSIONS", 22, Color.WHITE, 700))
	mhead.add_child(UiKit.spacer(0, 0, true))
	_reset_label = UiKit.label("", 15, UiKit.MUTED)
	mhead.add_child(_reset_label)
	_missions = UiKit.vbox(10)
	mcol.add_child(_missions)
	var road_panel = UiKit.panel(UiKit.PANEL_SOFT, 22, 18, 2)
	road_panel.custom_minimum_size.x = 420
	row.add_child(road_panel)
	var rcol = UiKit.vbox(10)
	road_panel.add_child(rcol)
	var rhead = UiKit.hbox(8)
	rcol.add_child(rhead)
	rhead.add_child(UiKit.icon("up", 26, UiKit.CYAN))
	rhead.add_child(UiKit.label("LEVEL ROAD", 22, Color.WHITE, 700))
	_road = UiKit.hbox(8)
	rcol.add_child(_road)
	_xp_label = UiKit.label("", 15, UiKit.MUTED)
	rcol.add_child(_xp_label)


func on_show(_args: Dictionary) -> void:
	Profile.model.ensure_day(Profile.today())
	_render()


func _render() -> void:
	var model = Profile.model
	var today = Profile.today()
	var left = 86400 - int(Time.get_unix_time_from_system()) % 86400
	_reset_label.text = "New missions in %dh %dm" % [left / 3600, (left % 3600) / 60]
	clear(_calendar)
	var state: Dictionary = model.daily_state(today)
	for i in 7:
		var reward: Dictionary = Missions.DAILY[i]
		var claimed: bool = i < int(state["index"]) or (i == int(state["index"]) and not state["can_claim"] and int(state["streak"]) > 0)
		var claimable: bool = i == int(state["index"]) and state["can_claim"]
		var color = UiKit.ORANGE if claimable else (UiKit.GREEN.darkened(0.35) if claimed else UiKit.PANEL_LIGHT)
		var tile = Button.new()
		tile.custom_minimum_size = Vector2(150, 108)
		tile.disabled = not claimable
		UiKit.paint_button(tile, color)
		var tcol = UiKit.vbox(2)
		tcol.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tcol.alignment = BoxContainer.ALIGNMENT_CENTER
		tcol.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(tcol)
		var day = UiKit.label("DAY %d" % (i + 1), 14, Color.WHITE, 700)
		day.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tcol.add_child(day)
		var icon = UiKit.icon("check" if claimed else ("box" if reward.has("box") else "coin"), 36, Color.WHITE if claimed else UiKit.GOLD)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tcol.add_child(icon)
		var amount = UiKit.label("BELL BOX" if reward.has("box") else "%d" % reward["coins"], 16, Color.WHITE, 700)
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tcol.add_child(amount)
		if claimable:
			UiKit.pulse(tile, 1.05, 0.9)
			tile.pressed.connect(_claim_daily)
		_calendar.add_child(tile)
	clear(_missions)
	var list: Array = model.missions()
	for i in list.size():
		_missions.add_child(_mission_row(list[i], i))
	clear(_road)
	for level in range(model.level() + 1, model.level() + 5):
		var unlocks: Array[String] = []
		for id: String in Powers.ORDER:
			if int(Powers.POWERS[id]["unlock"]) == level:
				unlocks.append(id)
		var tile = UiKit.panel(UiKit.PANEL_LIGHT, 16, 10, 2, UiKit.CYAN if level == model.level() + 1 else Color(1, 1, 1, 0.08))
		tile.custom_minimum_size = Vector2(90, 120)
		var tcol = UiKit.vbox(4)
		tcol.alignment = BoxContainer.ALIGNMENT_CENTER
		tile.add_child(tcol)
		var lv = UiKit.label("LV %d" % level, 16, Color.WHITE, 700)
		lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tcol.add_child(lv)
		var icon = UiKit.icon(unlocks[0] if not unlocks.is_empty() else "coin", 36, Color(Powers.POWERS[unlocks[0]]["color"]) if not unlocks.is_empty() else UiKit.GOLD)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tcol.add_child(icon)
		var text = UiKit.label(Powers.POWERS[unlocks[0]]["name"] if not unlocks.is_empty() else "+%d" % Missions.level_reward(level), 14, UiKit.MUTED, 700)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tcol.add_child(text)
		_road.add_child(tile)
	var xp_needed = ProfileModel.xp_needed(model.level())
	_xp_label.text = "%d / %d XP to level %d" % [model.xp(), xp_needed, model.level() + 1]


func _mission_row(mission: Dictionary, index: int) -> Control:
	var done: bool = mission["done"]
	var claimed: bool = mission["claimed"]
	var panel = UiKit.panel(UiKit.PANEL_LIGHT if not done else Color(UiKit.GREEN, 0.18), 16, 12, 2, UiKit.GREEN if done and not claimed else Color(1, 1, 1, 0.06))
	var row = UiKit.hbox(12)
	panel.add_child(row)
	row.add_child(UiKit.icon("check" if claimed else "missions", 36, UiKit.GREEN if done else UiKit.MUTED))
	var col = UiKit.vbox(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	col.add_child(UiKit.label(mission["text"], 19, Color.WHITE, 700))
	var bar = UiKit.progress(UiKit.GREEN, 10, float(mission["goal"]))
	bar.value = mission["progress"]
	col.add_child(bar)
	col.add_child(UiKit.label("%d / %d" % [mission["progress"], mission["goal"]], 13, UiKit.MUTED))
	var action = UiKit.button("CLAIMED" if claimed else ("CLAIM  +%d" % mission["reward"] if done else "+%d" % mission["reward"]), UiKit.GOLD.darkened(0.1) if done and not claimed else UiKit.PANEL, Vector2(150, 54), "coin", 17)
	action.disabled = claimed or not done
	if done and not claimed:
		UiKit.pulse(action, 1.06, 0.8)
	action.pressed.connect(func() -> void:
		var reward: int = Profile.model.claim_mission(index)
		if reward > 0:
			Profile.commit()
			Sfx.play("buy")
			Settings.vibrate(40)
			menu.toast("+%d BELLS" % reward, UiKit.GOLD, "coin")
			_render())
	row.add_child(action)
	return panel


func _claim_daily() -> void:
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	var result: Dictionary = Profile.model.claim_daily(Profile.today(), rng)
	if result.is_empty():
		return
	Profile.commit()
	Settings.vibrate(50)
	if result.has("coins"):
		Sfx.play("buy")
		menu.toast("+%d BELLS  ·  DAY %d" % [result["coins"], int(result["index"]) + 1], UiKit.GOLD, "coin")
		_render()
	else:
		menu.show_screen("shop")
		menu.screens["shop"].reveal_free(result)

extends CanvasLayer
## In-match HUD, organised into fixed zones so the middle of the screen stays clear:
##   top-left    status card (mode, rank; points and Bells on touch) and the RULES panel
##   top-centre  players / clock / bell pill
##   top-right   minimap, alert stack and (desktop) event feed
##   bottom      points, Bells and combo (left) and powers (right) on desktop
## Bell updates appear inside the RULES panel, never over the play area.

const UiKit = preload("res://src/ui/ui_kit.gd")
const Widgets = preload("res://src/ui/widgets.gd")
const Minimap = preload("res://src/ui/minimap.gd")
const Rules = preload("res://src/data/rules.gd")
const Powers = preload("res://src/data/powers.gd")
const Balance = preload("res://src/game/match_balance.gd")
const INK := Color(0.16, 0.12, 0.31, 0.9)
const INK_SOLID := Color(0.13, 0.09, 0.26, 0.96)

var g: Node3D
var root: Control
var vignette: Widgets.Vignette
var crosshair: Widgets.Crosshair
var minimap: Minimap
var _touch = false
var _panel_width = 262.0
var _status_card: PanelContainer
var _mode_title: Label
var _mode_sub: Label
var _mode_icon: Control
var _mini_stats: HBoxContainer
var _mini_points: Label
var _mini_coins: Label
var _mini_combo: Label
var _clock_panel: Control
var _prize_chip: PanelContainer
var _prize_label: Label
var _prize_shown = 0
var _prize_value = 0.0
var _alive_label: Label
var _time_label: Label
var _bell_label: Label
var _bell_icon: Control
var _rules_panel: PanelContainer
var _rules_list: VBoxContainer
var _rule_rows = {}
var _update_box: PanelContainer
var _update_style: StyleBoxFlat
var _update_kind: Label
var _update_title: Label
var _update_desc: Label
var _update_time = 0.0
var _fresh_rule = ""
var _fresh_time = 0.0
var _next_label: Label
var _next_time: Label
var _next_bar: ProgressBar
var _objective: PanelContainer
var _objective_style: StyleBoxFlat
var _objective_label: Label
var _objective_icon: Control
var _fuse: PanelContainer
var _fuse_bar: ProgressBar
var _fuse_label: Label
var _alerts: VBoxContainer
var _alert_items = []
var _feed: VBoxContainer
var _status_panel: Control
var _points_label: Label
var _points_bar: ProgressBar
var _points_panel: Control
var _coins_chip: PanelContainer
var _combo_panel: PanelContainer
var _combo_label: Label
var _combo_bar: ProgressBar
var _actions_panel: Control
var _power_slots: Array = []
var _power_row: HBoxContainer
var _pass_hint: PanelContainer
var _countdown: Label
var _countdown_time = 0.0
var _eliminated: PanelContainer
var _spectate_label: Label
var _fps: Label
var _refresh = 0.0
var _coins_shown = 0
var _last_points = 15
var _clock = 0.0
var _red_state = "green"
var _layout_size = Vector2.ZERO


func build(game: Node3D) -> void:
	g = game
	layer = 5
	root = Control.new()
	root.name = "HUD"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiKit.theme()
	add_child(root)
	vignette = Widgets.Vignette.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(vignette)
	crosshair = Widgets.Crosshair.new()
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(crosshair)
	_build_status_card()
	_build_clock()
	_build_rules_panel()
	_build_objective()
	_build_right_column()
	_build_bottom_left()
	_build_bottom_right()
	_build_center()
	_build_eliminated()
	_layout()
	get_viewport().size_changed.connect(_layout)
	set_game_visible(false)


# ------------------------------------------------------------- builders ---

func _ink_panel(color: Color, accent: Color, radius: int, padding: int) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill = color if accent.a < 0.3 else Color(color.lerp(accent.darkened(0.55), 0.38), color.a)
	panel.add_theme_stylebox_override("panel", UiKit.sticker(fill, radius, padding, 3, UiKit.INK))
	return panel


func _place(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(c)


func _build_status_card() -> void:
	_status_card = _ink_panel(INK, UiKit.GOLD, 14, 10)
	var col = UiKit.vbox(6)
	_status_card.add_child(col)
	var row = UiKit.hbox(10)
	col.add_child(row)
	_mode_icon = UiKit.icon("crown", 26, UiKit.GOLD)
	row.add_child(_mode_icon)
	var names = UiKit.vbox(0)
	row.add_child(names)
	_mode_title = UiKit.label("SURVIVAL RECESS", 17, UiKit.TEXT, 700)
	names.add_child(_mode_title)
	_mode_sub = UiKit.label("LAST ONE STANDING", 12, UiKit.MUTED, 600)
	names.add_child(_mode_sub)
	_mini_stats = UiKit.hbox(12)
	col.add_child(_mini_stats)
	_mini_stats.add_child(UiKit.icon("crown", 18, UiKit.GOLD))
	_mini_points = UiKit.label("15", 20, UiKit.GOLD, 700)
	_mini_stats.add_child(_mini_points)
	_mini_stats.add_child(UiKit.icon("coin", 18, UiKit.GOLD))
	_mini_coins = UiKit.label("0", 18, UiKit.TEXT, 700)
	_mini_stats.add_child(_mini_coins)
	_mini_combo = UiKit.label("", 16, UiKit.ORANGE, 700)
	_mini_stats.add_child(_mini_combo)
	_place(_status_card)


func _build_clock() -> void:
	var pill = UiKit.hbox(0)
	pill.alignment = BoxContainer.ALIGNMENT_CENTER
	var left = UiKit.panel(UiKit.BLUE, 0, 8, 0)
	(left.get_theme_stylebox("panel") as StyleBoxFlat).corner_radius_top_left = 14
	(left.get_theme_stylebox("panel") as StyleBoxFlat).corner_radius_bottom_left = 14
	left.custom_minimum_size = Vector2(84, 44)
	var lrow = UiKit.hbox(6)
	lrow.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(lrow)
	lrow.add_child(UiKit.icon("users", 20, Color.WHITE))
	_alive_label = UiKit.label("50", 22, Color.WHITE, 700)
	lrow.add_child(_alive_label)
	pill.add_child(left)
	var mid = UiKit.panel(UiKit.DARK, 0, 8, 0)
	mid.custom_minimum_size = Vector2(112, 44)
	_time_label = UiKit.label("10:00", 26, Color.WHITE, 700)
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(_time_label)
	pill.add_child(mid)
	var right = UiKit.panel(UiKit.GOLD.darkened(0.08), 0, 8, 0)
	(right.get_theme_stylebox("panel") as StyleBoxFlat).corner_radius_top_right = 14
	(right.get_theme_stylebox("panel") as StyleBoxFlat).corner_radius_bottom_right = 14
	right.custom_minimum_size = Vector2(84, 44)
	var rrow = UiKit.hbox(6)
	rrow.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_child(rrow)
	_bell_icon = UiKit.icon("bell", 20, Color("#3a2408"))
	rrow.add_child(_bell_icon)
	_bell_label = UiKit.label("26", 22, Color("#3a2408"), 700)
	rrow.add_child(_bell_label)
	pill.add_child(right)
	_clock_panel = pill
	_place(pill)
	_prize_chip = PanelContainer.new()
	_prize_chip.add_theme_stylebox_override("panel", UiKit.sticker(Color("#3a1f05"), 99, 12, 3, UiKit.INK))
	var prow = UiKit.hbox(8)
	prow.alignment = BoxContainer.ALIGNMENT_CENTER
	_prize_chip.add_child(prow)
	prow.add_child(UiKit.icon("coin", 22, UiKit.GOLD))
	prow.add_child(UiKit.label("PRIZE POOL", 13, UiKit.MUTED, 700))
	_prize_label = UiKit.label("0", 22, UiKit.GOLD, 700)
	prow.add_child(_prize_label)
	_place(_prize_chip)


## The RULES side panel: header, latest bell update, one row per active rule, next bell.
func _build_rules_panel() -> void:
	_rules_panel = _ink_panel(INK, Color(1, 1, 1, 0.12), 14, 10)
	var col = UiKit.vbox(6)
	_rules_panel.add_child(col)
	var header = UiKit.hbox(6)
	col.add_child(header)
	header.add_child(UiKit.icon("bell", 14, UiKit.GOLD))
	header.add_child(UiKit.label("RULES IN PLAY", 12, UiKit.MUTED, 700))
	_update_box = PanelContainer.new()
	_update_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_update_style = UiKit.sticker(Color(0.1, 0.12, 0.2, 0.95), 12, 9, 3, UiKit.GOLD)
	_update_box.add_theme_stylebox_override("panel", _update_style)
	var ucol = UiKit.vbox(2)
	_update_box.add_child(ucol)
	_update_kind = UiKit.label("NEW RULE", 11, UiKit.GOLD, 700)
	ucol.add_child(_update_kind)
	_update_title = UiKit.label("", 19, UiKit.TEXT, 700)
	ucol.add_child(_update_title)
	_update_desc = UiKit.label("", 13, UiKit.TEXT, 500)
	_update_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ucol.add_child(_update_desc)
	_update_box.visible = false
	col.add_child(_update_box)
	_rules_list = UiKit.vbox(4)
	col.add_child(_rules_list)
	var next = UiKit.vbox(3)
	col.add_child(next)
	var nrow = UiKit.hbox(6)
	next.add_child(nrow)
	_next_label = UiKit.label("NEXT BELL", 12, UiKit.MUTED, 700)
	_next_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nrow.add_child(_next_label)
	_next_time = UiKit.label("26s", 12, UiKit.GOLD, 700)
	nrow.add_child(_next_time)
	_next_bar = UiKit.progress(UiKit.GOLD, 5, 1.0)
	next.add_child(_next_bar)
	_place(_rules_panel)


func _rule_row(rule: String) -> Dictionary:
	var info = Rules.info(rule)
	var color = Rules.color(rule)
	var panel = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb = UiKit.sticker(Color(color.darkened(0.5), 0.95), 10, 7, 3, UiKit.INK)
	sb.shadow_offset = Vector2(0, 3)
	panel.add_theme_stylebox_override("panel", sb)
	var row = UiKit.hbox(8)
	panel.add_child(row)
	var icon = UiKit.icon(info["icon"], 18 if _touch else 20, color.lightened(0.15))
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var col = UiKit.vbox(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var name_label = UiKit.label(info["short"], 15 if _touch else 16, UiKit.TEXT, 700)
	col.add_child(name_label)
	var sub = UiKit.label(info["desc"], 11 if _touch else 12, UiKit.TEXT, 500)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size.x = _panel_width - 70
	col.add_child(sub)
	_rules_list.add_child(panel)
	return {"panel": panel, "style": sb, "sub": sub, "icon": icon, "color": color}


func _build_objective() -> void:
	_objective = PanelContainer.new()
	_objective.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_objective_style = UiKit.sticker(INK_SOLID, 12, 9, 3, UiKit.RED)
	_objective.add_theme_stylebox_override("panel", _objective_style)
	var row = UiKit.hbox(8)
	_objective.add_child(row)
	_objective_icon = UiKit.icon("tag", 22, UiKit.RED)
	row.add_child(_objective_icon)
	_objective_label = UiKit.label("", 15, UiKit.TEXT, 700)
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_label.custom_minimum_size.x = 200
	row.add_child(_objective_label)
	_objective.visible = false
	_place(_objective)
	_fuse = UiKit.panel(Color("#3a1606"), 12, 8, 2, Color("#f7b32b"))
	var frow = UiKit.hbox(8)
	_fuse.add_child(frow)
	frow.add_child(UiKit.icon("potato", 22, Color("#f7b32b")))
	frow.add_child(UiKit.label("PASS IT!", 15, Color("#f7b32b"), 700))
	_fuse_bar = UiKit.progress(Color("#f7b32b"), 10, 16.0)
	_fuse_bar.custom_minimum_size.x = 150
	_fuse_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frow.add_child(_fuse_bar)
	_fuse_label = UiKit.label("10", 18, Color.WHITE, 700)
	frow.add_child(_fuse_label)
	_fuse.visible = false
	_place(_fuse)


func _build_right_column() -> void:
	minimap = Minimap.new()
	minimap.build(g)
	_place(minimap)
	_alerts = UiKit.vbox(6)
	_place(_alerts)
	_feed = UiKit.vbox(4)
	_feed.alignment = BoxContainer.ALIGNMENT_BEGIN
	_place(_feed)


func _build_bottom_left() -> void:
	var column = UiKit.vbox(8)
	var chips = UiKit.hbox(8)
	column.add_child(chips)
	_coins_chip = UiKit.chip("0", INK, "coin", UiKit.GOLD, 20)
	chips.add_child(_coins_chip)
	_combo_panel = UiKit.panel(UiKit.ORANGE, 99, 8, 0)
	var combo_col = UiKit.vbox(2)
	_combo_panel.add_child(combo_col)
	_combo_label = UiKit.label("x2 COMBO", 16, Color.WHITE, 700)
	combo_col.add_child(_combo_label)
	_combo_bar = UiKit.progress(Color.WHITE, 4, 4.0)
	combo_col.add_child(_combo_bar)
	_combo_panel.visible = false
	chips.add_child(_combo_panel)
	var panel = _ink_panel(INK, UiKit.GOLD, 14, 12)
	_points_panel = panel
	var row = UiKit.hbox(12)
	panel.add_child(row)
	row.add_child(UiKit.icon("crown", 26, UiKit.GOLD))
	var col = UiKit.vbox(2)
	row.add_child(col)
	var top = UiKit.hbox(8)
	col.add_child(top)
	_points_label = UiKit.label("15", 28, UiKit.GOLD, 700)
	top.add_child(_points_label)
	var word = UiKit.label("POINTS", 13, UiKit.TEXT, 700)
	word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(word)
	_points_bar = UiKit.progress(UiKit.GOLD, 7, 30.0)
	_points_bar.custom_minimum_size.x = 150
	col.add_child(_points_bar)
	column.add_child(panel)
	_status_panel = column
	_place(column)
	_fps = UiKit.label("", 12, UiKit.GREEN, 600, 4)
	_place(_fps)


func _build_bottom_right() -> void:
	var column = UiKit.vbox(10)
	column.alignment = BoxContainer.ALIGNMENT_END
	_pass_hint = UiKit.chip("PASS  [%s]" % Settings.binding_name("pass_potato"), Color("#c46a12"), "pass", Color.WHITE, 16)
	_pass_hint.visible = false
	_pass_hint.size_flags_horizontal = Control.SIZE_SHRINK_END
	column.add_child(_pass_hint)
	_power_row = UiKit.hbox(14)
	_power_row.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(_power_row)
	for i in 2:
		var slot = Widgets.PowerSlot.new()
		slot.custom_minimum_size = Vector2(76, 88)
		_power_row.add_child(slot)
		_power_slots.append(slot)
	_actions_panel = column
	_place(column)


func _build_center() -> void:
	_countdown = UiKit.title_label("3", 120, UiKit.GOLD)
	_countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown.visible = false
	_place(_countdown)


func _build_eliminated() -> void:
	_eliminated = UiKit.panel(INK_SOLID, 26, 24, 3, UiKit.PINK)
	var col = UiKit.vbox(10)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	_eliminated.add_child(col)
	var icon = UiKit.icon("eliminated", 56, UiKit.PINK)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(icon)
	var title = UiKit.title_label("ELIMINATED", 40, UiKit.PINK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var place = UiKit.label("#23 of 50", 26, UiKit.TEXT, 700)
	place.name = "Place"
	place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(place)
	var cause = UiKit.label("", 18, UiKit.TEXT, 700)
	cause.name = "Cause"
	cause.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(cause)
	var lost = UiKit.label("", 16, UiKit.GOLD, 600)
	lost.name = "Lost"
	lost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(lost)
	var buttons = UiKit.hbox(12)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(buttons)
	var replay = UiKit.button("PLAY AGAIN", UiKit.GOLD, Vector2(170, 56), "play")
	replay.name = "Replay"
	replay.pressed.connect(g.play_again)
	buttons.add_child(replay)
	var spectate = UiKit.button("SPECTATE", UiKit.PANEL_LIGHT, Vector2(170, 56), "users")
	spectate.pressed.connect(_spectate)
	buttons.add_child(spectate)
	var results = UiKit.button("RESULTS", UiKit.GREEN.darkened(0.15), Vector2(170, 56), "trophy")
	results.name = "Results"
	results.pressed.connect(g.leave_after_elimination)
	buttons.add_child(results)
	var keys = UiKit.label("SPACE: SPECTATE   ·   ENTER: RESULTS", 13, UiKit.MUTED, 600)
	keys.name = "Keys"
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(keys)
	_eliminated.visible = false
	root.add_child(_eliminated)
	_spectate_label = UiKit.label("", 17, UiKit.TEXT, 600, 8)
	_spectate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_spectate_label.visible = false
	_place(_spectate_label)


# ----------------------------------------------------------------- state ---

func set_game_visible(on: bool) -> void:
	root.visible = on


## Touch input yields to HUD panels that need taps (the elimination card).
func blocks_touch() -> bool:
	return _eliminated.visible


func reset() -> void:
	var mode: Dictionary = g.mode
	_touch = Settings.use_touch()
	_panel_width = 214.0 if _touch else 262.0
	_mode_title.text = mode["name"]
	_mode_icon.set("kind", mode["icon"])
	_mode_icon.set("color", Color(mode["color"]))
	_eliminated.visible = false
	_spectate_label.visible = false
	_countdown.visible = false
	_update_box.visible = false
	_update_time = 0.0
	_fresh_time = 0.0
	for item in _alert_items:
		item["node"].queue_free()
	_alert_items = []
	_coins_shown = 0
	_prize_shown = 0
	_prize_value = 0.0
	_prize_label.text = "0"
	_prize_chip.visible = not g.practice_mode
	UiKit.chip_text(_coins_chip, "0")
	_mini_coins.text = "0"
	_last_points = 15
	for child in _feed.get_children():
		child.queue_free()
	_power_row.visible = not _touch
	_status_panel.visible = not _touch
	_mini_stats.visible = _touch
	_pass_hint.visible = false
	for i in 2:
		var id: String = g.player.powers[i]
		var key = Settings.binding_name("power_%d" % (i + 1))
		_power_slots[i].setup(id, key, Color(Powers.info(id).get("color", "#ffffff")))
	vignette.it = 0.0
	vignette.red = 0.0
	vignette.amber = 0.0
	_red_state = "green"
	refresh_rules()
	_layout()


func refresh_rules() -> void:
	for child in _rules_list.get_children():
		_rules_list.remove_child(child)
		child.queue_free()
	_rule_rows = {}
	for rule: String in g.rules:
		_rule_rows[rule] = _rule_row(rule)
	_update_rule_rows()


func update(delta: float) -> void:
	_clock += delta
	if _countdown_time > 0.0:
		_countdown_time -= delta
		if _countdown_time <= 0.0:
			_countdown.visible = false
	_update_time = maxf(0.0, _update_time - delta)
	_fresh_time = maxf(0.0, _fresh_time - delta)
	if _update_box.visible and _update_time <= 0.0:
		_update_box.visible = false
		_layout()
	_update_alerts(delta)
	var pot = g.prize_pool
	if _prize_value < pot:
		_prize_value = minf(float(pot), _prize_value + maxf(40.0, (pot - _prize_value) * 4.0) * delta)
	elif _prize_value > pot:
		_prize_value = float(pot)
	if roundi(_prize_value) != _prize_shown:
		_prize_shown = roundi(_prize_value)
		_prize_label.text = UiKit.format_number(_prize_shown)
	if _eliminated.visible and not _touch and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _layout_size != root.get_viewport_rect().size:
		_layout()
	if not root.visible:
		return
	var player = g.player
	var alive: bool = g.match_state.is_alive(player.id)
	var frozen: bool = g.is_frozen()
	var red_rule: bool = g.rules.has("RED LIGHT")
	var amber: bool = red_rule and not g.red_light and g.red_timer <= 1.0 and g.hazard_recovery <= 0.0
	if g.network.mode == "client":
		var light = "red" if g.red_active() else ("amber" if amber else "green")
		if light != _red_state:
			light_changed(light)
	vignette.it = move_toward(vignette.it, 1.0 if alive and g.is_it(player.id) else 0.0, delta * 3.0)
	vignette.red = move_toward(vignette.red, 1.0 if g.red_active() else 0.0, delta * 6.0)
	vignette.amber = move_toward(vignette.amber, 1.0 if amber else 0.0, delta * 6.0)
	vignette.lava = move_toward(vignette.lava, 1.0 if g.lava_hot() and alive and player.body.global_position.y < 0.9 else (0.35 if g.lava_hot() else 0.0), delta * 3.0)
	vignette.ice = move_toward(vignette.ice, 1.0 if g.rules.has("ICE FLOOR") else 0.0, delta * 2.0)
	_update_crosshair(alive)
	_update_combo(player)
	_update_powers(player, alive)
	_update_fuse(player, alive)
	if _fresh_time > 0.0 and _rule_rows.has(_fresh_rule):
		var fresh = _rule_rows[_fresh_rule]
		var pulse = 0.5 + 0.5 * sin(_clock * 9.0)
		fresh["style"].border_color = UiKit.INK.lerp(UiKit.PAPER, pulse)
		fresh["style"].bg_color = Color(fresh["color"].darkened(0.5 - 0.2 * pulse), 0.95)
	_refresh -= delta
	if _refresh > 0.0 and delta > 0.0:
		return
	_refresh = 0.1
	var state = g.match_state
	_alive_label.text = str(state.alive_count() if not state.alive.is_empty() else g.match_count)
	var remaining: float = state.remaining()
	if g.practice_mode:
		_time_label.text = "∞"
	elif state.sudden_death:
		_time_label.text = "SUDDEN"
		_time_label.add_theme_color_override("font_color", UiKit.PINK)
	else:
		_time_label.text = UiKit.format_time(remaining)
		_time_label.add_theme_color_override("font_color", UiKit.RED if remaining < 30.0 else Color.WHITE)
	var bell_seconds = ceili(maxf(0.0, g.bell_timer))
	_bell_label.text = str(bell_seconds)
	if bell_seconds <= 5:
		_bell_icon.rotation = sin(_clock * 18.0) * 0.25
		_bell_icon.pivot_offset = _bell_icon.size * Vector2(0.5, 0.15)
	else:
		_bell_icon.rotation = 0.0
	_update_next(bell_seconds)
	_update_rule_rows()
	var rank: int = state.rank(player.id) if not state.alive.is_empty() else 1
	_mode_sub.text = ("%s  ·  #%d" % [Balance.stage(g.balance_time()), rank]) if alive else "SPECTATING  ·  %d LEFT" % state.alive_count()
	if g.practice_mode:
		_mode_sub.text = "PRESS %s TO RING THE BELL" % OS.get_keycode_string(KEY_B)
	var points: int = state.scores[player.id] if player.id < state.scores.size() else 15
	_points_label.text = str(points)
	_points_label.add_theme_color_override("font_color", UiKit.GOLD if points > 5 else UiKit.RED)
	_mini_points.text = str(points)
	_mini_points.add_theme_color_override("font_color", UiKit.GOLD if points > 5 else UiKit.RED)
	_points_bar.max_value = 15.0
	_points_bar.value = points
	if points != _last_points:
		UiKit.pop(_points_panel if not _touch else _mini_points, 1.12 if points > _last_points else 0.9, 0.25)
		_last_points = points
	if player.coins != _coins_shown:
		_coins_shown = player.coins
		UiKit.chip_text(_coins_chip, str(_coins_shown))
		_mini_coins.text = str(_coins_shown)
	_update_objective(player, alive, frozen)
	_spectate_label.visible = not alive and not _eliminated.visible
	if _spectate_label.visible:
		_spectate_label.text = "WATCHING %s   ·   %s / %s SWITCH   ·   CLICK: VIEW   ·   ENTER: RESULTS" % [g.camera_actor().display_name, Settings.binding_name("power_1"), Settings.binding_name("power_2")]
	_fps.visible = Settings.show_fps
	if _fps.visible:
		_fps.text = "%d FPS  ·  %d%%" % [Engine.get_frames_per_second(), roundi(g.get_viewport().scaling_3d_scale * 100.0)]
	_layout()


func _update_next(bell_seconds: int) -> void:
	var interval = Balance.bell_interval(g.balance_time())
	_next_bar.value = clampf(1.0 - g.bell_timer / maxf(interval, 1.0), 0.0, 1.0)
	_next_time.text = "%ds" % bell_seconds
	var soon: bool = bell_seconds <= 5
	if g.practice_mode:
		_next_label.text = "PRESS %s: RING THE BELL" % OS.get_keycode_string(KEY_B)
		_next_label.add_theme_color_override("font_color", UiKit.MUTED)
	elif soon and g.pending_rule != "":
		_next_label.text = "NEXT: " + Rules.info(g.pending_rule)["short"]
		_next_label.add_theme_color_override("font_color", Rules.color(g.pending_rule))
	elif soon and g.pending_remove != "":
		_next_label.text = "LIFTING: " + Rules.info(g.pending_remove)["short"]
		_next_label.add_theme_color_override("font_color", UiKit.GREEN)
	else:
		_next_label.text = "NEXT BELL"
		_next_label.add_theme_color_override("font_color", UiKit.MUTED)
	_next_bar.modulate = Color(1, 0.55, 0.55) if soon and int(_clock * 6.0) % 2 == 0 else Color.WHITE


## Live status lines for each rule row (red light state, potato holder, IT count).
func _update_rule_rows() -> void:
	if g == null or g.player == null:
		return
	for rule in _rule_rows:
		var row = _rule_rows[rule]
		var sub: Label = row["sub"]
		var text = Rules.info(rule)["desc"]
		var color = UiKit.TEXT
		var dynamic = false
		match rule:
			"TAG":
				var count = g.it_actors().size()
				dynamic = true
				var left = ceili(g.tag_round_timer)
				if g.network.mode == "client" and count > 0:
					left = ceili(g.it_actors()[0].tag_timer)
				if count == 0:
					text = "NEW IT IN %ds" % ceili(maxf(g.tag_break, 0.0))
					color = UiKit.GOLD
				elif g.match_state.is_alive(g.player.id) and g.is_it(g.player.id):
					text = "YOU'RE IT!  PASS IT  ·  BOOM %ds" % left
					color = UiKit.RED
				else:
					text = "%d IT  ·  BOOM in %ds" % [count, left]
					color = UiKit.RED if left <= 5 else UiKit.TEXT
			"RED LIGHT":
				dynamic = true
				if g.red_light:
					text = "RED  ·  FREEZE!"
					color = UiKit.RED
				elif g.red_timer <= 1.0 and g.hazard_recovery <= 0.0:
					text = "AMBER  ·  STOP SOON"
					color = UiKit.GOLD
				else:
					text = "GREEN  ·  KEEP MOVING"
					color = UiKit.GREEN
			"HOT POTATO":
				dynamic = true
				if g.potato_holder == g.player.id:
					text = "YOU HAVE IT!  %.1fs" % maxf(0.0, g.potato_timer)
					color = Color("#f7b32b")
				elif g.potato_holder >= 0 and g.potato_holder < g.actors.size():
					text = "%s  ·  %.1fs" % [g.actors[g.potato_holder].display_name, maxf(0.0, g.potato_timer)]
		sub.text = text
		sub.add_theme_color_override("font_color", color)
		sub.visible = dynamic or not _touch
		if rule != _fresh_rule or _fresh_time <= 0.0:
			row["style"].border_color = UiKit.INK
			row["style"].bg_color = Color(row["color"].darkened(0.5), 0.95)


func _update_crosshair(alive: bool) -> void:
	crosshair.visible = true
	var player = g.player
	crosshair.it_fraction = -1.0
	crosshair.color = Color(1, 1, 1, 0.85)
	crosshair.chevrons = []
	if not alive:
		return
	var yaw: float = g.cam.yaw
	var me: Vector3 = player.body.global_position
	if g.is_it(player.id):
		crosshair.color = UiKit.RED
		crosshair.it_fraction = clampf(player.tag_timer / Balance.tag_timeout(g.balance_time()), 0.0, 1.0)
		var prey = g.nearest_target(player)
		if prey != null:
			var d: Vector3 = prey.body.global_position - me
			crosshair.chevrons.append({"angle": wrapf(atan2(d.x, -d.z) + yaw, -PI, PI), "color": UiKit.GOLD, "strength": clampf(1.4 - d.length() / 20.0, 0.3, 1.0)})
	else:
		for it in g.it_actors():
			var d: Vector3 = it.body.global_position - me
			var distance = d.length()
			if distance < 16.0:
				crosshair.chevrons.append({"angle": wrapf(atan2(d.x, -d.z) + yaw, -PI, PI), "color": UiKit.RED, "strength": clampf(1.3 - distance / 16.0, 0.25, 1.0)})


func _update_combo(player) -> void:
	var on: bool = player.combo_multiplier() > 1 and player.combo_t > 0.0
	_combo_panel.visible = on and not _touch
	_mini_combo.visible = on and _touch
	if on:
		_combo_label.text = "x%d COMBO" % player.combo_multiplier()
		_combo_bar.value = player.combo_t
		_mini_combo.text = "x%d" % player.combo_multiplier()


func _update_powers(player, alive: bool) -> void:
	for i in 2:
		var slot = _power_slots[i]
		slot.set_state(g.powers.ready_fraction(player, i) if alive else 0.0, maxf(player.shield_t, maxf(player.magnet_t, player.sneak_t)) if player.powers[i] in ["shield", "magnet", "sneak"] else 0.0)
	_pass_hint.visible = alive and g.potato_holder == player.id and not _touch


func _update_fuse(player, alive: bool) -> void:
	var holding: bool = alive and g.potato_holder == player.id and g.rules.has("HOT POTATO")
	if _fuse.visible != holding:
		_fuse.visible = holding
		_layout()
	if holding:
		_fuse_bar.value = g.potato_timer
		_fuse_label.text = "%.1f" % maxf(0.0, g.potato_timer)
		_fuse_label.add_theme_color_override("font_color", UiKit.RED if g.potato_timer < 4.0 else UiKit.GOLD)


func _update_objective(player, alive: bool, frozen: bool) -> void:
	var text = ""
	var icon = "tag"
	var color = UiKit.TEXT
	if not alive:
		text = ""
	elif frozen:
		text = "FREEZE!  DON'T MOVE"
		icon = "red_light"
		color = UiKit.RED
	elif player.protection > 0.0 and g.match_state.elapsed > 1.0:
		text = "PROTECTED  %.1fs" % player.protection
		icon = "shield"
		color = UiKit.GREEN
	elif g.rules.has("RED LIGHT") and not g.red_light and g.red_timer <= 1.0 and g.hazard_recovery <= 0.0:
		text = "STOP SOON!  AMBER LIGHT"
		icon = "red_light"
		color = UiKit.GOLD
	elif g.potato_holder == player.id and not g.rules.has("HOT POTATO"):
		text = "PASS THE POTATO!"
		icon = "potato"
		color = Color("#f7b32b")
	elif g.lava_hot() and player.body.global_position.y < 0.9:
		text = "GET OFF THE GROUND!"
		icon = "lava"
		color = Color("#ff7b2e")
	elif player.outside_time > 0.0:
		text = "BACK INSIDE THE RING  %.1fs" % maxf(0.0, Balance.outside_grace(g.match_state.sudden_death) - player.outside_time)
		icon = "eliminated"
		color = UiKit.PINK
	elif g.rules.has("FLOOR IS LAVA") and g.hazard_recovery > 0.0:
		text = "LAVA IN %ds  ·  CLIMB NOW" % ceili(g.hazard_recovery)
		icon = "lava"
		color = Color("#ff7b2e")
	elif g.is_it(player.id):
		text = "PASS IT!  %.1fs" % maxf(0.0, player.tag_timer)
		icon = "tag"
		color = UiKit.RED
	else:
		var threat = g.nearest_it(player, 7.0)
		if threat != null:
			text = "IT IS CLOSE!  RUN!"
			icon = "dash"
			color = UiKit.RED
		elif g.opening_goal_available(player):
			var checkpoint = g.pickups.nearest_checkpoint(player.body.global_position)
			text = "CYAN CHECKPOINT  ·  +%d BELLS" % Balance.OPENING_BELLS
			if checkpoint.is_finite():
				text = "CHECKPOINT %dm  ·  +%d BELLS" % [roundi(player.body.global_position.distance_to(checkpoint)), Balance.OPENING_BELLS]
			icon = "check"
			color = UiKit.CYAN
	_objective.visible = text != ""
	if text != "":
		_objective_label.text = text
		_objective_label.add_theme_color_override("font_color", color)
		_objective_icon.set("kind", icon)
		_objective_icon.set("color", color)
		_objective_style.border_color = color


# --------------------------------------------------------------- moments ---

## Alerts stack on the right under the minimap; they never cover the centre.
func announce(title: String, sub: String, color: Color, priority := 1, icon := "") -> void:
	var life = 3.2 if priority >= 3 else 2.4
	for item in _alert_items:
		if item["title"] == title:
			item["time"] = life
			return
	if _touch:
		for item in _alert_items:
			if item["priority"] > priority:
				return
	var card = _ink_panel(INK_SOLID, color, 12, 9)
	var row = UiKit.hbox(10)
	card.add_child(row)
	if icon != "":
		var glyph = UiKit.icon(icon, 22, color)
		glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(glyph)
	var col = UiKit.vbox(0)
	row.add_child(col)
	col.add_child(UiKit.label(title, 16 if _touch else 18, color, 700))
	if sub != "" and (not _touch or priority >= 3):
		var detail = UiKit.label(sub, 12 if _touch else 13, UiKit.TEXT, 500)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.custom_minimum_size.x = 196 if _touch else 232
		col.add_child(detail)
	card.size_flags_horizontal = Control.SIZE_SHRINK_END
	_alerts.add_child(card)
	_alerts.move_child(card, 0)
	_alert_items.insert(0, {"node": card, "time": life, "priority": priority, "title": title})
	var limit = 1 if _touch else 3
	while _alert_items.size() > limit:
		var old = _alert_items.pop_back()
		old["node"].queue_free()
	UiKit.pop(card, 0.85, 0.2)
	_layout()


func _update_alerts(delta: float) -> void:
	if _alert_items.is_empty():
		return
	var keep = []
	for item in _alert_items:
		item["time"] = item["time"] - delta
		var node = item["node"]
		if item["time"] <= 0.0:
			node.queue_free()
		else:
			node.modulate.a = clampf(item["time"] / 0.35, 0.0, 1.0)
			keep.append(item)
	if keep.size() != _alert_items.size():
		_alert_items = keep
		_layout()


func show_countdown(n: int) -> void:
	_countdown.text = str(n) if n > 0 else "GO!"
	_countdown.add_theme_color_override("font_color", UiKit.GOLD if n > 0 else UiKit.GREEN)
	_countdown.visible = true
	_countdown_time = 0.7 if n <= 0 else 0.0
	UiKit.pop(_countdown, 1.2, 0.2)
	_layout()


## A bell changed the rules: the RULES panel shows the update and the new row pulses.
func bell_rang(added: String, removed: String) -> void:
	if added == "" and removed == "":
		return
	var rule = added if added != "" else removed
	var info = Rules.info(rule)
	var color = Rules.color(rule) if added != "" else UiKit.GREEN
	if added != "" and removed != "":
		_update_kind.text = "BELL  ·  NEW RULE  ·  %s LIFTED" % Rules.info(removed)["short"]
	elif added != "":
		_update_kind.text = "BELL  ·  NEW RULE"
	else:
		_update_kind.text = "BELL  ·  RULE LIFTED"
	_update_kind.add_theme_color_override("font_color", color)
	_update_title.text = rule
	_update_title.add_theme_color_override("font_color", color)
	_update_desc.text = (info["desc"] if _touch else info["tip"]) if added != "" else "Rule removed. Keep moving!"
	_update_desc.visible = true
	_update_desc.custom_minimum_size.x = _panel_width - 40
	_update_style.border_color = color
	_update_style.bg_color = Color(color.darkened(0.78), 0.95)
	_update_box.visible = true
	_update_time = 6.0
	_fresh_rule = added
	_fresh_time = 6.0 if added != "" else 0.0
	refresh_rules()
	UiKit.pop(_update_box, 1.08, 0.25)
	if not _touch and removed != "" and added != "":
		feed(removed + " lifted", UiKit.GREEN)
	_layout()


func light_changed(state: String) -> void:
	_red_state = state
	match state:
		"amber":
			announce("STOP SOON!", "Amber light", UiKit.GOLD, 1, "red_light")
		"red":
			announce("RED LIGHT!", "FREEZE! Moving now costs a point.", UiKit.RED, 3, "red_light")
			vignette.flash = 0.6
			vignette.flash_color = UiKit.RED
			Settings.vibrate(40)
		"green":
			announce("GREEN LIGHT!", "GO GO GO!", UiKit.GREEN, 1, "red_light")
	_update_rule_rows()


func red_caught() -> void:
	vignette.hurt = 1.0
	announce("YOU MOVED!", "-1 point for moving on red.", UiKit.RED, 4, "close")


func you_are_it(by_name: String) -> void:
	vignette.flash = 0.8
	vignette.flash_color = UiKit.RED
	announce("YOU'RE IT!", ("%s tagged you! " % by_name if by_name != "" else "") + "Tag someone before your timer runs out.", UiKit.RED, 3, "tag")


func you_tagged(name: String) -> void:
	announce("TAGGED " + name + "!", "+2 Bells. Now get away!", UiKit.GREEN, 2, "check")


func penalty(reason: String, points: int) -> void:
	vignette.hurt = 1.0
	var detail = "-1 point  ·  %d left. Checkpoints restore +3." % points
	if points == 0:
		detail = "Eliminated. Your earned Bells are kept."
	announce(reason, detail, UiKit.PINK, 3, "eliminated")
	feed("%s  ·  %d POINTS LEFT" % [reason, points], UiKit.PINK)


func checkpoint(points: int) -> void:
	announce("CHECKPOINT" if points < 15 else "MAX POINTS", "%d / 15 points" % points, UiKit.CYAN, 1, "check")


func combo_up(multiplier: int) -> void:
	if not _touch:
		_combo_panel.visible = true
		UiKit.pop(_combo_panel, 1.5, 0.3)
	toast("x%d BELL COMBO!" % multiplier, UiKit.ORANGE, "bolt")


func milestone(n: int) -> void:
	var text = "FINAL TWO!" if n == 2 else "TOP %d!" % n
	announce(text, "You're still standing. Keep it up!", UiKit.GOLD, 2, "trophy")
	vignette.flash = 0.6
	vignette.flash_color = UiKit.GOLD


func power_used(slot: int) -> void:
	_power_slots[slot].pressed_flash = 1.0


func power_denied(slot: int, reason: String) -> void:
	_power_slots[slot].denied_flash = 1.0
	if reason == "red light":
		toast("Powers are frozen on red!", UiKit.RED, "red_light")
	elif reason == "airborne":
		toast("POGO needs solid ground", UiKit.MUTED, "pogo")


func show_eliminated(place: int, total: int) -> void:
	(_eliminated.find_child("Place", true, false) as Label).text = "#%d of %d" % [place, total]
	(_eliminated.find_child("Cause", true, false) as Label).text = g.player.last_penalty
	(_eliminated.find_child("Lost", true, false) as Label).text = "Training rewards are capped at 30 Bells." if g.practice_mode else "YOU KEEP %s COLLECTED BELLS\nThe separate %s Bell pool goes to the winner." % [UiKit.format_number(g.player.coins), UiKit.format_number(g.prize_pool)]
	(_eliminated.find_child("Lost", true, false) as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	(_eliminated.find_child("Lost", true, false) as Label).custom_minimum_size.x = 360
	_eliminated.visible = true
	_eliminated.process_mode = Node.PROCESS_MODE_ALWAYS
	(_eliminated.find_child("Replay", true, false) as Control).visible = g.network.mode == "offline"
	(_eliminated.find_child("Results", true, false) as Button).text = "RESULTS" if g.network.mode == "offline" else "LEAVE & RESULTS"
	(_eliminated.find_child("Keys", true, false) as Label).text = "SPACE: SPECTATE   ·   ENTER: RESULTS" if g.network.mode == "offline" else "SPACE: SPECTATE   ·   ENTER: LEAVE & RESULTS"
	(_eliminated.find_child("Replay" if g.network.mode == "offline" else "Results", true, false) as Control).grab_focus()
	_layout()
	UiKit.pop(_eliminated, 0.6, 0.35)
	vignette.hurt = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Squid-style elimination notice: bib number, name and what went into the pot.
func player_out(a, place: int, forfeited: int) -> void:
	var number: String = g.player_number(a)
	var pot = "  ·  +%s TO THE POOL" % UiKit.format_number(forfeited) if forfeited > 0 else ""
	if a.is_player:
		feed("PLAYER %s (YOU) ELIMINATED  ·  #%d%s" % [number, place, pot], UiKit.PINK)
	else:
		feed("PLAYER %s %s ELIMINATED%s" % [number, a.display_name, pot], UiKit.MUTED)
	if forfeited > 0:
		UiKit.pop(_prize_chip, 1.18, 0.3)
	var left: int = g.match_state.alive_count()
	if left == 2 and g.match_state.is_alive(g.player.id) and not g.practice_mode:
		announce("FINAL TWO", "Winner takes %s Bells!" % UiKit.format_number(g.prize_pool), UiKit.GOLD, 3, "trophy")


func feed(text: String, color := Color("#a9b6d3")) -> void:
	if _touch:
		return
	var chip = UiKit.chip(text, Color(0.03, 0.05, 0.11, 0.7), "", color, 14)
	chip.size_flags_horizontal = Control.SIZE_SHRINK_END
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feed.add_child(chip)
	_feed.move_child(chip, 0)
	UiKit.fade_in(chip, 0.2)
	while _feed.get_child_count() > 4:
		var old = _feed.get_child(_feed.get_child_count() - 1)
		_feed.remove_child(old)
		old.queue_free()
	var tween = chip.create_tween()
	tween.tween_interval(4.5)
	tween.tween_property(chip, "modulate:a", 0.0, 0.5)
	tween.tween_callback(chip.queue_free)
	_layout()


func toast(text: String, color: Color, icon := "") -> void:
	if _touch:
		announce(text, "", color, 1, icon)
	else:
		feed(text, color)


func coin_pop(world_position: Vector3, amount: int) -> void:
	_coins_shown = g.player.coins
	UiKit.chip_text(_coins_chip, str(_coins_shown))
	_mini_coins.text = str(_coins_shown)
	UiKit.pop(_coins_chip if not _touch else _mini_coins, 1.08, 0.15)


func _spectate() -> void:
	_eliminated.visible = false
	if not Settings.use_touch():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ---------------------------------------------------------------- layout ---

func _fit(c: Control) -> Vector2:
	c.reset_size()
	return c.size


func _layout() -> void:
	if root == null:
		return
	var view = root.get_viewport_rect().size
	_layout_size = view
	var left = 16.0
	var right = 16.0
	if Settings.is_mobile():
		var safe = DisplayServer.get_display_safe_area()
		var screen = DisplayServer.screen_get_size()
		if screen.x > 0 and safe.size.x > 0:
			left += safe.position.x * view.x / screen.x
			right += (screen.x - safe.end.x) * view.x / screen.x
	var top = 14.0
	var gap = 8.0
	# Left column: status card, RULES panel, objective, fuse.
	_status_card.custom_minimum_size.x = _panel_width
	_rules_panel.custom_minimum_size.x = _panel_width
	var y = top
	_fit(_status_card)
	_status_card.position = Vector2(left, y)
	y += _status_card.size.y + gap
	_fit(_rules_panel)
	_rules_panel.position = Vector2(left, y)
	y += _rules_panel.size.y + gap
	# On touch the run button sits above the joystick; keep the column clear of it.
	var limit = view.y - (300.0 if _touch else 170.0)
	var extras = []
	if _objective.visible:
		extras.append(_objective)
	if _fuse.visible:
		extras.append(_fuse)
	var pill = _fit(_clock_panel)
	_clock_panel.position = Vector2((view.x - pill.x) * 0.5, top)
	var prize = _fit(_prize_chip)
	_prize_chip.position = Vector2((view.x - prize.x) * 0.5, top + pill.y + 6.0)
	var below_pill = _prize_chip.position.y + (prize.y + gap if _prize_chip.visible else 0.0)
	for c in extras:
		var size = _fit(c)
		if y + size.y <= limit:
			c.position = Vector2(left, y)
			y += size.y + gap
		else:
			c.position = Vector2((view.x - size.x) * 0.5, below_pill)
			below_pill += size.y + gap
	# Right column: minimap, alerts, feed.
	var map_size = 128.0 if _touch else 172.0
	minimap.custom_minimum_size = Vector2(map_size, map_size)
	minimap.size = minimap.custom_minimum_size
	minimap.position = Vector2(view.x - right - map_size, top)
	var ry = top + map_size + 26.0
	var alerts = _fit(_alerts)
	_alerts.position = Vector2(view.x - right - alerts.x, ry)
	ry += alerts.y + (gap if alerts.y > 0.0 else 0.0)
	_feed.visible = not _touch
	var feed_size = _fit(_feed)
	_feed.position = Vector2(view.x - right - feed_size.x, ry)
	# Bottom corners (desktop).
	var status = _fit(_status_panel)
	_status_panel.position = Vector2(left, view.y - status.y - 16.0)
	var actions = _fit(_actions_panel)
	_actions_panel.position = Vector2(view.x - right - actions.x, view.y - actions.y - 18.0)
	var fps = _fit(_fps)
	_fps.position = Vector2((view.x - fps.x) * 0.5, view.y - fps.y - 4.0)
	# Centre: only the pre-match countdown and the elimination card.
	_eliminated.position = (view - _fit(_eliminated)) * 0.5
	_countdown.position = (view - _fit(_countdown)) * 0.5
	var spectate = _fit(_spectate_label)
	_spectate_label.position = Vector2((view.x - spectate.x) * 0.5, view.y - spectate.y - 28.0)

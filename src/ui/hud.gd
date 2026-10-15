extends CanvasLayer
## In-match HUD. Everything a player needs to read the current rules at a glance:
## active/next rule chips, bell countdown, IT and red-light state, potato fuse,
## points, Bells, combo, powers, minimap, feed and big moment banners.

const UiKit = preload("res://src/ui/ui_kit.gd")
const Widgets = preload("res://src/ui/widgets.gd")
const Minimap = preload("res://src/ui/minimap.gd")
const Rules = preload("res://src/data/rules.gd")
const Powers = preload("res://src/data/powers.gd")
const Balance = preload("res://src/game/match_balance.gd")

var g: Node3D
var root: Control
var vignette: Widgets.Vignette
var crosshair: Widgets.Crosshair
var minimap: Minimap
var _mode_title: Label
var _mode_sub: Label
var _mode_icon: Control
var _alive_label: Label
var _time_label: Label
var _bell_label: Label
var _bell_icon: Control
var _rules_row: HBoxContainer
var _next_chip: PanelContainer
var _points_label: Label
var _points_bar: ProgressBar
var _points_panel: Control
var _coins_chip: PanelContainer
var _combo_panel: PanelContainer
var _combo_label: Label
var _combo_bar: ProgressBar
var _power_slots: Array = []
var _power_row: HBoxContainer
var _pass_hint: PanelContainer
var _light: Control
var _light_lamps: Array[ColorRect] = []
var _objective: PanelContainer
var _objective_label: Label
var _objective_icon: Control
var _fuse: PanelContainer
var _fuse_bar: ProgressBar
var _fuse_label: Label
var _banner: PanelContainer
var _banner_title: Label
var _banner_sub: Label
var _banner_icon: Control
var _banner_time = 0.0
var _banner_priority = 0
var _rule_card: PanelContainer
var _countdown: Label
var _feed: VBoxContainer
var _eliminated: PanelContainer
var _spectate_label: Label
var _fps: Label
var _refresh = 0.0
var _coins_shown = 0
var _last_points = 15
var _clock = 0.0
var _red_state = "green"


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
	_build_top_left()
	_build_top_center()
	_build_top_right()
	_build_bottom_left()
	_build_bottom_right()
	_build_center()
	_build_eliminated()
	set_game_visible(false)


func _anchor(c: Control, preset: int, offset: Vector2) -> void:
	root.add_child(c)
	c.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE)
	match preset:
		Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT, Control.PRESET_CENTER_RIGHT:
			c.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		Control.PRESET_CENTER_TOP, Control.PRESET_CENTER_BOTTOM, Control.PRESET_CENTER:
			c.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_:
			c.grow_horizontal = Control.GROW_DIRECTION_END
	match preset:
		Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT, Control.PRESET_CENTER_BOTTOM:
			c.grow_vertical = Control.GROW_DIRECTION_BEGIN
		Control.PRESET_CENTER, Control.PRESET_CENTER_LEFT, Control.PRESET_CENTER_RIGHT:
			c.grow_vertical = Control.GROW_DIRECTION_BOTH
		_:
			c.grow_vertical = Control.GROW_DIRECTION_END
	c.position += offset


# ---------------------------------------------------------------- layout ---

func _build_top_left() -> void:
	var panel = UiKit.panel(UiKit.PANEL_SOFT, 18, 12, 2)
	var row = UiKit.hbox(12)
	panel.add_child(row)
	_mode_icon = UiKit.icon("crown", 40, UiKit.GOLD)
	row.add_child(_mode_icon)
	var col = UiKit.vbox(0)
	row.add_child(col)
	_mode_title = UiKit.label("SURVIVAL RECESS", 22, UiKit.TEXT, 700)
	col.add_child(_mode_title)
	_mode_sub = UiKit.label("LAST ONE STANDING", 14, UiKit.MUTED, 600)
	col.add_child(_mode_sub)
	_anchor(panel, Control.PRESET_TOP_LEFT, Vector2(20, 18))
	_fps = UiKit.label("", 14, UiKit.GREEN, 600, 6)
	_anchor(_fps, Control.PRESET_TOP_LEFT, Vector2(24, 92))


func _build_top_center() -> void:
	var column = UiKit.vbox(8)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	var pill = UiKit.hbox(0)
	pill.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(pill)
	var left = UiKit.panel(UiKit.BLUE, 0, 10, 0)
	(left.get_theme_stylebox("panel") as StyleBoxFlat).corner_radius_top_left = 16
	(left.get_theme_stylebox("panel") as StyleBoxFlat).corner_radius_bottom_left = 16
	left.custom_minimum_size = Vector2(92, 50)
	var lrow = UiKit.hbox(6)
	lrow.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(lrow)
	lrow.add_child(UiKit.icon("users", 24, Color.WHITE))
	_alive_label = UiKit.label("50", 26, Color.WHITE, 700)
	lrow.add_child(_alive_label)
	pill.add_child(left)
	var mid = UiKit.panel(Color("#121c38"), 0, 10, 0)
	mid.custom_minimum_size = Vector2(124, 50)
	_time_label = UiKit.label("10:00", 30, Color.WHITE, 700)
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(_time_label)
	pill.add_child(mid)
	var right = UiKit.panel(UiKit.GOLD.darkened(0.08), 0, 10, 0)
	(right.get_theme_stylebox("panel") as StyleBoxFlat).corner_radius_top_right = 16
	(right.get_theme_stylebox("panel") as StyleBoxFlat).corner_radius_bottom_right = 16
	right.custom_minimum_size = Vector2(92, 50)
	var rrow = UiKit.hbox(6)
	rrow.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_child(rrow)
	_bell_icon = UiKit.icon("bell", 24, Color("#3a2408"))
	rrow.add_child(_bell_icon)
	_bell_label = UiKit.label("26", 26, Color("#3a2408"), 700)
	rrow.add_child(_bell_label)
	pill.add_child(right)
	_rules_row = UiKit.hbox(6)
	_rules_row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(_rules_row)
	_anchor(column, Control.PRESET_CENTER_TOP, Vector2(0, 14))


func _build_top_right() -> void:
	var column = UiKit.vbox(10)
	column.alignment = BoxContainer.ALIGNMENT_END
	var top = UiKit.hbox(10)
	top.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(top)
	_light = _build_traffic_light()
	top.add_child(_light)
	minimap = Minimap.new()
	minimap.build(g)
	top.add_child(minimap)
	_feed = UiKit.vbox(4)
	_feed.alignment = BoxContainer.ALIGNMENT_BEGIN
	_feed.custom_minimum_size.x = 260
	column.add_child(_feed)
	_anchor(column, Control.PRESET_TOP_RIGHT, Vector2(-18, 16))


func _build_traffic_light() -> Control:
	var panel = UiKit.panel(Color("#151a2c"), 14, 8, 2, Color(1, 1, 1, 0.15))
	var col = UiKit.vbox(6)
	panel.add_child(col)
	for color in [UiKit.RED, UiKit.GOLD, UiKit.GREEN]:
		var lamp = ColorRect.new()
		lamp.custom_minimum_size = Vector2(28, 28)
		lamp.color = Color(color, 0.18)
		lamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(lamp)
		_light_lamps.append(lamp)
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	panel.visible = false
	return panel


func _build_bottom_left() -> void:
	var column = UiKit.vbox(8)
	var chips = UiKit.hbox(8)
	column.add_child(chips)
	_coins_chip = UiKit.chip("0", UiKit.PANEL_SOFT, "coin", UiKit.GOLD, 22)
	chips.add_child(_coins_chip)
	_combo_panel = UiKit.panel(UiKit.ORANGE, 99, 10, 0)
	var combo_col = UiKit.vbox(2)
	_combo_panel.add_child(combo_col)
	_combo_label = UiKit.label("x2 COMBO", 18, Color.WHITE, 700)
	combo_col.add_child(_combo_label)
	_combo_bar = UiKit.progress(Color.WHITE, 5, 4.0)
	combo_col.add_child(_combo_bar)
	_combo_panel.visible = false
	chips.add_child(_combo_panel)
	var panel = UiKit.panel(UiKit.PANEL, 18, 14, 2)
	_points_panel = panel
	var row = UiKit.hbox(12)
	panel.add_child(row)
	row.add_child(UiKit.icon("crown", 40, UiKit.GOLD))
	var col = UiKit.vbox(2)
	row.add_child(col)
	var top = UiKit.hbox(8)
	col.add_child(top)
	_points_label = UiKit.label("15", 38, UiKit.GOLD, 700)
	top.add_child(_points_label)
	var word = UiKit.label("POINTS", 18, UiKit.TEXT, 700)
	word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(word)
	_points_bar = UiKit.progress(UiKit.GOLD, 8, 30.0)
	_points_bar.custom_minimum_size.x = 150
	col.add_child(_points_bar)
	column.add_child(panel)
	_anchor(column, Control.PRESET_BOTTOM_LEFT, Vector2(20, -390 if Settings.use_touch() else -20))


func _build_bottom_right() -> void:
	var column = UiKit.vbox(10)
	column.alignment = BoxContainer.ALIGNMENT_END
	_pass_hint = UiKit.chip("PASS  [%s]" % Settings.binding_name("pass_potato"), Color("#c46a12"), "pass", Color.WHITE, 18)
	_pass_hint.visible = false
	_pass_hint.size_flags_horizontal = Control.SIZE_SHRINK_END
	column.add_child(_pass_hint)
	_power_row = UiKit.hbox(14)
	_power_row.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(_power_row)
	for i in 2:
		var slot = Widgets.PowerSlot.new()
		slot.custom_minimum_size = Vector2(80, 92)
		_power_row.add_child(slot)
		_power_slots.append(slot)
	_anchor(column, Control.PRESET_BOTTOM_RIGHT, Vector2(-24, -22))


func _build_center() -> void:
	_banner = UiKit.panel(Color(0.05, 0.08, 0.18, 0.9), 22, 18, 3, UiKit.GOLD)
	var row = UiKit.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner.add_child(row)
	_banner_icon = UiKit.icon("bell", 52, UiKit.GOLD)
	row.add_child(_banner_icon)
	var col = UiKit.vbox(0)
	row.add_child(col)
	_banner_title = UiKit.title_label("RECESS!", 40)
	col.add_child(_banner_title)
	_banner_sub = UiKit.label("", 18, UiKit.TEXT, 500)
	_banner_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner_sub.custom_minimum_size.x = 380
	col.add_child(_banner_sub)
	_banner.visible = false
	_anchor(_banner, Control.PRESET_CENTER_TOP, Vector2(0, 150))
	_rule_card = UiKit.panel(Color(0.05, 0.08, 0.18, 0.94), 28, 26, 4, UiKit.GOLD)
	_rule_card.visible = false
	_rule_card.custom_minimum_size = Vector2(440, 0)
	_anchor(_rule_card, Control.PRESET_CENTER, Vector2(0, -40))
	_countdown = UiKit.title_label("3", 140, UiKit.GOLD)
	_countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown.visible = false
	_anchor(_countdown, Control.PRESET_CENTER, Vector2(0, -60))
	_objective = UiKit.panel(Color(0.05, 0.08, 0.18, 0.78), 99, 12, 2)
	var orow = UiKit.hbox(8)
	orow.alignment = BoxContainer.ALIGNMENT_CENTER
	_objective.add_child(orow)
	_objective_icon = UiKit.icon("tag", 24, UiKit.RED)
	orow.add_child(_objective_icon)
	_objective_label = UiKit.label("", 20, UiKit.TEXT, 700)
	orow.add_child(_objective_label)
	_objective.visible = false
	_anchor(_objective, Control.PRESET_CENTER, Vector2(0, 92))
	_fuse = UiKit.panel(Color("#3a1606"), 99, 12, 3, Color("#f7b32b"))
	var frow = UiKit.hbox(10)
	_fuse.add_child(frow)
	frow.add_child(UiKit.icon("potato", 30, Color("#f7b32b")))
	_fuse_bar = UiKit.progress(Color("#f7b32b"), 14, 16.0)
	_fuse_bar.custom_minimum_size.x = 220
	_fuse_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frow.add_child(_fuse_bar)
	_fuse_label = UiKit.label("10", 24, Color.WHITE, 700)
	frow.add_child(_fuse_label)
	_fuse.visible = false
	_anchor(_fuse, Control.PRESET_CENTER_BOTTOM, Vector2(0, -130))


func _build_eliminated() -> void:
	_eliminated = UiKit.panel(Color(0.05, 0.08, 0.18, 0.94), 26, 24, 3, UiKit.PINK)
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
	var buttons = UiKit.hbox(12)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(buttons)
	var spectate = UiKit.button("SPECTATE", UiKit.PANEL_LIGHT, Vector2(170, 56), "users")
	spectate.pressed.connect(func() -> void:
		_eliminated.visible = false
		if not Settings.use_touch():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)
	buttons.add_child(spectate)
	var results = UiKit.button("RESULTS", UiKit.GREEN.darkened(0.15), Vector2(170, 56), "trophy")
	results.pressed.connect(func() -> void: g.leave_after_elimination())
	buttons.add_child(results)
	_eliminated.visible = false
	_anchor(_eliminated, Control.PRESET_CENTER, Vector2.ZERO)
	_spectate_label = UiKit.label("", 18, UiKit.TEXT, 600, 8)
	_spectate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_spectate_label.visible = false
	_anchor(_spectate_label, Control.PRESET_CENTER_BOTTOM, Vector2(0, -28))


# ----------------------------------------------------------------- state ---

func set_game_visible(on: bool) -> void:
	root.visible = on


## Touch input yields to HUD panels that need taps (the elimination card).
func blocks_touch() -> bool:
	return _eliminated.visible


func reset() -> void:
	var mode: Dictionary = g.mode
	_mode_title.text = mode["name"]
	_mode_icon.set("kind", mode["icon"])
	_mode_icon.set("color", Color(mode["color"]))
	_eliminated.visible = false
	_spectate_label.visible = false
	_banner.visible = false
	_rule_card.visible = false
	_countdown.visible = false
	_coins_shown = 0
	UiKit.chip_text(_coins_chip, "0")
	_last_points = 15
	for child in _feed.get_children():
		child.queue_free()
	var touch_on: bool = Settings.use_touch()
	_power_row.visible = not touch_on
	_pass_hint.visible = false
	for i in 2:
		var id: String = g.player.powers[i]
		var key = Settings.binding_name("power_%d" % (i + 1))
		_power_slots[i].setup(id, key, Color(Powers.info(id).get("color", "#ffffff")))
	vignette.it = 0.0
	vignette.red = 0.0
	vignette.amber = 0.0
	_red_state = "green"


func refresh_rules() -> void:
	for child in _rules_row.get_children():
		child.queue_free()
	for rule: String in g.rules:
		var info = Rules.info(rule)
		var chip = UiKit.chip(info["short"], Color(Rules.color(rule), 0.9).darkened(0.35), info["icon"], Color.WHITE, 16)
		_rules_row.add_child(chip)
	_next_chip = UiKit.chip("NEXT", Color(0.05, 0.08, 0.18, 0.85), "bell", UiKit.GOLD, 16)
	_next_chip.visible = false
	_rules_row.add_child(_next_chip)


func update(delta: float) -> void:
	_clock += delta
	_banner_time = maxf(0.0, _banner_time - delta)
	if _banner.visible and _banner_time <= 0.0:
		_banner.visible = false
		_banner_priority = 0
	if not root.visible:
		return
	var player = g.player
	var alive: bool = g.match_state.is_alive(player.id)
	var frozen: bool = g.is_frozen()
	var red_rule: bool = g.rules.has("RED LIGHT")
	var amber: bool = red_rule and not g.red_light and g.red_timer <= 1.0 and g.hazard_recovery <= 0.0
	vignette.it = move_toward(vignette.it, 1.0 if alive and g.is_it(player.id) else 0.0, delta * 3.0)
	vignette.red = move_toward(vignette.red, 1.0 if g.red_active() else 0.0, delta * 6.0)
	vignette.amber = move_toward(vignette.amber, 1.0 if amber else 0.0, delta * 6.0)
	vignette.lava = move_toward(vignette.lava, 1.0 if g.lava_hot() and alive and player.body.global_position.y < 0.9 else (0.35 if g.lava_hot() else 0.0), delta * 3.0)
	vignette.ice = move_toward(vignette.ice, 1.0 if g.rules.has("ICE FLOOR") else 0.0, delta * 2.0)
	_update_crosshair(alive)
	_update_combo(player)
	_update_powers(player, alive)
	_update_light(red_rule, amber)
	_update_fuse(player, alive)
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
	_update_next_chip(bell_seconds)
	var rank: int = state.rank(player.id) if not state.alive.is_empty() else 1
	_mode_sub.text = ("YOU'RE #%d  ·  %d LEFT" % [rank, state.alive_count()]) if alive else "SPECTATING  ·  %d LEFT" % state.alive_count()
	if g.practice_mode:
		_mode_sub.text = "PRESS %s TO RING THE BELL" % OS.get_keycode_string(KEY_B)
	var points: int = state.scores[player.id] if player.id < state.scores.size() else 15
	_points_label.text = str(points)
	_points_label.add_theme_color_override("font_color", UiKit.GOLD if points > 5 else UiKit.RED)
	_points_bar.max_value = maxf(30.0, points)
	_points_bar.value = points
	if points != _last_points:
		UiKit.pop(_points_panel, 1.12 if points > _last_points else 0.9, 0.25)
		_last_points = points
	if player.coins != _coins_shown and not _coin_flying:
		_coins_shown = player.coins
		UiKit.chip_text(_coins_chip, str(_coins_shown))
	_update_objective(player, alive, frozen)
	_spectate_label.visible = not alive and not _eliminated.visible
	if _spectate_label.visible:
		_spectate_label.text = "WATCHING %s   ·   %s / %s SWITCH   ·   CLICK: VIEW" % [g.camera_actor().display_name, Settings.binding_name("power_1"), Settings.binding_name("power_2")]
	_fps.visible = Settings.show_fps
	if _fps.visible:
		_fps.text = "%d FPS · %d%%" % [Engine.get_frames_per_second(), roundi(g.get_viewport().scaling_3d_scale * 100.0)]


var _coin_flying = false


func _update_next_chip(bell_seconds: int) -> void:
	if _next_chip == null:
		return
	var show: bool = bell_seconds <= 5 and (g.pending_rule != "" or g.pending_remove != "")
	_next_chip.visible = show
	if not show:
		return
	var text = ""
	if g.pending_rule != "":
		text = "NEXT: %s  %d" % [Rules.info(g.pending_rule)["short"], bell_seconds]
		_next_chip.add_theme_stylebox_override("panel", UiKit.style(Rules.color(g.pending_rule).darkened(0.1), 99, 2, Color.WHITE, 10))
	else:
		text = "LIFTING: %s  %d" % [Rules.info(g.pending_remove)["short"], bell_seconds]
		_next_chip.add_theme_stylebox_override("panel", UiKit.style(UiKit.GREEN.darkened(0.2), 99, 2, Color.WHITE, 10))
	UiKit.chip_text(_next_chip, text)
	_next_chip.pivot_offset = _next_chip.size * 0.5
	_next_chip.scale = Vector2.ONE * (1.0 + 0.06 * absf(sin(_clock * 6.0)))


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
	_combo_panel.visible = on
	if on:
		_combo_label.text = "x%d COMBO" % player.combo_multiplier()
		_combo_bar.value = player.combo_t


func _update_powers(player, alive: bool) -> void:
	for i in 2:
		var slot = _power_slots[i]
		slot.set_state(g.powers.ready_fraction(player, i) if alive else 0.0, maxf(player.shield_t, maxf(player.magnet_t, player.sneak_t)) if player.powers[i] in ["shield", "magnet", "sneak"] else 0.0)
	_pass_hint.visible = alive and g.potato_holder == player.id and not Settings.use_touch()


func _update_light(red_rule: bool, amber: bool) -> void:
	_light.visible = red_rule
	if not red_rule:
		return
	var red: bool = g.red_light
	var blink = fmod(_clock, 0.4) < 0.24
	_light_lamps[0].color = Color(UiKit.RED, 1.0 if red else 0.18)
	_light_lamps[1].color = Color(UiKit.GOLD, (1.0 if blink else 0.4) if amber else 0.18)
	_light_lamps[2].color = Color(UiKit.GREEN, 1.0 if not red and not amber else 0.18)


func _update_fuse(player, alive: bool) -> void:
	var holding: bool = alive and g.potato_holder == player.id and g.rules.has("HOT POTATO")
	_fuse.visible = holding
	if holding:
		_fuse_bar.value = g.potato_timer
		_fuse_label.text = "%.1f" % maxf(0.0, g.potato_timer)
		var urgent: bool = g.potato_timer < 4.0
		_fuse.position.x = (root.size.x - _fuse.size.x) * 0.5 + (sin(_clock * 50.0) * 3.0 if urgent else 0.0)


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
	elif g.is_it(player.id):
		text = "YOU'RE IT!  TAG SOMEONE  %ds" % ceili(player.tag_timer)
		icon = "tag"
		color = UiKit.RED
	elif g.potato_holder == player.id:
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
	else:
		var threat = g.nearest_it(player, 7.0)
		if threat != null:
			text = "IT IS CLOSE! RUN!"
			icon = "dash"
			color = UiKit.RED
	_objective.visible = text != ""
	if text != "":
		_objective_label.text = text
		_objective_label.add_theme_color_override("font_color", color)
		_objective_icon.set("kind", icon)
		_objective_icon.set("color", color)


# --------------------------------------------------------------- moments ---

func announce(title: String, sub: String, color: Color, priority := 1, icon := "") -> void:
	if _banner.visible and _banner_time > 0.0 and priority < _banner_priority:
		return
	_banner_title.text = title
	_banner_title.add_theme_color_override("font_color", color)
	_banner_sub.text = sub
	_banner_sub.visible = sub != ""
	_banner_icon.visible = icon != ""
	if icon != "":
		_banner_icon.set("kind", icon)
		_banner_icon.set("color", color)
	_banner.add_theme_stylebox_override("panel", UiKit.style(Color(0.05, 0.08, 0.18, 0.92), 22, 3, color, 18))
	_banner.visible = true
	_banner_time = 2.2
	_banner_priority = priority
	await get_tree().process_frame
	_banner.position.x = (root.size.x - _banner.size.x) * 0.5
	UiKit.pop(_banner, 0.7, 0.3)


func show_countdown(n: int) -> void:
	if n <= 0:
		_countdown.text = "GO!"
		_countdown.add_theme_color_override("font_color", UiKit.GREEN)
		_countdown.visible = true
		UiKit.pop(_countdown, 1.6, 0.35)
		var tween = _countdown.create_tween()
		tween.tween_property(_countdown, "modulate:a", 0.0, 0.5).set_delay(0.4)
		tween.tween_callback(func() -> void:
			_countdown.visible = false
			_countdown.modulate.a = 1.0)
		return
	_countdown.text = str(n)
	_countdown.add_theme_color_override("font_color", UiKit.GOLD)
	_countdown.modulate.a = 1.0
	_countdown.visible = true
	UiKit.pop(_countdown, 1.8, 0.35)


func bell_rang(added: String, removed: String) -> void:
	vignette.flash = 1.0
	vignette.flash_color = Color("#fff2c0")
	if added == "" and removed == "":
		return
	for child in _rule_card.get_children():
		child.queue_free()
	var col = UiKit.vbox(8)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	_rule_card.add_child(col)
	var rule = added if added != "" else removed
	var info = Rules.info(rule)
	var color = Rules.color(rule) if added != "" else UiKit.GREEN
	var big_icon = UiKit.icon(info["icon"], 84, color)
	big_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(big_icon)
	var kicker = UiKit.label("NEW RULE!" if added != "" else "RULE LIFTED!", 20, UiKit.MUTED, 700)
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(kicker)
	var name = UiKit.title_label(rule, 46, color)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(name)
	var desc = UiKit.label(info["desc"] if added != "" else "One less thing to worry about. Grab a checkpoint!", 20, UiKit.TEXT, 600)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.x = 400
	col.add_child(desc)
	if added != "" and info["tip"] != "":
		var tip = UiKit.label("TIP: " + info["tip"], 16, UiKit.CYAN, 600)
		tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip.custom_minimum_size.x = 400
		col.add_child(tip)
	if added != "" and removed != "":
		var lifted = UiKit.label("Lifted: " + removed, 15, UiKit.GREEN, 600)
		lifted.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(lifted)
	_rule_card.add_theme_stylebox_override("panel", UiKit.style(Color(0.05, 0.08, 0.18, 0.94), 28, 4, color, 24))
	_rule_card.visible = true
	_rule_card.modulate.a = 1.0
	await get_tree().process_frame
	_rule_card.size = _rule_card.get_combined_minimum_size()
	_rule_card.position = (root.size - _rule_card.size) * 0.5 + Vector2(0, -40)
	UiKit.pop(_rule_card, 0.4, 0.4)
	var tween = _rule_card.create_tween()
	tween.tween_interval(2.4)
	tween.tween_property(_rule_card, "position", Vector2((root.size.x - _rule_card.size.x) * 0.5, 70.0), 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(_rule_card, "scale", Vector2.ONE * 0.2, 0.3)
	tween.parallel().tween_property(_rule_card, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func() -> void:
		_rule_card.visible = false
		_rule_card.scale = Vector2.ONE)


func light_changed(state: String) -> void:
	_red_state = state
	match state:
		"amber":
			announce("GET READY TO STOP!", "Amber light", UiKit.GOLD, 1, "red_light")
		"red":
			announce("RED LIGHT!", "FREEZE! Moving now costs a point.", UiKit.RED, 3, "red_light")
			vignette.flash = 0.6
			vignette.flash_color = UiKit.RED
			Settings.vibrate(40)
		"green":
			announce("GREEN LIGHT!", "GO GO GO!", UiKit.GREEN, 1, "red_light")


func red_caught() -> void:
	vignette.hurt = 1.0
	announce("YOU MOVED!", "-1 point for moving on red.", UiKit.RED, 4, "close")


func you_are_it(by_name: String) -> void:
	vignette.flash = 0.8
	vignette.flash_color = UiKit.RED
	announce("YOU'RE IT!", ("%s tagged you! " % by_name if by_name != "" else "") + "Tag someone before your timer runs out. No tag-backs!", UiKit.RED, 3, "tag")


func you_tagged(name: String) -> void:
	announce("TAGGED " + name + "!", "+2 Bells. Now get away!", UiKit.GREEN, 2, "check")


func penalty(reason: String, points: int) -> void:
	vignette.hurt = 1.0
	announce(reason, "-1 point  ·  %d left. Grab a checkpoint for +3." % points, UiKit.PINK, 3, "eliminated")


func checkpoint(points: int) -> void:
	announce("+3 CHECKPOINT", "%d points" % points, UiKit.CYAN, 1, "check")


func combo_up(multiplier: int) -> void:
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
	_eliminated.visible = true
	UiKit.pop(_eliminated, 0.6, 0.35)
	vignette.hurt = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func feed(text: String, color := UiKit.MUTED) -> void:
	var chip = UiKit.chip(text, Color(0.05, 0.08, 0.18, 0.72), "", color, 15)
	chip.size_flags_horizontal = Control.SIZE_SHRINK_END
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


func toast(text: String, color: Color, icon := "") -> void:
	var chip = UiKit.chip(text, Color(color.darkened(0.45), 0.92), icon, Color.WHITE, 18)
	root.add_child(chip)
	await get_tree().process_frame
	chip.position = Vector2((root.size.x - chip.size.x) * 0.5, root.size.y * 0.5 + 140)
	UiKit.pop(chip, 0.6, 0.25)
	var tween = chip.create_tween()
	tween.tween_property(chip, "position:y", chip.position.y - 40.0, 1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(chip, "modulate:a", 0.0, 0.4).set_delay(0.9)
	tween.tween_callback(chip.queue_free)


## Coins fly from the pickup's screen position into the Bells counter.
func coin_pop(world_position: Vector3, amount: int) -> void:
	var camera: Camera3D = g.camera
	if camera.is_position_behind(world_position):
		return
	var from = camera.unproject_position(world_position)
	var to = _coins_chip.global_position + Vector2(20, _coins_chip.size.y * 0.5)
	var count = clampi(amount, 1, 5)
	_coin_flying = true
	for i in count:
		var coin = UiKit.icon("coin", 30, UiKit.GOLD)
		root.add_child(coin)
		coin.position = from + Vector2(randf_range(-14, 14), randf_range(-14, 14))
		var mid = from.lerp(to, 0.5) + Vector2(randf_range(-60, 60), -90.0)
		var tween = coin.create_tween()
		var start = coin.position
		tween.tween_method(func(t: float) -> void:
			coin.position = start.lerp(mid, t).lerp(mid.lerp(to, t), t)
			coin.scale = Vector2.ONE * lerpf(1.2, 0.7, t), 0.0, 1.0, 0.45 + i * 0.06).set_trans(Tween.TRANS_SINE)
		tween.tween_callback(func() -> void:
			coin.queue_free()
			_coins_shown = g.player.coins
			UiKit.chip_text(_coins_chip, str(_coins_shown))
			UiKit.pop(_coins_chip, 1.2, 0.18)
			if i == count - 1:
				_coin_flying = false)

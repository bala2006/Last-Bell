extends CanvasLayer
## Owns every menu screen, the shared top bar (back, title, level, Bells, settings),
## screen history, toasts and transitions. The game talks to menus only through this.

const UiKit = preload("res://src/ui/ui_kit.gd")
const SCREENS := {
	"home": preload("res://src/ui/screens/home_screen.gd"),
	"play": preload("res://src/ui/screens/play_screen.gd"),
	"lobby": preload("res://src/ui/screens/lobby_screen.gd"),
	"shop": preload("res://src/ui/screens/shop_screen.gd"),
	"locker": preload("res://src/ui/screens/locker_screen.gd"),
	"ranks": preload("res://src/ui/screens/ranks_screen.gd"),
	"missions": preload("res://src/ui/screens/missions_screen.gd"),
	"settings": preload("res://src/ui/screens/settings_screen.gd"),
	"pause": preload("res://src/ui/screens/pause_screen.gd"),
	"standings": preload("res://src/ui/screens/standings_screen.gd"),
	"results": preload("res://src/ui/screens/results_screen.gd"),
}

var g: Node3D
var root: Control
var screens: Dictionary = {}
var current = ""
var _history: Array[String] = []
var _top: Control
var _back: Button
var _title: Label
var _coins: PanelContainer
var _level: PanelContainer
var _settings: Button
var _toasts: VBoxContainer
var _shade: ColorRect


func build(game: Node3D) -> void:
	g = game
	layer = 10
	root = Control.new()
	root.name = "Menus"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiKit.theme()
	add_child(root)
	_shade = ColorRect.new()
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.material = _side_gradient()
	root.add_child(_shade)
	for id: String in SCREENS:
		var screen: Control = SCREENS[id].new()
		screen.name = id.capitalize()
		root.add_child(screen)
		screen.setup(self, game)
		screen.visible = false
		screens[id] = screen
	_build_top_bar()
	_toasts = UiKit.vbox(8)
	_toasts.alignment = BoxContainer.ALIGNMENT_END
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toasts)
	_toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	_toasts.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toasts.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toasts.position.y -= 110
	Profile.changed.connect(_refresh_top)
	get_viewport().size_changed.connect(_layout_chrome)
	_layout_chrome()
	hide_all()


## Soft left-side darkening so menu text stays readable over the bright yard.
func _side_gradient() -> ShaderMaterial:
	var shader = Shader.new()
	shader.code = """
shader_type canvas_item;
void fragment() {
	float left = (1.0 - smoothstep(0.32, 0.72, UV.x)) * 0.78;
	float top = (1.0 - smoothstep(0.0, 0.2, UV.y)) * 0.34;
	float bottom = smoothstep(0.78, 1.0, UV.y) * 0.22;
	COLOR = vec4(0.055, 0.04, 0.10, max(max(left, top), bottom));
}
"""
	var material = ShaderMaterial.new()
	material.shader = shader
	return material


func _build_top_bar() -> void:
	_top = MarginContainer.new()
	_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_top.add_theme_constant_override("margin_left", 32)
	_top.add_theme_constant_override("margin_right", 32)
	_top.add_theme_constant_override("margin_top", 18)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_top)
	var row = UiKit.hbox(12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.add_child(row)
	_back = UiKit.button("", UiKit.PANEL, Vector2(52, 52), "back", 20)
	_back.tooltip_text = "Go back"
	_back.pressed.connect(func() -> void:
		Sfx.play("back")
		back())
	row.add_child(_back)
	_title = UiKit.title_label("", 30)
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_title)
	row.add_child(UiKit.spacer(0, 0, true))
	_level = UiKit.chip("LV 1", UiKit.PANEL, "star", UiKit.GREEN, 18)
	row.add_child(_level)
	_coins = UiKit.chip("0", UiKit.PANEL, "coin", UiKit.GOLD, 20)
	row.add_child(_coins)
	_settings = UiKit.button("", UiKit.PANEL, Vector2(52, 52), "gear", 20)
	_settings.tooltip_text = "Settings"
	_settings.pressed.connect(func() -> void: show_screen("settings"))
	row.add_child(_settings)


func _refresh_top() -> void:
	UiKit.chip_text(_coins, UiKit.format_number(Profile.model.coins()))
	UiKit.chip_text(_level, "LV %d" % Profile.model.level())


func safe_insets() -> Vector4:
	if not Settings.is_mobile():
		return Vector4.ZERO
	var safe = DisplayServer.get_display_safe_area()
	var screen_size = DisplayServer.screen_get_size()
	if screen_size.x <= 0 or screen_size.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		return Vector4.ZERO
	var view = root.get_viewport_rect().size
	return Vector4(safe.position.x * view.x / screen_size.x, safe.position.y * view.y / screen_size.y, (screen_size.x - safe.end.x) * view.x / screen_size.x, (screen_size.y - safe.end.y) * view.y / screen_size.y)


func _layout_chrome() -> void:
	var safe = safe_insets()
	_top.add_theme_constant_override("margin_left", 32 + ceili(safe.x))
	_top.add_theme_constant_override("margin_right", 32 + ceili(safe.z))
	_top.add_theme_constant_override("margin_top", 18 + ceili(safe.y))


# -------------------------------------------------------------- navigation ---

func show_screen(id: String, args := {}, remember := true) -> void:
	if not screens.has(id):
		return
	if current != "" and current != id:
		screens[current].on_hide()
		screens[current].visible = false
		var remember_previous: bool = remember and (not screens[id].overlay or id == "settings")
		if remember_previous:
			if _history.is_empty() or _history.back() != current:
				_history.append(current)
	if id == "home":
		_history.clear()
	current = id
	var screen: Control = screens[id]
	visible = true
	screen.visible = true
	screen.on_show(args)
	var in_match: bool = g.match_state.phase in [g.MatchState.Phase.PLAYING, g.MatchState.Phase.PAUSED]
	g.hud.set_game_visible(false)
	_shade.visible = not in_match
	_top.visible = screen.top_bar and id not in ["pause", "standings"]
	_back.visible = screen.can_go_back and id != "home"
	_title.text = screen.title
	_coins.visible = not in_match
	_level.visible = not in_match
	_settings.visible = id not in ["settings", "results"] and not in_match
	_refresh_top()
	_layout_chrome()
	if not in_match:
		g.set_showcase(screen.showcase)
	screen.modulate.a = 0.0
	screen.create_tween().tween_property(screen, "modulate:a", 1.0, 0.18)


func back() -> void:
	if current == "settings" and g.match_state.phase in [g.MatchState.Phase.PLAYING, g.MatchState.Phase.PAUSED]:
		show_screen("pause", {}, false)
		return
	if current == "standings":
		var paused: bool = g.match_state.phase == g.MatchState.Phase.PAUSED
		hide_all()
		if paused:
			g.resume_match()
		return
	if current == "pause":
		g.resume_match()
		return
	if current == "lobby":
		g.leave_room()
		return
	var target = "home"
	while not _history.is_empty():
		var candidate: String = _history.pop_back()
		if candidate != current and candidate not in ["results", "lobby"]:
			target = candidate
			break
	show_screen(target, {}, false)


func hide_all() -> void:
	if current != "" and screens.has(current):
		screens[current].on_hide()
	for screen in screens.values():
		screen.visible = false
	current = ""
	_history.clear()
	visible = false
	g.hud.set_game_visible(g.match_state.phase in [g.MatchState.Phase.PLAYING, g.MatchState.Phase.PAUSED])


func is_blocking() -> bool:
	return visible and current != ""


func has_screen_open(id: String) -> bool:
	return current == id


func _unhandled_input(event: InputEvent) -> void:
	if not visible or current == "":
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B):
		if current != "home" and screens[current].can_go_back:
			Sfx.play("back")
			back()
			get_viewport().set_input_as_handled()


# ------------------------------------------------------------- shortcuts ---

func show_pause() -> void:
	show_screen("pause", {}, false)


func show_standings() -> void:
	show_screen("standings", {}, false)


func show_results(report: Dictionary, rewards: Dictionary) -> void:
	_history.clear()
	show_screen("results", {"report": report, "rewards": rewards}, false)


func show_lobby(code: String, names: PackedStringArray, capacity: int, host: bool) -> void:
	show_screen("lobby", {"code": code, "names": names, "capacity": capacity, "host": host})


func show_connecting() -> void:
	show_screen("lobby", {"connecting": true})


func show_error(message: String) -> void:
	show_screen("play", {"error": message}, false)


func toast(text: String, color := UiKit.GOLD, icon := "") -> void:
	var chip = UiKit.chip(text, Color(color.darkened(0.45), 0.95), icon, Color.WHITE, 20)
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_toasts.add_child(chip)
	UiKit.pop(chip, 0.6, 0.25)
	while _toasts.get_child_count() > 3:
		_toasts.get_child(0).queue_free()
	var tween = chip.create_tween()
	tween.tween_interval(2.0)
	tween.tween_property(chip, "modulate:a", 0.0, 0.35)
	tween.tween_callback(chip.queue_free)

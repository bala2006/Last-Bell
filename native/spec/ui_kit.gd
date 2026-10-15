extends RefCounted
## Last Bell UI kit: palette, Fredoka font weights, theme, styled widgets and tween juice.

const Icon = preload("res://src/ui/icon.gd")
const FONT_PATH := "res://assets/fonts/Fredoka.ttf"

const BG := Color("#1b1433")
const PANEL := Color(0.16, 0.12, 0.31, 0.95)
const PANEL_SOFT := Color(0.16, 0.12, 0.31, 0.84)
const PANEL_LIGHT := Color("#3d3172")
const DARK := Color("#130d28")
const INK := Color("#0b0718")
const PAPER := Color("#fff4dc")
const GOLD := Color("#ffcf3a")
const ORANGE := Color("#ff8a2a")
const RED := Color("#ff4a6b")
const BLUE := Color("#4a8dff")
const GREEN := Color("#35e08a")
const CYAN := Color("#3fe3ff")
const PURPLE := Color("#a77bff")
const PINK := Color("#ff7ac3")
const TEXT := Color("#fff8ec")
const MUTED := Color("#beb2de")

static var _fonts: Dictionary = {}
static var _theme: Theme


static func font(weight := 600) -> Font:
	if _fonts.has(weight):
		return _fonts[weight]
	var base: Font = ThemeDB.fallback_font
	if ResourceLoader.exists(FONT_PATH):
		base = load(FONT_PATH)
	var variation = FontVariation.new()
	variation.base_font = base
	variation.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	_fonts[weight] = variation
	return variation


static func style(color: Color, radius := 16, border := 0, border_color := Color(1, 1, 1, 0.1), padding := 12) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	s.border_color = border_color
	s.content_margin_left = padding
	s.content_margin_right = padding
	s.content_margin_top = padding * 0.6
	s.content_margin_bottom = padding * 0.6
	s.anti_aliasing = true
	return s


## Sticker card: solid ink outline and a hard ink drop shadow. Accent colours replace the
## outline; faint default borders become ink so every card shares the same silhouette.
static func sticker(color: Color, radius := 14, padding := 12, border := 3, border_color := INK) -> StyleBoxFlat:
	var s = style(color, radius, maxi(border, 3), border_color if border_color.a > 0.3 else INK, padding)
	s.shadow_color = Color(INK, 0.85 * color.a)
	s.shadow_size = 1
	s.shadow_offset = Vector2(0, 5)
	return s


## Chunky sticker button: ink outline with a thick ink lip that compresses when pressed.
static func button_style(color: Color, pressed := false, radius := 16) -> StyleBoxFlat:
	var s = style(color, radius, 3, INK, 18)
	s.border_width_bottom = 3 if pressed else 8
	s.content_margin_top = 10 + (5 if pressed else 0)
	s.content_margin_bottom = 7
	s.shadow_color = Color(INK, 0.8)
	s.shadow_size = 0 if pressed else 1
	s.shadow_offset = Vector2(0, 4)
	return s


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t = Theme.new()
	t.default_font = font(600)
	t.default_font_size = 20
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_outline_color", "Label", INK)
	t.set_constant("outline_size", "Label", 4)
	t.set_stylebox("panel", "PanelContainer", sticker(PANEL, 18, 16))
	t.set_stylebox("panel", "Panel", sticker(PANEL, 18, 16))
	for state in ["normal", "hover", "focus", "disabled"]:
		var c = PANEL_LIGHT.lightened(0.12 if state == "hover" else 0.0)
		if state == "disabled":
			c = PANEL_LIGHT.darkened(0.3)
		var s = button_style(c)
		if state == "focus":
			s.border_color = GOLD
			s.set_border_width_all(3)
			s.border_width_bottom = 8
		t.set_stylebox(state, "Button", s)
	t.set_stylebox("pressed", "Button", button_style(PANEL_LIGHT, true))
	t.set_font("font", "Button", font(700))
	t.set_font_size("font_size", "Button", 22)
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_outline_color", "Button", INK)
	t.set_constant("outline_size", "Button", 5)
	t.set_color("font_hover_color", "Button", TEXT)
	t.set_color("font_pressed_color", "Button", TEXT)
	t.set_color("font_focus_color", "Button", TEXT)
	t.set_color("font_disabled_color", "Button", MUTED.darkened(0.3))
	var edit = style(DARK, 12, 3, INK, 14)
	t.set_stylebox("normal", "LineEdit", edit)
	var edit_focus = edit.duplicate() as StyleBoxFlat
	edit_focus.border_color = GOLD
	t.set_stylebox("focus", "LineEdit", edit_focus)
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("font_placeholder_color", "LineEdit", MUTED.darkened(0.2))
	t.set_font_size("font_size", "LineEdit", 20)
	var track = style(DARK, 8, 0, Color.TRANSPARENT, 0)
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	t.set_stylebox("slider", "HSlider", track)
	var fill = style(GOLD, 8, 0, Color.TRANSPARENT, 0)
	fill.content_margin_top = 5
	fill.content_margin_bottom = 5
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	var knob = _circle_texture(30, Color.WHITE, GOLD.darkened(0.3))
	t.set_icon("grabber", "HSlider", knob)
	t.set_icon("grabber_highlight", "HSlider", knob)
	t.set_stylebox("background", "ProgressBar", style(INK, 8, 2, INK, 0))
	t.set_stylebox("fill", "ProgressBar", style(GOLD, 8, 0, Color.TRANSPARENT, 0))
	var bar = style(Color(1, 1, 1, 0.25), 6, 0, Color.TRANSPARENT, 0)
	t.set_stylebox("grabber", "VScrollBar", bar)
	t.set_stylebox("grabber_highlight", "VScrollBar", style(Color(1, 1, 1, 0.4), 6, 0, Color.TRANSPARENT, 0))
	t.set_stylebox("grabber_pressed", "VScrollBar", style(GOLD, 6, 0, Color.TRANSPARENT, 0))
	var scroll_bg = style(Color(0, 0, 0, 0.18), 6, 0, Color.TRANSPARENT, 0)
	scroll_bg.content_margin_left = 6
	scroll_bg.content_margin_right = 6
	t.set_stylebox("scroll", "VScrollBar", scroll_bg)
	t.set_stylebox("grabber", "HScrollBar", bar)
	t.set_stylebox("scroll", "HScrollBar", scroll_bg)
	t.set_stylebox("panel", "TooltipPanel", sticker(DARK, 10, 10, 3, GOLD))
	_theme = t
	return t


static func _circle_texture(size: int, color: Color, rim: Color) -> ImageTexture:
	var image = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var c = size * 0.5
	for y in size:
		for x in size:
			var d = Vector2(x + 0.5, y + 0.5).distance_to(Vector2(c, c))
			var a = clampf(c - d, 0.0, 1.0)
			image.set_pixel(x, y, Color(rim if d > c - 3.0 else color, a))
	return ImageTexture.create_from_image(image)


# --------------------------------------------------------------- widgets ---

static func label(text: String, size := 20, color := TEXT, weight := 600, outline := 0) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline <= 0 and size >= 15:
		outline = clampi(roundi(size * 0.2), 3, 9)
	l.add_theme_constant_override("outline_size", outline)
	l.add_theme_color_override("font_outline_color", INK)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func icon(kind: String, size := 28.0, color := TEXT) -> Control:
	var i: Control = Icon.new()
	i.set("kind", kind)
	i.set("color", color)
	i.custom_minimum_size = Vector2(size, size)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


static func button(text: String, color := PANEL_LIGHT, min_size := Vector2(0, 58), icon_kind := "", font_size := 22) -> Button:
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", font_size)
	paint_button(b, color)
	if icon_kind != "":
		b.icon = Icon.texture(icon_kind, 64, TEXT)
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", int(font_size * 1.3))
		b.add_theme_constant_override("h_separation", 10)
	b.button_down.connect(func() -> void: squash(b, 0.94))
	b.button_up.connect(func() -> void: squash(b, 1.0))
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		Settings.vibrate(12))
	return b


static func paint_button(b: Button, color: Color) -> void:
	b.add_theme_stylebox_override("normal", button_style(color))
	b.add_theme_stylebox_override("hover", button_style(color.lightened(0.1)))
	b.add_theme_stylebox_override("pressed", button_style(color, true))
	var focus = button_style(color.lightened(0.05))
	focus.set_border_width_all(3)
	focus.border_width_bottom = 8
	focus.border_color = PAPER
	b.add_theme_stylebox_override("focus", focus)
	b.add_theme_stylebox_override("disabled", button_style(color.darkened(0.45).lerp(Color("#3a4058"), 0.5)))


static func squash(c: Control, target: float) -> void:
	c.pivot_offset = c.size * 0.5
	var tween = c.create_tween()
	tween.tween_property(c, "scale", Vector2.ONE * target, 0.08).set_trans(Tween.TRANS_QUAD)


static func panel(color := PANEL, radius := 20, padding := 16, border := 2, border_color := Color(1, 1, 1, 0.08)) -> PanelContainer:
	var p = PanelContainer.new()
	p.add_theme_stylebox_override("panel", sticker(color, radius, padding, border, border_color))
	return p


static func hbox(separation := 10) -> HBoxContainer:
	var b = HBoxContainer.new()
	b.add_theme_constant_override("separation", separation)
	return b


static func vbox(separation := 10) -> VBoxContainer:
	var b = VBoxContainer.new()
	b.add_theme_constant_override("separation", separation)
	return b


static func margin(child: Control, left := 0, top := 0, right := 0, bottom := 0) -> MarginContainer:
	var m = MarginContainer.new()
	m.add_theme_constant_override("margin_left", left)
	m.add_theme_constant_override("margin_top", top)
	m.add_theme_constant_override("margin_right", right)
	m.add_theme_constant_override("margin_bottom", bottom)
	m.add_child(child)
	return m


static func spacer(width := 0.0, height := 0.0, expand := false) -> Control:
	var c = Control.new()
	c.custom_minimum_size = Vector2(width, height)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if expand:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


static func progress(color := GOLD, height := 14.0, max_value := 1.0) -> ProgressBar:
	var p = ProgressBar.new()
	p.show_percentage = false
	p.max_value = max_value
	p.step = 0.0
	p.custom_minimum_size.y = height
	p.add_theme_stylebox_override("background", style(Color(INK, 0.85), int(height * 0.5), 2, INK, 0))
	p.add_theme_stylebox_override("fill", style(color, int(height * 0.5), 0, Color.TRANSPARENT, 0))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Rounded pill with an icon and text, e.g. the coin counter.
static func chip(text: String, color := PANEL, icon_kind := "", icon_color := GOLD, size := 20) -> PanelContainer:
	var p = panel(color, 99, 10, 0)
	var row = hbox(6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(row)
	if icon_kind != "":
		row.add_child(icon(icon_kind, size * 1.15, icon_color))
	var l = label(text, size, TEXT, 700)
	l.name = "Text"
	row.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func chip_text(chip_node: Control, text: String) -> void:
	var l = chip_node.find_child("Text", true, false) as Label
	if l != null:
		l.text = text


static func title_label(text: String, size := 44, color := TEXT) -> Label:
	var l = label(text, size, color, 700, 10)
	l.add_theme_color_override("font_shadow_color", Color(INK, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 6)
	return l


# ----------------------------------------------------------------- juice ---

static func pop(c: CanvasItem, from := 0.6, duration := 0.32) -> void:
	if c is Control:
		(c as Control).pivot_offset = (c as Control).size * 0.5
	c.set("scale", Vector2.ONE * from)
	var tween = c.create_tween()
	tween.tween_property(c, "scale", Vector2.ONE, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func fade_in(c: CanvasItem, duration := 0.25, delay := 0.0) -> void:
	c.modulate.a = 0.0
	var tween = c.create_tween()
	tween.tween_property(c, "modulate:a", 1.0, duration).set_delay(delay)


## Fades a control in while sliding it from `offset` to its resting position. Inside a
## Container the resting position is only known after the container sorts (the first time a
## screen opens it is still 0,0), so wait one frame, then hand layout back to the container.
static func slide_in(c: Control, offset := Vector2(0, 40), duration := 0.35, delay := 0.0) -> void:
	fade_in(c, duration, delay)


## Ticks a label's number up from `from` to `to` with a rising coin sound.
static func count_to(l: Label, from: int, to: int, duration := 1.0, template := "%d", sound := "") -> Tween:
	var tween = l.create_tween()
	var last = [from]
	tween.tween_method(func(v: float) -> void:
		var n = roundi(v)
		l.text = template % n
		if sound != "" and n != last[0] and absi(n - last[0]) >= maxi(1, absi(to - from) / 18):
			Sfx.play(sound, 1.0 + clampf(float(n - from) / maxf(1.0, float(to - from)), 0.0, 1.0) * 0.5, -6.0)
			last[0] = n, float(from), float(to), duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return tween


static func pulse(c: CanvasItem, amount := 1.08, duration := 0.6) -> Tween:
	if c is Control:
		(c as Control).pivot_offset = (c as Control).size * 0.5
	var tween = c.create_tween().set_loops()
	tween.tween_property(c, "scale", Vector2.ONE * amount, duration * 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_property(c, "scale", Vector2.ONE, duration * 0.5).set_trans(Tween.TRANS_SINE)
	return tween


static func format_number(n: int) -> String:
	var s = str(absi(n))
	var out = ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out


static func format_time(seconds: float) -> String:
	var s = maxi(0, ceili(seconds))
	return "%d:%02d" % [s / 60, s % 60]

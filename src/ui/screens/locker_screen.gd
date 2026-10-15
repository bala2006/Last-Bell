extends "res://src/ui/screens/screen.gd"
## Locker: equip owned cosmetics, choose and upgrade two powers, and set your look.

const Catalog = preload("res://src/data/catalog.gd")
const Powers = preload("res://src/data/powers.gd")
const ItemThumb = preload("res://src/ui/item_thumb.gd")
const MatchNetwork = preload("res://src/net/match_network.gd")

const TABS := ["OUTFITS", "HATS", "BACKPACKS", "TRAILS", "POWERS", "LOOK"]
const SLOTS := ["outfit", "hat", "pack", "trail"]

var _tab = 0
var _body: VBoxContainer
var _scroll: ScrollContainer


func build() -> void:
	title = "LOCKER"
	showcase = "locker"
	var m = content(96, 40, 24)
	var col = UiKit.vbox(12)
	col.custom_minimum_size.x = 720
	col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	m.add_child(col)
	col.add_child(tab_bar(TABS, func(i: int) -> void:
		_tab = i
		_render()))
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)
	_body = UiKit.vbox(12)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_body)


func on_show(_args: Dictionary) -> void:
	_render()


func _render() -> void:
	clear(_body)
	if _tab < 4:
		_render_items(SLOTS[_tab])
	elif _tab == 4:
		_render_powers()
	else:
		_render_look()


func _render_items(slot: String) -> void:
	var model = Profile.model
	var grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_body.add_child(grid)
	var owned = 0
	for id in Catalog.items_for_slot(slot):
		if not model.owns(id):
			continue
		owned += 1
		var item = Catalog.item(id)
		var color = Catalog.rarity_color(item["rarity"])
		var equipped: bool = model.data["equipped"].get(slot, "") == id
		var card = Button.new()
		card.custom_minimum_size = Vector2(170, 212)
		for state in ["normal", "hover", "pressed", "focus"]:
			var s = UiKit.style(UiKit.GREEN.darkened(0.55) if equipped else UiKit.PANEL.lightened(0.06 if state == "hover" else 0.0), 18, 2 if equipped else 1, UiKit.GREEN if equipped else color, 8)
			s.border_width_bottom = 2
			card.add_theme_stylebox_override(state, s)
		var col = UiKit.vbox(2)
		col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		col.offset_left = 8
		col.offset_right = -8
		col.offset_top = 8
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(col)
		var thumb: Control = ItemThumb.new()
		thumb.custom_minimum_size = Vector2(150, 132)
		thumb.set("base_look", model.look())
		thumb.set("item_id", id)
		col.add_child(thumb)
		var name = UiKit.label(item["name"], 17, UiKit.TEXT, 700)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.clip_text = true
		col.add_child(name)
		var state_label = UiKit.label("EQUIPPED" if equipped else Catalog.RARITY[item["rarity"]]["name"], 13, UiKit.GREEN if equipped else color, 700)
		state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(state_label)
		card.pressed.connect(func() -> void:
			model.equip(id)
			Profile.commit()
			g.apply_player_look()
			Sfx.play("score")
			_render())
		grid.add_child(card)
	var total = Catalog.items_for_slot(slot).size()
	var footer = UiKit.hbox(10)
	_body.add_child(footer)
	footer.add_child(UiKit.label("%d / %d collected" % [owned, total], 16, UiKit.MUTED, 600))
	footer.add_child(UiKit.spacer(0, 0, true))
	var shop = UiKit.button("GET MORE IN THE SHOP", UiKit.PINK.darkened(0.2), Vector2(0, 48), "cart", 16)
	shop.pressed.connect(func() -> void: menu.show_screen("shop"))
	footer.add_child(shop)


func _render_powers() -> void:
	var model = Profile.model
	var loadout: Array[String] = []
	loadout.assign(model.loadout())
	var slots = UiKit.hbox(12)
	_body.add_child(slots)
	for i in 2:
		var id: String = loadout[i]
		var info = Powers.info(id)
		var chip = UiKit.panel(UiKit.PANEL, 18, 14, 3, Color(info["color"]))
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var row = UiKit.hbox(10)
		chip.add_child(row)
		row.add_child(UiKit.icon(id, 44, Color(info["color"])))
		var col = UiKit.vbox(0)
		row.add_child(col)
		col.add_child(UiKit.label("SLOT %d  ·  %s" % [i + 1, Settings.binding_name("power_%d" % (i + 1))], 14, UiKit.MUTED, 700))
		col.add_child(UiKit.label(info["name"], 24, UiKit.TEXT, 700))
		slots.add_child(chip)
	for id: String in Powers.ORDER:
		var info = Powers.info(id)
		var unlocked: bool = model.unlocked_powers().has(id)
		var level: int = model.power_level(id)
		var card = UiKit.panel(UiKit.PANEL_SOFT, 18, 14, 2)
		_body.add_child(card)
		var row = UiKit.hbox(14)
		card.add_child(row)
		row.add_child(UiKit.icon(id if unlocked else "lock", 52, Color(info["color"]) if unlocked else UiKit.MUTED))
		var col = UiKit.vbox(2)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		var head = UiKit.hbox(8)
		col.add_child(head)
		head.add_child(UiKit.label(info["name"], 22, UiKit.TEXT, 700))
		if unlocked:
			head.add_child(UiKit.chip("LV %d" % level, UiKit.PANEL_LIGHT, "", UiKit.GOLD, 14))
			head.add_child(UiKit.chip("%.1fs" % Powers.cooldown(id, level), UiKit.PANEL_LIGHT, "timer", UiKit.CYAN, 14))
		var description = UiKit.label(info["desc"] if unlocked else "Unlocks at level %d" % info["unlock"], 15, UiKit.MUTED)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(description)
		if not unlocked:
			continue
		for i in 2:
			var slot_index = i
			var b = UiKit.button("SET %d" % (i + 1), UiKit.BLUE.darkened(0.15) if loadout[i] != id else UiKit.GREEN.darkened(0.25), Vector2(86, 50), "", 16)
			b.disabled = loadout[i] == id
			b.pressed.connect(func() -> void:
				model.set_loadout(slot_index, id)
				Profile.commit()
				_render())
			row.add_child(b)
		var cost = Powers.upgrade_cost(level)
		var up = UiKit.button("MAX" if level >= Powers.MAX_LEVEL else UiKit.format_number(cost), UiKit.GOLD.darkened(0.15), Vector2(120, 50), "" if level >= Powers.MAX_LEVEL else "up", 16)
		up.disabled = level >= Powers.MAX_LEVEL or model.coins() < cost
		up.tooltip_text = "Upgrade: -8% cooldown"
		up.pressed.connect(func() -> void:
			if model.upgrade_power(id) == "":
				Profile.commit()
				Sfx.play("level_up")
				menu.toast("%s upgraded to LV %d!" % [info["name"], model.power_level(id)], UiKit.GOLD, "up")
				_render())
		row.add_child(up)


func _render_look() -> void:
	var model = Profile.model
	var name_panel = UiKit.panel(UiKit.PANEL, 18, 16, 2)
	_body.add_child(name_panel)
	var name_row = UiKit.hbox(10)
	name_panel.add_child(name_row)
	name_row.add_child(UiKit.label("NAME", 18, UiKit.MUTED, 700))
	var field = LineEdit.new()
	field.text = model.data["name"]
	field.max_length = 16
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.custom_minimum_size.y = 50
	name_row.add_child(field)
	var save = UiKit.button("SAVE", UiKit.GREEN.darkened(0.2), Vector2(120, 50), "check", 18)
	save.pressed.connect(func() -> void:
		model.data["name"] = MatchNetwork._clean_name(field.text)
		field.text = model.data["name"]
		Profile.commit()
		g.apply_player_look()
		menu.toast("Name saved!", UiKit.GREEN, "check"))
	field.text_submitted.connect(func(_t: String) -> void: save.pressed.emit())
	name_row.add_child(save)
	for spec in [["SKIN TONE", Catalog.SKIN_TONES, "skin"], ["HAIR COLOUR", Catalog.HAIR_COLORS, "hair"]]:
		var panel = UiKit.panel(UiKit.PANEL, 18, 16, 2)
		_body.add_child(panel)
		var col = UiKit.vbox(10)
		panel.add_child(col)
		col.add_child(UiKit.label(spec[0], 18, UiKit.MUTED, 700))
		var row = UiKit.hbox(10)
		col.add_child(row)
		var colors: Array = spec[1]
		var key: String = spec[2]
		for i in colors.size():
			var swatch = Button.new()
			swatch.custom_minimum_size = Vector2(64, 64)
			var selected = int(model.data[key]) == i
			for state in ["normal", "hover", "pressed", "focus"]:
				swatch.add_theme_stylebox_override(state, UiKit.style(Color(colors[i]), 99, 5 if selected else 2, UiKit.TEXT if selected else Color(0, 0, 0, 0.4), 0))
			var index = i
			swatch.pressed.connect(func() -> void:
				if key == "skin":
					model.set_appearance(index, int(model.data["hair"]))
				else:
					model.set_appearance(int(model.data["skin"]), index)
				Profile.commit()
				g.apply_player_look()
				Sfx.play("click")
				_render())
			row.add_child(swatch)

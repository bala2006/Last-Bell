extends "res://src/ui/screens/screen.gd"
## Recess Shop: daily featured deals, Bell Boxes with published odds, and every
## cosmetic by slot. Selecting an item tries it on the 3D avatar before buying.

const Catalog = preload("res://src/data/catalog.gd")
const ItemThumb = preload("res://src/ui/item_thumb.gd")
const BoxReveal = preload("res://src/ui/box_reveal.gd")

const TABS := ["FEATURED", "BOXES", "OUTFITS", "HATS", "BACKPACKS", "TRAILS"]
const TAB_SLOTS := {2: "outfit", 3: "hat", 4: "pack", 5: "trail"}

var _tab = 0
var _grid: GridContainer
var _scroll: ScrollContainer
var _detail: PanelContainer
var _detail_name: Label
var _detail_rarity: Label
var _detail_action: Button
var _refresh_label: Label
var _selected = ""
var _selected_price = -1
var _reveal: BoxReveal
var _last_box = ""


func build() -> void:
	title = "RECESS SHOP"
	showcase = "home"
	var m = content(96, 40, 24)
	var row = UiKit.hbox(20)
	m.add_child(row)
	var left = UiKit.vbox(12)
	left.custom_minimum_size.x = 720
	left.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_child(left)
	left.add_child(tab_bar(TABS, _select_tab))
	_refresh_label = UiKit.label("", 15, UiKit.MUTED, 600)
	left.add_child(_refresh_label)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	_scroll.add_child(_grid)
	_detail = UiKit.panel(UiKit.PANEL, 22, 18, 3)
	_detail.custom_minimum_size = Vector2(320, 0)
	var dcol = UiKit.vbox(8)
	_detail.add_child(dcol)
	_detail_rarity = UiKit.label("", 16, UiKit.MUTED, 700)
	dcol.add_child(_detail_rarity)
	_detail_name = UiKit.label("", 28, Color.WHITE, 700)
	dcol.add_child(_detail_name)
	_detail_action = UiKit.button("BUY", UiKit.GOLD, Vector2(0, 60), "coin", 22)
	_detail_action.pressed.connect(_buy_selected)
	dcol.add_child(_detail_action)
	add_child(_detail)
	_detail.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE)
	_detail.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_detail.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_detail.position += Vector2(-40, -30)
	_detail.visible = false
	_reveal = BoxReveal.new()
	add_child(_reveal)
	_reveal.finished.connect(_on_reveal_finished)


func on_show(_args: Dictionary) -> void:
	Profile.model.ensure_day(Profile.today())
	_selected = ""
	_detail.visible = false
	_render()


func on_hide() -> void:
	g.apply_player_look()


func _select_tab(index: int) -> void:
	_tab = index
	_selected = ""
	_detail.visible = false
	g.apply_player_look()
	_render()


func _render() -> void:
	clear(_grid)
	_scroll.scroll_vertical = 0
	var model = Profile.model
	_refresh_label.text = ""
	if _tab == 0:
		var unix = Time.get_unix_time_from_system()
		var left = 86400 - int(unix) % 86400
		_refresh_label.text = "Daily deals: 20%% off  ·  new picks in %dh %dm" % [left / 3600, (left % 3600) / 60]
		_grid.columns = 4
		for deal: Dictionary in model.featured(Profile.today()):
			_grid.add_child(_item_card(deal["id"], int(deal["price"]), true))
	elif _tab == 1:
		_refresh_label.text = "Odds are shown on every box. Duplicates turn into Bells."
		_grid.columns = 2
		for box_id: String in Catalog.BOXES:
			_grid.add_child(_box_card(box_id))
	else:
		_grid.columns = 4
		for id in Catalog.items_for_slot(TAB_SLOTS[_tab]):
			_grid.add_child(_item_card(id, -1, false))
	for i in _grid.get_child_count():
		UiKit.fade_in(_grid.get_child(i), 0.2, i * 0.025)


func _item_card(id: String, price: int, deal: bool) -> Control:
	var item = Catalog.item(id)
	var model = Profile.model
	var color = Catalog.rarity_color(item["rarity"])
	var owned: bool = model.owns(id)
	var equipped: bool = model.data["equipped"].get(item["slot"], "") == id
	var card = Button.new()
	card.custom_minimum_size = Vector2(170, 236)
	card.toggle_mode = false
	for state in ["normal", "hover", "pressed", "focus"]:
		var s = UiKit.style(UiKit.PANEL.lightened(0.06 if state == "hover" else 0.0), 18, 3, color if state != "focus" else Color.WHITE, 8)
		s.border_width_bottom = 6
		card.add_theme_stylebox_override(state, s)
	var col = UiKit.vbox(2)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 8
	col.offset_right = -8
	col.offset_top = 8
	col.offset_bottom = -8
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(col)
	var thumb: Control = ItemThumb.new()
	thumb.custom_minimum_size = Vector2(150, 132)
	thumb.set("base_look", model.look())
	thumb.set("item_id", id)
	col.add_child(thumb)
	var name = UiKit.label(item["name"], 17, Color.WHITE, 700)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.clip_text = true
	col.add_child(name)
	var rarity = UiKit.label(Catalog.RARITY[item["rarity"]]["name"], 13, color, 700)
	rarity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(rarity)
	var cost = int(item["price"]) if price < 0 else price
	var status: Control
	if equipped:
		status = UiKit.chip("EQUIPPED", UiKit.GREEN.darkened(0.3), "check", Color.WHITE, 15)
	elif owned:
		status = UiKit.chip("OWNED", UiKit.PANEL_LIGHT, "check", UiKit.GREEN, 15)
	else:
		status = UiKit.chip(UiKit.format_number(cost), UiKit.DARK, "coin", UiKit.GOLD, 16)
	status.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(status)
	if deal and not owned:
		var ribbon = UiKit.chip("-20%", UiKit.RED, "", Color.WHITE, 14)
		ribbon.position = Vector2(-6, -8)
		card.add_child(ribbon)
	card.pressed.connect(func() -> void: _select(id, cost))
	return card


func _box_card(box_id: String) -> Control:
	var box: Dictionary = Catalog.BOXES[box_id]
	var color = Color(box["color"])
	var card = UiKit.panel(UiKit.PANEL, 22, 18, 3, color)
	card.custom_minimum_size = Vector2(350, 0)
	var col = UiKit.vbox(8)
	card.add_child(col)
	var thumb: Control = ItemThumb.new()
	thumb.set("box_id", box_id)
	thumb.custom_minimum_size = Vector2(0, 150)
	col.add_child(thumb)
	var name = UiKit.title_label(box["name"], 30, color)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(name)
	var odds = UiKit.hbox(6)
	odds.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(odds)
	for rarity: String in Catalog.RARITY_ORDER:
		var chance = int(box["odds"].get(rarity, 0))
		if chance <= 0:
			continue
		odds.add_child(UiKit.chip("%d%%" % chance, Color(Catalog.rarity_color(rarity), 0.3), "", Catalog.rarity_color(rarity), 14))
	var hint = UiKit.label("Contains any shop item. Duplicates refund Bells.", 14, UiKit.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(hint)
	var open = UiKit.button("OPEN  ·  " + UiKit.format_number(int(box["price"])), color.darkened(0.15), Vector2(0, 60), "coin", 22)
	open.disabled = Profile.model.coins() < int(box["price"])
	open.pressed.connect(func() -> void: _open_box(box_id))
	col.add_child(open)
	return card


func _select(id: String, price: int) -> void:
	_selected = id
	_selected_price = price
	var item = Catalog.item(id)
	var look: Dictionary = Profile.model.look()
	match item["slot"]:
		"outfit":
			for key in ["shirt", "pants", "accent", "emblem"]:
				look[key] = item[key]
		"hat":
			look["hat"] = item["kind"]
			look["hat_color"] = item["color"]
		"pack":
			look["pack"] = item["kind"]
			look["pack_color"] = item["color"]
		"trail":
			look["trail"] = item["kind"]
			look["trail_colors"] = item["colors"]
	g.player.rig.apply_look(look)
	g.player.rig.trail_enabled = true
	_detail.visible = true
	_detail.add_theme_stylebox_override("panel", UiKit.style(UiKit.PANEL, 22, 3, Catalog.rarity_color(item["rarity"]), 18))
	_detail_rarity.text = Catalog.RARITY[item["rarity"]]["name"] + "  " + str(Catalog.SLOT_NAMES[item["slot"]]).trim_suffix("S")
	_detail_rarity.add_theme_color_override("font_color", Catalog.rarity_color(item["rarity"]))
	_detail_name.text = item["name"]
	_refresh_action()
	UiKit.pop(_detail, 0.85, 0.2)


func _refresh_action() -> void:
	var model = Profile.model
	var item = Catalog.item(_selected)
	if model.owns(_selected):
		var equipped: bool = model.data["equipped"].get(item["slot"], "") == _selected
		_detail_action.text = "EQUIPPED" if equipped else "EQUIP"
		_detail_action.icon = UiKit.Icon.texture("check", 64, Color.WHITE)
		_detail_action.disabled = equipped
		UiKit.paint_button(_detail_action, UiKit.GREEN.darkened(0.2))
	else:
		var affordable: bool = model.coins() >= _selected_price
		_detail_action.text = ("BUY  ·  " if affordable else "NEED  ·  ") + UiKit.format_number(_selected_price)
		_detail_action.icon = UiKit.Icon.texture("coin", 64, Color.WHITE)
		_detail_action.disabled = not affordable
		UiKit.paint_button(_detail_action, UiKit.GOLD.darkened(0.1))


func _buy_selected() -> void:
	if _selected == "":
		return
	var model = Profile.model
	if model.owns(_selected):
		model.equip(_selected)
		Profile.commit()
		Sfx.play("score")
		menu.toast("Equipped!", UiKit.GREEN, "check")
	else:
		var error: String = model.buy(_selected, _selected_price)
		if error != "":
			Sfx.play("denied")
			menu.toast("Not enough Bells yet. Play a match!" if error == "coins" else "Can't buy that.", UiKit.RED, "coin")
			return
		model.equip(_selected)
		Profile.commit()
		Sfx.play("buy")
		Settings.vibrate(40)
		g.fx.confetti(g.player.body.global_position + Vector3(0, 2.2, 0), 50)
		menu.toast("NEW ITEM! " + Catalog.item(_selected)["name"], Catalog.rarity_color(Catalog.item(_selected)["rarity"]), "star")
	var keep = _selected
	var keep_price = _selected_price
	_render()
	_select(keep, keep_price)


func _open_box(box_id: String) -> void:
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	var result: Dictionary = Profile.model.open_box(box_id, rng)
	if not result.get("ok", false):
		Sfx.play("denied")
		menu.toast("Not enough Bells for this box.", UiKit.RED, "coin")
		return
	Profile.commit()
	_last_box = box_id
	_reveal.play(result, Profile.model.coins() >= int(Catalog.BOXES[box_id]["price"]))


## Daily-reward boxes reuse the same reveal.
func reveal_free(result: Dictionary) -> void:
	_last_box = ""
	_reveal.play(result, false)


func _on_reveal_finished(action: String) -> void:
	var item: String = _reveal._result.get("item", "")
	if action == "equip" and item != "":
		Profile.model.equip(item)
		Profile.commit()
		g.apply_player_look()
	if action == "again" and _last_box != "":
		_open_box(_last_box)
		return
	_render()

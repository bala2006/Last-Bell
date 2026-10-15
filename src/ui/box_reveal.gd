extends Control
## Bell Box opening: the box shakes, bursts, and reveals the item with rarity rays,
## confetti and sound scaled to rarity. Duplicates show their Bell refund.

signal finished(action: String)

const UiKit = preload("res://src/ui/ui_kit.gd")
const Icon = preload("res://src/ui/icon.gd")
const Catalog = preload("res://src/data/catalog.gd")
const ItemThumb = preload("res://src/ui/item_thumb.gd")


class Rays extends Control:
	var color = Color.WHITE
	var spin = 0.0

	func _process(delta: float) -> void:
		spin += delta * 0.6
		queue_redraw()

	func _draw() -> void:
		var c = size * 0.5
		var r = maxf(size.x, size.y) * 0.7
		for i in 14:
			var a = spin + TAU * i / 14.0
			var pts = PackedVector2Array([c, c + Vector2(cos(a - 0.09), sin(a - 0.09)) * r, c + Vector2(cos(a + 0.09), sin(a + 0.09)) * r])
			draw_polygon(pts, PackedColorArray([Color(color, 0.55), Color(color, 0.0), Color(color, 0.0)]))
		draw_circle(c, 120, Color(color, 0.18))


var _dim: ColorRect
var _box: TextureRect
var _rays: Rays
var _card: PanelContainer
var _flash: ColorRect
var _buttons: HBoxContainer
var _equip: Button
var _again: Button
var _result: Dictionary = {}


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_dim = ColorRect.new()
	_dim.color = Color(0.02, 0.03, 0.08, 0.86)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	_rays = Rays.new()
	_rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rays)
	_box = TextureRect.new()
	_box.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_box.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_box.custom_minimum_size = Vector2(260, 260)
	_box.size = Vector2(260, 260)
	add_child(_box)
	_card = UiKit.panel(UiKit.PANEL, 28, 24, 4, UiKit.GOLD)
	_card.visible = false
	add_child(_card)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_buttons = UiKit.hbox(12)
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_buttons)
	_equip = UiKit.button("EQUIP", UiKit.GREEN.darkened(0.15), Vector2(170, 58), "check", 20)
	_equip.pressed.connect(func() -> void: _close("equip"))
	_buttons.add_child(_equip)
	_again = UiKit.button("OPEN ANOTHER", UiKit.GOLD.darkened(0.1), Vector2(220, 58), "box", 20)
	_again.pressed.connect(func() -> void: _close("again"))
	_buttons.add_child(_again)
	var done = UiKit.button("DONE", UiKit.PANEL_LIGHT, Vector2(150, 58), "", 20)
	done.pressed.connect(func() -> void: _close("done"))
	_buttons.add_child(done)


func play(result: Dictionary, can_afford_again: bool) -> void:
	_result = result
	visible = true
	_card.visible = false
	_buttons.visible = false
	_rays.visible = false
	var box: Dictionary = Catalog.BOXES[result["box"]]
	_box.texture = Icon.texture("box", 256, Color(box["color"]))
	_box.visible = true
	_box.modulate.a = 1.0
	_box.rotation = 0.0
	_box.scale = Vector2.ONE
	_box.pivot_offset = _box.size * 0.5
	_box.position = (size - _box.size) * 0.5
	UiKit.fade_in(_dim, 0.2)
	UiKit.pop(_box, 0.3, 0.35)
	var tween = create_tween()
	tween.tween_interval(0.45)
	for i in 3:
		var strength = 0.08 + i * 0.05
		tween.tween_callback(func() -> void:
			Sfx.play("box_shake", 1.0 + i * 0.12)
			Settings.vibrate(25 + i * 15))
		tween.tween_property(_box, "rotation", strength, 0.06)
		tween.tween_property(_box, "rotation", -strength, 0.1)
		tween.tween_property(_box, "rotation", 0.0, 0.06)
		tween.parallel().tween_property(_box, "scale", Vector2.ONE * (1.0 + (i + 1) * 0.08), 0.1)
		tween.tween_interval(0.28 - i * 0.06)
	tween.tween_callback(_burst.bind(can_afford_again))


func _burst(can_afford_again: bool) -> void:
	var rarity: String = _result["rarity"]
	var color = Catalog.rarity_color(rarity)
	Sfx.play("box_open")
	Sfx.play("reveal_" + rarity if rarity != "common" else "score")
	Settings.vibrate(80)
	_flash.color = Color(1, 1, 1, 0.95)
	create_tween().tween_property(_flash, "color:a", 0.0, 0.5)
	_box.visible = false
	_rays.color = color
	_rays.visible = true
	_build_card(color)
	_card.visible = true
	await get_tree().process_frame
	_card.size = _card.get_combined_minimum_size()
	_card.position = (size - _card.size) * 0.5 - Vector2(0, 30)
	UiKit.pop(_card, 0.2, 0.45)
	if rarity in ["epic", "legendary"]:
		_confetti(color)
	_buttons.visible = true
	_equip.visible = not _result["duplicate"]
	_again.disabled = not can_afford_again
	await get_tree().process_frame
	_buttons.size = _buttons.get_combined_minimum_size()
	_buttons.position = Vector2((size.x - _buttons.size.x) * 0.5, _card.position.y + _card.size.y + 24)
	UiKit.fade_in(_buttons, 0.3, 0.3)


func _build_card(color: Color) -> void:
	for child in _card.get_children():
		child.queue_free()
	_card.add_theme_stylebox_override("panel", UiKit.style(UiKit.PANEL, 28, 4, color, 24))
	var col = UiKit.vbox(6)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_child(col)
	var item = Catalog.item(_result["item"])
	var rarity_label = UiKit.label(Catalog.RARITY[_result["rarity"]]["name"], 20, color, 700, 8)
	rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(rarity_label)
	var thumb: Control = ItemThumb.new()
	thumb.custom_minimum_size = Vector2(240, 240)
	thumb.set("base_look", Profile.model.look())
	thumb.set("item_id", _result["item"])
	thumb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(thumb)
	var name = UiKit.title_label(item["name"], 36)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(name)
	var slot = UiKit.label(str(Catalog.SLOT_NAMES[item["slot"]]).trim_suffix("S"), 16, UiKit.MUTED, 700)
	slot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(slot)
	if _result["duplicate"]:
		var dup = UiKit.chip("DUPLICATE  +%d" % _result["refund"], UiKit.PANEL_LIGHT, "coin", UiKit.GOLD, 20)
		dup.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(dup)
	else:
		var fresh = UiKit.chip("NEW!", UiKit.GREEN.darkened(0.2), "star", Color.WHITE, 20)
		fresh.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(fresh)


func _confetti(color: Color) -> void:
	for side in [0.2, 0.8]:
		var p = CPUParticles2D.new()
		p.position = Vector2(size.x * side, size.y * 0.6)
		p.amount = 70
		p.one_shot = true
		p.explosiveness = 0.95
		p.lifetime = 2.2
		p.direction = Vector2(0.4 if side < 0.5 else -0.4, -1)
		p.spread = 35.0
		p.initial_velocity_min = 500.0
		p.initial_velocity_max = 900.0
		p.gravity = Vector2(0, 900)
		p.damping_min = 40.0
		p.damping_max = 90.0
		p.angular_velocity_min = -500.0
		p.angular_velocity_max = 500.0
		p.scale_amount_min = 6.0
		p.scale_amount_max = 11.0
		var ramp = Gradient.new()
		ramp.colors = PackedColorArray([color, UiKit.GOLD, UiKit.CYAN, UiKit.PINK, Color.WHITE])
		p.color_initial_ramp = ramp
		add_child(p)
		p.emitting = true
		get_tree().create_timer(2.5).timeout.connect(p.queue_free)


func _close(action: String) -> void:
	visible = false
	finished.emit(action)

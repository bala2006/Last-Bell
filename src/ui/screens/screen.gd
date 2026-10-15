extends Control
## Base class for menu screens. Subclasses override build() and on_show().

const UiKit = preload("res://src/ui/ui_kit.gd")

var menu: Node
var g: Node3D
var title = ""
var top_bar = true
var showcase = "home"
var overlay = false
var can_go_back = true


func setup(controller: Node, game: Node3D) -> void:
	menu = controller
	g = game
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	build()


func build() -> void:
	pass


func on_show(_args: Dictionary) -> void:
	pass


func on_hide() -> void:
	pass


## Full-rect margin container that keeps content clear of the top bar.
func content(top := 96, side := 40, bottom := 28) -> MarginContainer:
	var m = MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", side)
	m.add_theme_constant_override("margin_right", side)
	m.add_theme_constant_override("margin_top", top)
	m.add_theme_constant_override("margin_bottom", bottom)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(m)
	return m


func tab_bar(names: Array, on_select: Callable, selected := 0) -> HBoxContainer:
	var row = UiKit.hbox(8)
	var buttons: Array[Button] = []
	for i in names.size():
		var b = UiKit.button(str(names[i]), UiKit.PANEL_LIGHT, Vector2(0, 48), "", 18)
		b.toggle_mode = true
		row.add_child(b)
		buttons.append(b)
	var paint = func(index: int) -> void:
		for j in buttons.size():
			buttons[j].set_pressed_no_signal(j == index)
			UiKit.paint_button(buttons[j], UiKit.GOLD.darkened(0.05) if j == index else UiKit.PANEL_LIGHT)
			buttons[j].add_theme_color_override("font_color", Color("#2a1a04") if j == index else UiKit.TEXT)
			buttons[j].add_theme_color_override("font_pressed_color", Color("#2a1a04") if j == index else UiKit.TEXT)
			buttons[j].add_theme_color_override("font_hover_color", Color("#2a1a04") if j == index else UiKit.TEXT)
	for i in buttons.size():
		buttons[i].pressed.connect(func() -> void:
			paint.call(i)
			on_select.call(i))
	paint.call(selected)
	return row


func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

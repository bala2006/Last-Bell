extends "res://src/ui/screens/screen.gd"
## Online room lobby: share the code, see who joined, host starts the match.

var _code_label: Label
var _status: Label
var _members: VBoxContainer
var _start: Button
var _copy: Button
var _code = ""


func build() -> void:
	title = "RECESS ROOM"
	showcase = "wide"
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel = UiKit.panel(UiKit.PANEL, 26, 26, 2)
	panel.custom_minimum_size = Vector2(620, 0)
	center.add_child(panel)
	var col = UiKit.vbox(14)
	panel.add_child(col)
	_status = UiKit.label("", 20, UiKit.MUTED, 600)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_status)
	_code_label = UiKit.title_label("", 30, UiKit.GOLD)
	_code_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	col.add_child(_code_label)
	_copy = UiKit.button("COPY ROOM CODE", UiKit.PANEL_LIGHT, Vector2(0, 50), "missions", 18)
	_copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(_code)
		_copy.text = "COPIED!")
	col.add_child(_copy)
	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size.y = 200
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_members = UiKit.vbox(6)
	_members.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_members)
	var row = UiKit.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	_start = UiKit.button("START MATCH", UiKit.GREEN.darkened(0.15), Vector2(240, 60), "play", 22)
	_start.pressed.connect(func() -> void: g.start_online_room()) # Loads the arena, then starts.
	row.add_child(_start)
	var leave = UiKit.button("LEAVE", UiKit.RED.darkened(0.25), Vector2(160, 60), "close", 20)
	leave.pressed.connect(func() -> void: g.leave_room())
	row.add_child(leave)


func on_show(args: Dictionary) -> void:
	clear(_members)
	if args.get("connecting", false):
		_status.text = "Connecting to the host..."
		_code_label.text = ""
		_copy.visible = false
		_start.visible = false
		return
	_code = args.get("code", "")
	var names: PackedStringArray = args.get("names", PackedStringArray())
	var capacity: int = args.get("capacity", 50)
	var host: bool = args.get("host", false)
	_code_label.text = _code
	_copy.visible = _code != ""
	_copy.text = "COPY ROOM CODE"
	_status.text = "%d / %d players  ·  %d bots will fill the rest" % [names.size(), capacity, capacity - names.size()]
	for i in names.size():
		_members.add_child(UiKit.chip(("HOST  ·  " if i == 0 else "") + names[i], UiKit.PANEL_LIGHT, "person", UiKit.GOLD if i == 0 else UiKit.CYAN, 18))
	_start.visible = true
	_start.disabled = not host
	_start.text = "START MATCH" if host else "WAITING FOR HOST"

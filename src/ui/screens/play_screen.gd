extends "res://src/ui/screens/screen.gd"
## Create or join a friends room. Network details have their own foldout.

const MatchNetwork = preload("res://src/net/match_network.gd")
var _name: LineEdit
var _address: LineEdit
var _port: SpinBox
var _code: LineEdit
var _error: Label

func build() -> void:
	title = "PLAY WITH FRIENDS"
	showcase = "wide"
	var m = content(104, 40, 28)
	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	m.add_child(scroll)
	var col = UiKit.vbox(18)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	col.add_child(UiKit.label("Same Wi-Fi, same recess. Empty slots are filled with bots.", 20, UiKit.MUTED, 500))
	var name_row = UiKit.hbox(16)
	col.add_child(name_row)
	name_row.add_child(UiKit.label("Your name", 18, UiKit.TEXT))
	_name = LineEdit.new()
	_name.max_length = 16
	_name.custom_minimum_size = Vector2(300, 50)
	name_row.add_child(_name)
	var row = UiKit.hbox(20)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(row)
	var join_col = _room_card(row, "Join a room", "Ask your host for their room code.", "users")
	join_col.add_child(UiKit.label("Room code", 17, UiKit.MUTED, 500))
	_code = LineEdit.new()
	_code.placeholder_text = "Paste an LB1 room code"
	_code.custom_minimum_size.y = 54
	join_col.add_child(_code)
	join_col.add_child(UiKit.spacer(0, 0, true))
	var join = UiKit.button("Join room", UiKit.GREEN, Vector2(0, 58), "play", 22)
	join.pressed.connect(func() -> void:
		_save_name()
		g.join_room(_name.text, _code.text))
	_code.text_submitted.connect(func(_text: String) -> void: join.pressed.emit())
	join_col.add_child(join)
	var host_col = _room_card(row, "Host a recess", "Create a room, share the code, then start when you're ready.", "wifi")
	var advanced = UiKit.vbox(10)
	var toggle = UiKit.button("Network options", UiKit.PANEL_LIGHT, Vector2(0, 48), "gear", 18)
	toggle.toggle_mode = true
	toggle.toggled.connect(func(on: bool) -> void: advanced.visible = on)
	host_col.add_child(toggle)
	host_col.add_child(advanced)
	advanced.visible = false
	advanced.add_child(UiKit.label("Host IPv4 address", 16, UiKit.MUTED, 500))
	_address = LineEdit.new()
	_address.text = MatchNetwork.local_address()
	_address.custom_minimum_size.y = 48
	advanced.add_child(_address)
	var port_row = UiKit.hbox(14)
	advanced.add_child(port_row)
	port_row.add_child(UiKit.label("UDP port", 16, UiKit.MUTED, 500))
	_port = SpinBox.new()
	_port.min_value = 1024
	_port.max_value = 65535
	_port.value = MatchNetwork.PORT
	_port.custom_minimum_size = Vector2(140, 48)
	port_row.add_child(_port)
	host_col.add_child(UiKit.spacer(0, 0, true))
	var host = UiKit.button("Create room", UiKit.PANEL_LIGHT, Vector2(0, 58), "plus", 22)
	host.pressed.connect(func() -> void:
		_save_name()
		g.host_room(_name.text, _address.text, int(_port.value), 50))
	host_col.add_child(host)
	_error = UiKit.label("", 18, UiKit.RED, 500)
	_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_error)
	var note = UiKit.label("Internet rooms require a reachable IPv4 address and UDP port forwarding. Only share room codes with people you trust.", 16, UiKit.MUTED, 500)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(note)

func _room_card(parent: HBoxContainer, heading: String, text: String, icon: String) -> VBoxContainer:
	var panel = UiKit.panel(UiKit.PANEL, 20, 24, 1)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var col = UiKit.vbox(14)
	panel.add_child(col)
	col.add_child(UiKit.icon(icon, 36, UiKit.GREEN))
	col.add_child(UiKit.title_label(heading, 30))
	var note = UiKit.label(text, 18, UiKit.MUTED, 500)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(note)
	return col

func _save_name() -> void:
	var clean: String = MatchNetwork._clean_name(_name.text)
	_name.text = clean
	if clean != Profile.model.data["name"]:
		Profile.model.data["name"] = clean
		Profile.commit()

func on_show(args: Dictionary) -> void:
	_name.text = Profile.model.data["name"]
	_error.text = args.get("error", "")
	_error.visible = not _error.text.is_empty()
	_code.grab_focus()

func show_error(message: String) -> void:
	_error.text = message
	_error.visible = true

extends "res://src/ui/screens/screen.gd"
## Arena pick, mode select, plus LAN/online rooms (host by IPv4 + UDP port, join by code).

const Modes = preload("res://src/data/modes.gd")
const Arenas = preload("res://src/data/arenas.gd")
const MatchNetwork = preload("res://src/net/match_network.gd")

var _name: LineEdit
var _address: LineEdit
var _port: SpinBox
var _code: LineEdit
var _error: Label
var _arena_desc: Label ## Description of the saved arena choice.


func build() -> void:
	title = "PLAY"
	showcase = "wide"
	var m = content(96, 40, 28)
	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	m.add_child(scroll)
	var col = UiKit.vbox(18)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	col.add_child(_arena_picker())
	var cards = HFlowContainer.new()
	cards.add_theme_constant_override("h_separation", 16)
	cards.add_theme_constant_override("v_separation", 16)
	cards.alignment = FlowContainer.ALIGNMENT_CENTER
	col.add_child(cards)
	for id: String in Modes.ORDER:
		cards.add_child(_mode_card(id))
	var online = UiKit.panel(UiKit.PANEL, 22, 18, 2)
	col.add_child(online)
	var ocol = UiKit.vbox(10)
	online.add_child(ocol)
	var head = UiKit.hbox(10)
	ocol.add_child(head)
	head.add_child(UiKit.icon("wifi", 30, UiKit.CYAN))
	head.add_child(UiKit.label("PLAY WITH FRIENDS", 24, Color.WHITE, 700))
	head.add_child(UiKit.spacer(0, 0, true))
	head.add_child(UiKit.label("Empty slots are filled with bots.", 15, UiKit.MUTED))
	var name_row = UiKit.hbox(10)
	ocol.add_child(name_row)
	name_row.add_child(UiKit.label("NAME", 16, UiKit.MUTED, 700))
	_name = LineEdit.new()
	_name.max_length = 16
	_name.custom_minimum_size = Vector2(220, 46)
	name_row.add_child(_name)
	name_row.add_child(UiKit.spacer(20))
	name_row.add_child(UiKit.label("HOST ADDRESS", 16, UiKit.MUTED, 700))
	_address = LineEdit.new()
	_address.text = MatchNetwork.local_address()
	_address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_address.custom_minimum_size.y = 46
	name_row.add_child(_address)
	_port = SpinBox.new()
	_port.min_value = 1024
	_port.max_value = 65535
	_port.value = MatchNetwork.PORT
	_port.custom_minimum_size = Vector2(120, 46)
	name_row.add_child(_port)
	var host = UiKit.button("CREATE ROOM", UiKit.GREEN.darkened(0.2), Vector2(190, 52), "plus", 18)
	host.pressed.connect(func() -> void:
		_save_name()
		g.host_room(_name.text, _address.text, int(_port.value), 50))
	name_row.add_child(host)
	var join_row = UiKit.hbox(10)
	ocol.add_child(join_row)
	join_row.add_child(UiKit.label("ROOM CODE", 16, UiKit.MUTED, 700))
	_code = LineEdit.new()
	_code.placeholder_text = "Paste an LB1 room code from your host"
	_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_code.custom_minimum_size.y = 46
	join_row.add_child(_code)
	var join = UiKit.button("JOIN ROOM", UiKit.BLUE.darkened(0.1), Vector2(190, 52), "users", 18)
	join.pressed.connect(func() -> void:
		_save_name()
		g.join_room(_name.text, _code.text))
	_code.text_submitted.connect(func(_t: String) -> void: join.pressed.emit())
	join_row.add_child(join)
	var note = UiKit.label("Same Wi-Fi works directly. Internet play needs a reachable IPv4 address with the UDP port forwarded. Rooms have no accounts or passwords: only share codes with people you trust.", 14, UiKit.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ocol.add_child(note)
	_error = UiKit.label("", 16, UiKit.PINK, 600)
	_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ocol.add_child(_error)


## Arena row: four arenas plus Random. Picking one saves it and rebuilds the menu backdrop.
func _arena_picker() -> Control:
	var panel = UiKit.panel(UiKit.PANEL, 22, 14, 2)
	var col = UiKit.vbox(10)
	panel.add_child(col)
	var head = UiKit.hbox(12)
	col.add_child(head)
	head.add_child(UiKit.label("ARENA", 22, Color.WHITE, 700))
	_arena_desc = UiKit.label("", 16, UiKit.MUTED)
	_arena_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_arena_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(_arena_desc)
	var row = UiKit.hbox(10)
	col.add_child(row)
	for id: String in Arenas.ORDER:
		var chip = UiKit.chip(str(Arenas.get_arena(id)["short"]), UiKit.PANEL_LIGHT, str(Arenas.get_arena(id)["icon"]), Arenas.color(id), 16)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(chip)
	return panel


func _refresh_arenas() -> void:
	_arena_desc.text = "RANDOM · A different arena every match"


func _mode_card(id: String) -> Control:
	var mode = Modes.get_mode(id)
	var color = Color(mode["color"])
	var card = UiKit.panel(UiKit.PANEL, 24, 18, 3, Color(color, 0.6))
	card.custom_minimum_size = Vector2(320, 0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col = UiKit.vbox(8)
	card.add_child(col)
	var icon = UiKit.icon(mode["icon"], 64, color)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(icon)
	var name = UiKit.label(mode["name"], 26, Color.WHITE, 700)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(name)
	var desc = UiKit.label(mode["desc"], 15, UiKit.MUTED)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.y = 44
	col.add_child(desc)
	var facts = UiKit.hbox(8)
	facts.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(facts)
	facts.add_child(UiKit.chip("%d" % mode["players"], UiKit.PANEL_LIGHT, "users", UiKit.CYAN, 15))
	var duration: float = mode["duration"]
	facts.add_child(UiKit.chip(UiKit.format_time(duration) if duration > 0.0 else "NO TIMER", UiKit.PANEL_LIGHT, "timer", UiKit.CYAN, 15))
	facts.add_child(UiKit.chip("RANKED" if mode["ranked"] else "PRACTICE", UiKit.PANEL_LIGHT, "rank" if mode["ranked"] else "flag", UiKit.GOLD if mode["ranked"] else UiKit.GREEN, 15))
	var play = UiKit.button("PLAY", color.darkened(0.15), Vector2(0, 58), "play", 24)
	play.pressed.connect(func() -> void: g.start_mode(id))
	col.add_child(play)
	return card


func _save_name() -> void:
	var clean: String = MatchNetwork._clean_name(_name.text)
	_name.text = clean
	if clean != Profile.model.data["name"]:
		Profile.model.data["name"] = clean
		Profile.commit()


func on_show(args: Dictionary) -> void:
	_refresh_arenas()
	_name.text = Profile.model.data["name"]
	_error.text = args.get("error", "")


func show_error(message: String) -> void:
	_error.text = message
	UiKit.pop(_error, 0.8, 0.2)

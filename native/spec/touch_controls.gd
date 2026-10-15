extends CanvasLayer
## Phone/tablet controls: anchored joystick (left), drag-to-look (right), and thumb
## buttons for jump, tag, pass, both powers and pause. Buttons drive the same input
## actions as the keyboard, so gameplay code has a single input path.

const UiKit = preload("res://src/ui/ui_kit.gd")
const Widgets = preload("res://src/ui/widgets.gd")
const Icon = preload("res://src/ui/icon.gd")
const Powers = preload("res://src/data/powers.gd")


const TouchButton = LastBellTouchButton


const Stick = LastBellStick


var g: Node3D
var move_vector = Vector2.ZERO
var root: Control
var _stick: Stick
var _stick_index = -1
var _look_index = -1
var _look = Vector2.ZERO
var _buttons: Array[TouchButton] = []
var _power_slots: Array = []
var _pass: TouchButton
var _pause: TouchButton
var _run: TouchButton
var _run_latched = false
var _run_index = -1
var _pressed: Dictionary = {} ## touch index -> TouchButton or power slot index
var _scale = 1.0


func build(game: Node3D) -> void:
	g = game
	layer = 6
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_stick = Stick.new()
	_stick.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_stick)
	for spec in [["jump", "jump", UiKit.BLUE], ["hit", "tag", UiKit.RED], ["pass_potato", "pass", Color("#f7b32b")]]:
		var b = TouchButton.new()
		b.setup(spec[0], spec[1], spec[2])
		root.add_child(b)
		_buttons.append(b)
	_pass = _buttons[2]
	_run = TouchButton.new()
	_run.setup("", "run", UiKit.CYAN)
	root.add_child(_run)
	_pause = TouchButton.new()
	_pause.setup("", "pause", UiKit.PANEL_LIGHT)
	root.add_child(_pause)
	for i in 2:
		var slot = Widgets.PowerSlot.new()
		root.add_child(slot)
		_power_slots.append(slot)
	get_viewport().size_changed.connect(_layout)
	_layout()
	set_active(false)


func _layout() -> void:
	_release_all()
	var view = root.get_viewport_rect().size
	_scale = clampf(view.y / 720.0, 0.8, 1.6)
	var insets = _safe_insets(view)
	var br = Vector2(view.x - insets.y, view.y)
	_place(_buttons[0], br + Vector2(-120, -270) * _scale, 48)
	_place(_buttons[1], br + Vector2(-120, -110) * _scale, 66)
	_place(_buttons[2], br + Vector2(-380, -108) * _scale, 42)
	_buttons[2].visible = false ## Hot potato is retired; the PASS button stays hidden.
	_place(_power_slots[0], br + Vector2(-266, -244) * _scale, 44)
	_place(_power_slots[1], br + Vector2(-270, -102) * _scale, 44)
	_place(_pause, Vector2(view.x - insets.y - 158.0 - 26.0 * _scale, 14.0 + 26.0 * _scale), 26)
	_stick.radius = 70.0 * _scale
	_stick.rest = Vector2(insets.x + 170 * _scale, view.y - 170 * _scale)
	_stick.origin = _stick.rest
	_stick.knob = _stick.rest
	_place(_run, _stick.rest + Vector2(150, 48) * _scale, 34)
	_stick.queue_redraw()


func _safe_insets(view: Vector2) -> Vector2:
	var safe = DisplayServer.get_display_safe_area()
	var screen = DisplayServer.screen_get_size()
	if safe.size.x <= 0 or screen.x <= 0:
		return Vector2.ZERO
	var ratio = view.x / float(screen.x)
	return Vector2(safe.position.x * ratio, (screen.x - safe.end.x) * ratio)


func _place(c: Control, center: Vector2, radius: float) -> void:
	var r = radius * _scale
	c.size = Vector2(r, r) * 2.0
	c.custom_minimum_size = c.size
	c.position = center - Vector2(r, r)


func set_active(on: bool) -> void:
	visible = on
	_release_all()
	if on and g.player != null:
		for i in 2:
			var id: String = g.player.powers[i]
			_power_slots[i].setup(id, "", Color(Powers.info(id).get("color", "#ffffff")))


func consume_look() -> Vector2:
	var out = _look
	_look = Vector2.ZERO
	return out


func movement_input() -> Vector2:
	var keyboard = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var movement = (keyboard + move_vector).limit_length(1.0)
	var boost = 1.45 if Input.is_action_pressed("sprint") or _run_latched else 1.0 + 0.45 * smoothstep(0.7, 1.0, move_vector.length())
	return movement * boost


func _process(_delta: float) -> void:
	if not visible or g.player == null:
		return
	var player = g.player
	var alive: bool = g.match_state.is_alive(player.id)
	for i in 2:
		_power_slots[i].set_state(g.powers.ready_fraction(player, i) if alive else 0.0, 0.0)
	var dimmed: bool = g.potato_holder != player.id
	if _pass.dimmed != dimmed:
		_pass.dimmed = dimmed
		_pass.queue_redraw()


func _hit_button(pos: Vector2) -> Variant:
	if pos.distance_to(_run.position + _run.size * 0.5) <= _run.size.x * 0.62:
		return _run
	for b in _buttons:
		if b.visible and pos.distance_to(b.position + b.size * 0.5) <= b.size.x * 0.62:
			return b
	for i in 2:
		var slot: Control = _power_slots[i]
		if pos.distance_to(slot.position + slot.size * 0.5) <= slot.size.x * 0.62:
			return i
	if pos.distance_to(_pause.position + _pause.size * 0.5) <= _pause.size.x * 0.8:
		return _pause
	return null


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and (not event.pressed or event.canceled):
		_release(event.index)
		return
	if not visible or g.menu.is_blocking() or g.hud.blocks_touch():
		return
	var view = root.get_viewport_rect().size
	if event is InputEventScreenTouch:
		if event.pressed:
			var hit: Variant = _hit_button(event.position)
			if hit is TouchButton:
				if hit == _run:
					if _run_index >= 0:
						return
					_run_index = event.index
					_run_latched = not _run_latched
					_run.down = _run_latched
					_run.queue_redraw()
					Settings.vibrate(10)
				elif hit == _pause:
					g.pause_match()
				else:
					if hit.down:
						return
					hit.down = true
					hit.queue_redraw()
					Input.action_press(hit.action)
					_pressed[event.index] = hit
				Settings.vibrate(10)
			elif hit is int:
				if _pressed.values().has(hit):
					return
				_power_slots[hit].pressed_flash = 1.0
				Input.action_press("power_%d" % (hit + 1))
				_pressed[event.index] = hit
				Settings.vibrate(15)
			elif event.position.distance_to(_stick.rest) <= _stick.radius * 1.5 and _stick_index < 0:
				_stick_index = event.index
				_stick.active = true
				_stick.origin = _stick.rest
				_update_stick(event.position)
			elif event.position.x >= view.x * 0.42 and _look_index < 0:
				_look_index = event.index
			get_viewport().set_input_as_handled()
		else:
			_release(event.index)
	elif event is InputEventScreenDrag:
		if event.index == _stick_index:
			_update_stick(event.position)
			get_viewport().set_input_as_handled()
		elif event.index == _look_index:
			_look += event.relative
			get_viewport().set_input_as_handled()


func _update_stick(position: Vector2) -> void:
	var offset = (position - _stick.rest).limit_length(_stick.radius)
	_stick.knob = _stick.rest + offset
	move_vector = offset / _stick.radius
	if move_vector.length() < 0.12:
		move_vector = Vector2.ZERO
	_stick.queue_redraw()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_release_all()


func _release(index: int) -> void:
	if index == _run_index:
		_run_index = -1
	if index == _stick_index:
		_stick_index = -1
		_stick.active = false
		_stick.knob = _stick.rest
		_stick.queue_redraw()
		move_vector = Vector2.ZERO
	if index == _look_index:
		_look_index = -1
	if _pressed.has(index):
		var what: Variant = _pressed[index]
		if what is TouchButton:
			what.down = false
			what.queue_redraw()
			Input.action_release(what.action)
		elif what is int:
			Input.action_release("power_%d" % (what + 1))
		_pressed.erase(index)


func _release_all() -> void:
	_run_index = -1
	_run_latched = false
	if _run != null:
		_run.down = false
		_run.queue_redraw()
	for index in _pressed.keys():
		_release(index)
	_release(_stick_index)
	_release(_look_index)
	move_vector = Vector2.ZERO
	_look = Vector2.ZERO

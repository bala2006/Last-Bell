extends Control
## Circular, north-up minimap centred on the watched player. Shows terrain, the closing
## zone (outside shaded), checkpoints, lava refuges, IT players, the prize bank and your
## arrow; off-map checkpoints, IT and the zone centre are pinned to the rim.

const UiKit = preload("res://src/ui/ui_kit.gd")
const Balance = preload("res://src/game/match_balance.gd")
const VW = preload("res://src/world/voxel_world.gd") ## Block ids for the terrain palette.
const VIEW := 72.0

var game: Node3D
var terrain: Texture2D
var _map: Control
var _overlay: Control
var _refresh = 0.0


func build(source: Node3D) -> void:
	game = source
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(176, 176)
	refresh_terrain()
	var mask = Panel.new()
	mask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var circle = StyleBoxFlat.new()
	circle.bg_color = Color("#22324f")
	circle.set_corner_radius_all(200)
	circle.anti_aliasing = true
	mask.add_theme_stylebox_override("panel", circle)
	add_child(mask)
	_map = Control.new()
	_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.draw.connect(_draw_map)
	mask.add_child(_map)
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Re-renders the top-down terrain image from the current arena's voxels.
func refresh_terrain() -> void:
	var image: Image = terrain_image(game.world, _palette())
	terrain = ImageTexture.create_from_image(image)
	if _map != null:
		_map.queue_redraw()


## Native (art_fast.cpp): top-down colour image of the arena.
func terrain_image(world: Node3D, palette: Dictionary) -> Image:
	return null


static func _palette() -> Dictionary:
	var p = {}
	for b in [VW.STONE, VW.COBBLE, VW.STONE_BRICK, VW.DARK_STONE, VW.GRAVEL]:
		p[b] = Color("#9aa3a8")
	for b in [VW.PLANKS, VW.LOG, VW.CRATE]:
		p[b] = Color("#a57a4c")
	for b in range(VW.WOOL_ORANGE, VW.WOOL_PINK + 1):
		p[b] = Color("#e0a050")
	p[VW.SAND] = Color("#d9c27e")
	p[VW.BRICK] = Color("#b4583e")
	p[VW.LEAVES] = Color("#3f7a33")
	p[VW.CONCRETE_BLUE] = Color("#3f86c8")
	p[VW.CONCRETE_WHITE] = Color("#e8eef2")
	p[VW.PATH] = Color("#cbbf93")
	p[VW.ASPHALT] = Color("#4a4d55")
	p[VW.LINE_YELLOW] = Color("#d9b23a")
	p[VW.CARPET] = Color("#56658a")
	p[VW.DRYWALL] = Color("#e2dccf")
	p[VW.MARBLE] = Color("#eeeae2")
	p[VW.STEEL] = Color("#8a9198")
	p[VW.BARS] = Color("#5a6069")
	p[VW.FENCE] = Color("#a9b0b6")
	p[VW.CONCRETE_GREY] = Color("#9fa1a3")
	p[VW.TURF_LIGHT] = Color("#5fae3c")
	p[VW.TURF_DARK] = Color("#3f8a30")
	p[VW.TRACK] = Color("#b4472f")
	p[VW.SEAT_RED] = Color("#d63a32")
	p[VW.SEAT_BLUE] = Color("#2f66c8")
	p[VW.LINOLEUM] = Color("#a8c2bc")
	p[VW.HAZARD] = Color("#f4c21b")
	p[VW.GLASS] = Color("#bfe6ff")
	return p


func _process(delta: float) -> void:
	_refresh -= delta
	if _refresh <= 0.0 and is_visible_in_tree():
		_refresh = 0.05
		_map.queue_redraw()
		_overlay.queue_redraw()


func _center() -> Vector3:
	var subject = game.camera_actor()
	return subject.body.global_position if subject != null else Vector3.ZERO


func _to_map(world_position: Vector3, center: Vector3) -> Vector2:
	return size * 0.5 + Vector2(world_position.x - center.x, world_position.z - center.z) * (size.x / VIEW)


func _draw_map() -> void:
	if game == null or terrain == null:
		return
	var center = _center()
	var origin: Vector3i = game.world.ORIGIN
	var region = Rect2(center.x - origin.x - VIEW * 0.5, center.z - origin.z - VIEW * 0.5, VIEW, VIEW)
	_map.draw_texture_rect_region(terrain, Rect2(Vector2.ZERO, size), region)
	var px_per_m = size.x / VIEW
	if _zone_active():
		var ring_center = _to_map(Vector3(Balance.CENTER.x, 0, Balance.CENTER.y), center)
		var r: float = game.ring_radius * px_per_m
		if r < size.x * 3.0:
			# Shade everything outside the zone, then draw the wall line.
			_map.draw_arc(ring_center, r + size.x * 1.5, 0, TAU, 96, Color(0.75, 0.05, 0.2, 0.38), size.x * 3.0, true)
			_map.draw_arc(ring_center, r, 0, TAU, 128, UiKit.INK, 5.0, true)
			_map.draw_arc(ring_center, r, 0, TAU, 128, Color("#ff7ac3"), 3.0, true)
	if game.lava_hot():
		for spot: Vector3 in game.map_info.get("safe_spots", []):
			var sp = _to_map(spot, center)
			_map.draw_circle(sp, 4.5, UiKit.INK)
			_map.draw_circle(sp, 3.2, UiKit.GREEN)
	for coin in game.pickups.active_coins():
		_map.draw_circle(_to_map(coin, center), 2.0, UiKit.GOLD)
	for pickup: Dictionary in game.pickups.checkpoints:
		if pickup["active"]:
			var p = _to_map(pickup["position"], center)
			_map.draw_rect(Rect2(p - Vector2(5, 5), Vector2(10, 10)), UiKit.INK)
			_map.draw_rect(Rect2(p - Vector2(3.5, 3.5), Vector2(7, 7)), UiKit.CYAN)
	if game.props.prize_bank != null:
		var bank = _to_map(game.props.prize_bank.global_position, center)
		_map.draw_circle(bank, 6.0, UiKit.INK)
		_map.draw_circle(bank, 4.5, UiKit.GOLD)
	var watched = game.camera_actor()
	for a in game.actors:
		if a == watched or not game.match_state.is_alive(a.id):
			continue
		var p = _to_map(a.body.global_position, center)
		if game.is_it(a.id):
			var beat = 1.0 + 0.25 * sin(Time.get_ticks_msec() * 0.012)
			_map.draw_circle(p, 6.0 * beat, UiKit.INK)
			_map.draw_circle(p, 4.5 * beat, UiKit.RED)
		else:
			_map.draw_circle(p, 3.4, UiKit.INK)
			_map.draw_circle(p, 2.3, Color(1, 1, 1, 0.9))


func _zone_active() -> bool:
	return game.match_state.phase == game.MatchState.Phase.PLAYING and not game.practice_mode and game.ring_radius < 100.0


## Rim pin for something outside the visible window.
func _pin(target: Vector3, center: Vector3, color: Color, kind: int) -> void:
	var c = size * 0.5
	var offset = Vector2(target.x - center.x, target.z - center.z)
	if offset.length() * (size.x / VIEW) < size.x * 0.5 - 10.0:
		return
	var dir = offset.normalized()
	var p = c + dir * (size.x * 0.5 - 9.0)
	var side = Vector2(-dir.y, dir.x)
	var tri = PackedVector2Array([p + dir * 7.0, p - dir * 5.0 + side * 6.0, p - dir * 5.0 - side * 6.0])
	_overlay.draw_colored_polygon(tri, UiKit.INK)
	var inner = PackedVector2Array([p + dir * 4.5, p - dir * 3.0 + side * 3.8, p - dir * 3.0 - side * 3.8])
	_overlay.draw_colored_polygon(inner, color)
	if kind == 1:
		_overlay.draw_arc(p, 9.0, 0, TAU, 16, color, 1.5, true)


## Drawn above the clipped map so your arrow is always visible.
func _draw_overlay() -> void:
	if game == null:
		return
	var c = size * 0.5
	var r = size.x * 0.5
	var center = _center()
	for pickup: Dictionary in game.pickups.checkpoints:
		if pickup["active"]:
			_pin(pickup["position"], center, UiKit.CYAN, 0)
	for it in game.it_actors():
		if it != game.camera_actor() and it.body.global_position.distance_to(center) < 45.0:
			_pin(it.body.global_position, center, UiKit.RED, 0)
	var outside = false
	if _zone_active():
		var zone = Vector3(Balance.CENTER.x, 0, Balance.CENTER.y)
		var gap = game.ring_radius - Vector2(center.x - zone.x, center.z - zone.z).length()
		outside = gap < 0.0
		_pin(zone, center, UiKit.PINK, 1)
		var text = ("OUTSIDE ZONE  %dm" % ceili(-gap)) if outside else ("ZONE  %dm" % floori(gap))
		var font = UiKit.font(700)
		var w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 16.0
		var box = Rect2(Vector2(c.x - w * 0.5, size.y - 6.0), Vector2(w, 20))
		_overlay.draw_style_box(UiKit.sticker(UiKit.RED if outside else UiKit.DARK, 10, 0, 2, UiKit.INK), box)
		_overlay.draw_string(font, box.position + Vector2(8, 15), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UiKit.TEXT)
	var yaw: float = game.cam.yaw
	var forward = Vector2(-sin(yaw), -cos(yaw))
	var cone = PackedVector2Array([c])
	for i in 9:
		var a = lerpf(-0.6, 0.6, i / 8.0)
		cone.append(c + forward.rotated(a) * r * 0.6)
	_overlay.draw_colored_polygon(cone, Color(1, 1, 1, 0.16))
	var side = Vector2(-forward.y, forward.x)
	var body = [c + forward * 13, c - forward * 8 + side * 9, c - forward * 3, c - forward * 8 - side * 9]
	_overlay.draw_colored_polygon(PackedVector2Array([body[0] + forward * 3, body[1] + (side - forward) * 3, body[2] - forward * 3, body[3] - (side + forward) * 3]), UiKit.INK)
	_overlay.draw_colored_polygon(PackedVector2Array(body), UiKit.RED if outside else UiKit.GOLD)
	_overlay.draw_arc(c, r - 2.0, 0, TAU, 64, UiKit.INK, 5.0, true)
	_overlay.draw_arc(c, r - 3.5, 0, TAU, 64, Color(UiKit.PAPER, 0.85), 2.0, true)
	var npos = c + Vector2(0, -r + 2.0)
	_overlay.draw_circle(npos, 11, UiKit.INK)
	_overlay.draw_string(UiKit.font(700), npos + Vector2(-11, 6), "N", HORIZONTAL_ALIGNMENT_CENTER, 22, 14, UiKit.TEXT)

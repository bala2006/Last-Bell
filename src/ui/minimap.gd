extends Control
## Circular, north-up minimap centred on the watched player. Shows terrain, the
## closing ring, checkpoints, Bells, IT players, other players and view direction.

const UiKit = preload("res://src/ui/ui_kit.gd")
const Balance = preload("res://src/game/match_balance.gd")
const VW = preload("res://src/world/voxel_world.gd") ## Block ids for the terrain palette.
const VIEW := 72.0

var game: Node3D
var terrain: Texture2D
var _map: Control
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
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Re-renders the top-down terrain image from the current arena's voxels.
func refresh_terrain() -> void:
	var world: VW = game.world
	var palette = _palette()
	var image = Image.create(VW.SIZE.x, VW.SIZE.z, false, Image.FORMAT_RGB8)
	for x in range(VW.ORIGIN.x, VW.ORIGIN.x + VW.SIZE.x):
		for z in range(VW.ORIGIN.z, VW.ORIGIN.z + VW.SIZE.z):
			var y = world.top_surface(x, z)
			var block = world.get_block(x, y - 1, z)
			var color: Color = palette.get(block, Color("#5f9a46"))
			image.set_pixel(x - VW.ORIGIN.x, z - VW.ORIGIN.z, color.lightened(clampf(y * 0.03, 0.0, 0.3)))
	terrain = ImageTexture.create_from_image(image)
	if _map != null:
		_map.queue_redraw()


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
		queue_redraw()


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
	if game.match_state.phase == game.MatchState.Phase.PLAYING and not game.practice_mode:
		var ring_center = _to_map(Vector3(Balance.CENTER.x, 0, Balance.CENTER.y), center)
		var r: float = game.ring_radius * px_per_m
		if r < size.x * 2.0:
			_map.draw_arc(ring_center, r, 0, TAU, 96, Color("#ff7eb6"), 3.0, true)
			_map.draw_arc(ring_center, r + 6.0, 0, TAU, 96, Color(1, 0.3, 0.6, 0.25), 9.0, true)
	for coin in game.pickups.active_coins():
		_map.draw_circle(_to_map(coin, center), 2.2, UiKit.GOLD)
	for pickup: Dictionary in game.pickups.checkpoints:
		if pickup["active"]:
			var p = _to_map(pickup["position"], center)
			_map.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), UiKit.CYAN)
			_map.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), Color.WHITE, false, 1.5)
	var watched = game.camera_actor()
	for a in game.actors:
		if a == watched or not game.match_state.is_alive(a.id):
			continue
		var p = _to_map(a.body.global_position, center)
		if game.is_it(a.id):
			_map.draw_circle(p, 5.0, Color.WHITE)
			_map.draw_circle(p, 4.0, UiKit.RED)
		else:
			_map.draw_circle(p, 2.6, Color(1, 1, 1, 0.75))
	if game.potato_holder >= 0 and game.rules.has("HOT POTATO"):
		var holder = game.actors[game.potato_holder]
		_map.draw_arc(_to_map(holder.body.global_position, center), 7.0, 0, TAU, 20, Color("#f7b32b"), 2.0, true)


func _draw() -> void:
	if game == null:
		return
	var c = size * 0.5
	var r = size.x * 0.5
	var yaw: float = game.cam.yaw
	var forward = Vector2(-sin(yaw), -cos(yaw))
	var cone = PackedVector2Array([c])
	for i in 9:
		var a = lerpf(-0.55, 0.55, i / 8.0)
		cone.append(c + forward.rotated(a) * r * 0.55)
	draw_colored_polygon(cone, Color(1, 1, 1, 0.12))
	var side = Vector2(-forward.y, forward.x)
	draw_colored_polygon(PackedVector2Array([c + forward * 11, c - forward * 7 + side * 8, c - forward * 3, c - forward * 7 - side * 8]), Color("#0d1630"))
	draw_colored_polygon(PackedVector2Array([c + forward * 9, c - forward * 5 + side * 6, c - forward * 2, c - forward * 5 - side * 6]), UiKit.GOLD)
	draw_arc(c, r - 2.0, 0, TAU, 64, Color("#0d1630"), 5.0, true)
	draw_arc(c, r - 3.0, 0, TAU, 64, Color(1, 1, 1, 0.85), 2.5, true)
	var npos = c + Vector2(0, -r + 2.0)
	draw_circle(npos, 12, Color("#0d1630"))
	draw_arc(npos, 12, 0, TAU, 24, Color(1, 1, 1, 0.85), 2.0, true)
	draw_string(UiKit.font(700), npos + Vector2(-12, 6), "N", HORIZONTAL_ALIGNMENT_CENTER, 24, 16, Color.WHITE)

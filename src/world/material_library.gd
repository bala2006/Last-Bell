extends RefCounted
## Loads the pre-generated PBR terrain atlas (tools/generate_materials.py) and paints the
## Last Bell "Crown Crate" tiles into the three crate slots at load time.

const TILE := 64
const PAD := 8
const CELL := TILE + PAD * 2
const COLS := 8
const ROWS := 6 ## Rows 0-3 come from the PNG atlas, rows 4-5 are painted by ExtraTiles.
const CRATE_SIDE := 14
const CRATE_TOP := 15
const CRATE_BOTTOM := 16
const ExtraTiles = preload("res://src/world/extra_tiles.gd") ## Paints atlas rows 4-5.

static var _images: Dictionary = {}
static var _textures: Dictionary = {}


static func atlas(kind: String) -> Texture2D:
	if not _textures.has(kind):
		var image = _image(kind).duplicate() as Image
		image.generate_mipmaps()
		_textures[kind] = ImageTexture.create_from_image(image)
	return _textures[kind]


static func tile(index: int, kind := "albedo") -> Texture2D:
	var key = "%s_%d" % [kind, index]
	if not _textures.has(key):
		var position = Vector2i(index % COLS * CELL + PAD, index / COLS * CELL + PAD)
		var image = _image(kind).get_region(Rect2i(position, Vector2i(TILE, TILE)))
		image.generate_mipmaps()
		_textures[key] = ImageTexture.create_from_image(image)
	return _textures[key]


static func cloth() -> Texture2D:
	if not _textures.has("cloth"):
		var image = (load("res://assets/materials/cloth.png") as Texture2D).get_image()
		image.generate_mipmaps()
		_textures["cloth"] = ImageTexture.create_from_image(image)
	return _textures["cloth"]


static func _image(kind: String) -> Image:
	if not _images.has(kind):
		var source = (load("res://assets/materials/terrain_%s.png" % kind) as Texture2D).get_image()
		if source.is_compressed():
			source.decompress()
		if source.has_mipmaps():
			source.clear_mipmaps()
		source.convert(Image.FORMAT_RGBA8)
		var image = Image.create_empty(CELL * COLS, CELL * ROWS, false, Image.FORMAT_RGBA8)
		image.blit_rect(source, Rect2i(Vector2i.ZERO, source.get_size()), Vector2i.ZERO)
		for index in [CRATE_SIDE, CRATE_TOP, CRATE_BOTTOM]:
			_write_tile(image, index, paint_crate(index, kind))
		for index in range(ExtraTiles.FIRST, ExtraTiles.FIRST + ExtraTiles.COUNT):
			_write_tile(image, index, ExtraTiles.tile(index)[kind])
		_images[kind] = image
	return _images[kind]


static func _write_tile(atlas_image: Image, index: int, tile_image: Image) -> void:
	var ox = index % COLS * CELL
	var oy = index / COLS * CELL
	for py in CELL:
		for px in CELL:
			atlas_image.set_pixel(ox + px, oy + py, tile_image.get_pixel(posmod(px - PAD, TILE), posmod(py - PAD, TILE)))


const CROWN := ["1...1...1", "11.111.11", "111111111", "1.1.1.1.1", "111111111"]


## Wooden crate with a dark frame; the sides carry a painted gold crown.
static func paint_crate(index: int, kind: String) -> Image:
	var image = Image.create_empty(TILE, TILE, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 991 + index
	var grain = PackedFloat32Array()
	for y in TILE:
		grain.append(rng.randf_range(-0.06, 0.06))
	for y in TILE:
		for x in TILE:
			var frame = x < 6 or y < 6 or x >= TILE - 6 or y >= TILE - 6
			var plank_line = (y % 16 == 0) and not frame
			var brace = index == CRATE_TOP and absi(x - y) < 4 and not frame
			var height = 0.5
			var color = Color("#b98a52")
			color = color.lightened(grain[y] + rng.randf_range(-0.03, 0.03))
			if plank_line:
				color = Color("#6b4a2a")
				height = 0.2
			if frame or brace:
				color = Color("#7a5230").lightened(grain[x] * 0.6)
				height = 0.85
			if frame and (x < 2 or y < 2 or x >= TILE - 2 or y >= TILE - 2):
				color = Color("#3e2a18")
				height = 0.3
			if index == CRATE_SIDE:
				var cx = floori((x - 14) / 4.0)
				var cy = floori((y - 22) / 4.0)
				if _crown_at(cx, cy):
					color = Color("#ffc93c").lerp(Color("#ffe27a"), 0.3 if cy <= 1 else 0.0)
					height = 0.7
				elif _crown_edge(cx, cy):
					color = Color("#5a3a10")
					height = 0.6
			match kind:
				"orm":
					image.set_pixel(x, y, Color(1.0, 0.86 if not _crown_at(floori((x - 14) / 4.0), floori((y - 22) / 4.0)) or index != CRATE_SIDE else 0.45, 0.0))
				"normal":
					var dx = 0.0
					var dy = 0.0
					if plank_line:
						dy = 0.35
					if frame and (x == 6 or x == TILE - 7):
						dx = 0.4 if x == 6 else -0.4
					if frame and (y == 6 or y == TILE - 7):
						dy = 0.4 if y == 6 else -0.4
					image.set_pixel(x, y, Color(0.5 + dx * 0.5, 0.5 + dy * 0.5, 1.0))
				_:
					image.set_pixel(x, y, color.darkened(0.0 if height > 0.4 else 0.1))
	return image


static func _crown_at(cx: int, cy: int) -> bool:
	if cy < 0 or cy >= CROWN.size() or cx < 0 or cx >= CROWN[0].length():
		return false
	return CROWN[cy][cx] == "1"


static func _crown_edge(cx: int, cy: int) -> bool:
	if _crown_at(cx, cy):
		return false
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if _crown_at(cx + d.x, cy + d.y):
			return true
	return false

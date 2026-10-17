extends RefCounted
## Block id -> physically based surface. Layers index assets/game/surfaces/layers.json
## (built by tools/build_surface_textures.py). Tints are sRGB paint colours; untinted
## layers use white so the scanned albedo is shown as captured.

const LAYERS := ["Grass004", "Ground037", "Rock051", "PavingStones150", "PavingStones138", "WoodFloor043",
	"Bark012", "Ground054", "Gravel043", "Bricks097", "PaintedMetal004", "PaintedPlaster017", "Concrete034",
	"Asphalt033", "Carpet016", "Marble012", "Metal012", "Tiles139", "Plastic010", "Rubber004", "Grass001"]
enum { GRASS, SOIL, ROCK, COBBLE, PAVING, WOOD, BARK, SAND, GRAVEL, BRICK, PAINT, PLASTER, CONCRETE, ASPHALT, CARPET, MARBLE, METAL, TILES, PLASTIC, RUBBER, LAWN }
enum Special { NONE, GRASS_SIDES, ROAD_PAINT, HAZARD }

## block: [layer, metres per tile, side layer (-1 = same), special, tint, roughness floor]
const BLOCKS := {
	1: [GRASS, 3.0, SOIL, Special.GRASS_SIDES, "#ffffff", 0.72],
	2: [SOIL, 3.0, -1, Special.NONE, "#ffffff", 0.6],
	3: [ROCK, 4.0, -1, Special.NONE, "#ffffff", 0.0],
	4: [COBBLE, 2.5, -1, Special.NONE, "#ffffff", 0.0],
	5: [PAVING, 2.5, -1, Special.NONE, "#e8e4dc", 0.0],
	6: [WOOD, 2.0, -1, Special.NONE, "#ffffff", 0.38],
	7: [BARK, 2.0, -1, Special.NONE, "#ffffff", 0.0],
	8: [LAWN, 2.0, -1, Special.NONE, "#7d9a5c", 0.72],
	9: [SAND, 3.0, -1, Special.NONE, "#ffffff", 0.0],
	10: [GRAVEL, 2.0, -1, Special.NONE, "#ffffff", 0.0],
	11: [BRICK, 2.0, -1, Special.NONE, "#ffffff", 0.0],
	12: [CONCRETE, 3.0, -1, Special.NONE, "#ffffff", 0.0],
	13: [WOOD, 1.5, -1, Special.NONE, "#c7a982", 0.38],
	14: [METAL, 2.0, -1, Special.NONE, "#e7b84a", 0.0],
	15: [PAVING, 2.5, -1, Special.NONE, "#ffffff", 0.0],
	16: [METAL, 2.0, -1, Special.NONE, "#c9ccd0", 0.0],
	17: [PLASTER, 3.0, -1, Special.NONE, "#5f88b4", 0.0],
	18: [PLASTER, 3.0, -1, Special.NONE, "#f2efe8", 0.0],
	19: [PAINT, 2.0, -1, Special.NONE, "#d8792c", 0.32],
	20: [PAINT, 2.0, -1, Special.NONE, "#eeeeea", 0.32],
	21: [PAINT, 2.0, -1, Special.NONE, "#2a2b2e", 0.32],
	22: [PAINT, 2.0, -1, Special.NONE, "#b8302b", 0.32],
	23: [PAINT, 2.0, -1, Special.NONE, "#2f5ea8", 0.32],
	24: [PAINT, 2.0, -1, Special.NONE, "#e6b52c", 0.32],
	25: [PAINT, 2.0, -1, Special.NONE, "#6fa83a", 0.32],
	26: [PAINT, 2.0, -1, Special.NONE, "#6a4a9a", 0.32],
	27: [PAINT, 2.0, -1, Special.NONE, "#d27a9a", 0.32],
	28: [CONCRETE, 3.0, -1, Special.NONE, "#6c6a66", 0.0],
	29: [ASPHALT, 4.0, -1, Special.NONE, "#5a5a5c", 0.0],
	30: [ASPHALT, 4.0, -1, Special.ROAD_PAINT, "#ffffff", 0.0],
	31: [CARPET, 2.0, -1, Special.NONE, "#7d8796", 0.0],
	32: [PLASTER, 3.0, -1, Special.NONE, "#ece6db", 0.0],
	33: [MARBLE, 2.0, -1, Special.NONE, "#ffffff", 0.06],
	34: [METAL, 2.0, -1, Special.NONE, "#aeb3b8", 0.0],
	35: [METAL, 1.0, -1, Special.NONE, "#4a4d52", 0.0],
	36: [METAL, 1.0, -1, Special.NONE, "#8a8f94", 0.0],
	37: [CONCRETE, 3.0, -1, Special.NONE, "#d6d4cf", 0.0],
	38: [GRASS, 3.0, -1, Special.NONE, "#b8d29a", 0.72],
	39: [GRASS, 3.0, -1, Special.NONE, "#8fae74", 0.72],
	40: [RUBBER, 2.0, -1, Special.NONE, "#b5543c", 0.0],
	41: [PLASTIC, 1.5, -1, Special.NONE, "#b8302b", 0.35],
	42: [PLASTIC, 1.5, -1, Special.NONE, "#2f5ea8", 0.35],
	43: [TILES, 2.0, -1, Special.NONE, "#ffffff", 0.0],
	44: [PAINT, 2.0, -1, Special.HAZARD, "#ffffff", 0.32],
}

static var _material: ShaderMaterial
static var _glass: StandardMaterial3D


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://assets/shaders/arena_pbr.gdshader")
		_material.set_shader_parameter("albedo_array", load("res://assets/game/surfaces/albedo.jpg"))
		_material.set_shader_parameter("normal_array", load("res://assets/game/surfaces/normal.jpg"))
		_material.set_shader_parameter("orm_array", load("res://assets/game/surfaces/orm.jpg"))
		var info := PackedVector4Array()
		var tints := PackedVector4Array()
		info.resize(45)
		tints.resize(45)
		for block in 45:
			var spec: Array = BLOCKS.get(block, [CONCRETE, 3.0, -1, Special.NONE, "#ffffff", 0.0])
			info[block] = Vector4(spec[0], spec[1], spec[2], spec[3])
			var tint := Color(spec[4]).srgb_to_linear()
			tints[block] = Vector4(tint.r, tint.g, tint.b, spec[5])
		_material.set_shader_parameter("block_info", info)
		_material.set_shader_parameter("block_tint", tints)
	return _material


static func glass() -> StandardMaterial3D:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.albedo_color = Color(0.62, 0.74, 0.8, 0.22)
		_glass.metallic = 0.4
		_glass.metallic_specular = 0.9
		_glass.roughness = 0.04
		_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _glass


static func clear_cache() -> void:
	_material = null
	_glass = null

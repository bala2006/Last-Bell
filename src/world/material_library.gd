extends RefCounted
## PBR terrain atlas. The PNG atlas (tools/generate_materials.py) supplies rows 0-3; the
## crown crates and arena tiles (rows 4-5) are painted natively by LastBellTextures.

const TILE := 64
const PAD := 8
const CELL := TILE + PAD * 2
const COLS := 8
const ROWS := 6
const CRATE_SIDE := 14
const CRATE_TOP := 15
const CRATE_BOTTOM := 16


static func atlas(kind: String) -> Texture2D:
	return LastBellTextures.atlas(kind)


static func tile(index: int, kind := "albedo") -> Texture2D:
	return LastBellTextures.tile(index, kind)


static func cloth() -> Texture2D:
	return LastBellTextures.cloth()


static func paint_crate(index: int, kind: String) -> Image:
	return LastBellTextures.paint_crate(index, kind)

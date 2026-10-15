extends RefCounted
## Arena-specific 64px PBR tiles (atlas slots 32-47), painted natively by LastBellTextures.

const SIZE := 64
const FIRST := 32
const COUNT := 16

enum { ASPHALT = 32, LINE_YELLOW, CARPET, DRYWALL, MARBLE, STEEL, BARS, FENCE,
	CONCRETE_GREY, TURF_LIGHT, TURF_DARK, TRACK, SEAT_RED, SEAT_BLUE, LINOLEUM, HAZARD }


## Returns {"albedo": Image, "normal": Image, "orm": Image} for an extra atlas slot.
static func tile(index: int) -> Dictionary:
	return LastBellTextures.extra_tile(index)

## Arena registry. Each arena is a 160x160 voxel map (built by its map script) plus a
## lighting theme: Poly Haven HDRI sky, sun energy, exposure and fog. Every arena shares the same ring, rules and balance.

const ORDER := ["schoolyard", "office", "prison", "stadium"]
const DEFAULT := "schoolyard"

const ARENAS := {
	"schoolyard": {
		"name": "SCHOOLYARD", "short": "SCHOOLYARD", "icon": "school", "color": "#ffc93c",
		"desc": "Brick school, bell tower, playground, bus loop and gardens.",
		"script": "res://src/world/maps/schoolyard_map.gd",
		"theme": {
			"hdri": "kloofendal_48d_partly_cloudy_puresky", "sun_energy": 2.6, "sky_energy": 1.0, "exposure": 0.95, "fog": "#c4d4e4", "fog_density": 0.0015, "min_sun_height": 0.45,
			"props": {"turf": "#88a66b", "brick": "#ca865e", "path": "#e1d2ad", "foliage": "#8fbc55", "foliage_alt": "#5f9a3c", "stone": "#cfc6b2", "metal": "#9aa3ad", "wood": "#c08e5c", "ink": "#241c2e"},
		},
	},
	"office": {
		"name": "OFFICE PARK", "short": "OFFICE", "icon": "office", "color": "#4ee6ff",
		"desc": "Glass HQ, cubicle floors, a parking garage and rooftop helipad.",
		"script": "res://src/world/maps/office_map.gd",
		"theme": {
			"hdri": "qwantani_puresky", "sun_energy": 2.8, "sky_energy": 1.1, "exposure": 0.95, "fog": "#cdd9e6", "fog_density": 0.0008, "min_sun_height": 0.4,
			"props": {"turf": "#80a58a", "brick": "#b2c3d0", "path": "#dce3e4", "foliage": "#82ad55", "foliage_alt": "#5d8f42", "stone": "#b8bec6", "metal": "#8e9aa6", "wood": "#a98a6b", "ink": "#1c2430"},
		},
	},
	"prison": {
		"name": "IRON GATE PRISON", "short": "PRISON", "icon": "prison", "color": "#ff8a3d",
		"desc": "Two-tier cell blocks, guard towers, searchlights and the yard.",
		"script": "res://src/world/maps/prison_map.gd",
		"theme": {
			"hdri": "industrial_sunset_puresky", "sun_energy": 2.3, "sky_energy": 1.0, "exposure": 1.05, "fog": "#d8b090", "fog_density": 0.0022, "min_sun_height": 0.24, "sun_whiten": 0.15,
			"props": {"turf": "#969767", "brick": "#a3937c", "path": "#c6b38e", "foliage": "#a8924f", "foliage_alt": "#7d6a37", "stone": "#c2ad86", "metal": "#7e7a72", "wood": "#8f6f4c", "ink": "#2b1f18"},
		},
	},
	"stadium": {
		"name": "LAST BELL STADIUM", "short": "STADIUM", "icon": "stadium", "color": "#3ddc84",
		"desc": "Floodlit pitch, tiered stands, tunnels and a trophy podium.",
		"script": "res://src/world/maps/stadium_map.gd",
		"theme": {
			"hdri": "qwantani_dusk_2_puresky", "sun_energy": 1.2, "sky_energy": 0.9, "exposure": 0.95, "fog": "#7a6f8e", "fog_density": 0.0012, "min_sun_height": 0.2, "sun_whiten": 0.1,
			"props": {"turf": "#419b79", "brick": "#8795af", "path": "#b5c1ca", "foliage": "#3f5e35", "foliage_alt": "#2b4526", "stone": "#5c6070", "metal": "#6d7484", "wood": "#7a5c3e", "ink": "#12122a"},
		},
	},
}


static func get_arena(id: String) -> Dictionary:
	return ARENAS.get(id, ARENAS[DEFAULT])


static func valid(id: String) -> bool:
	return ARENAS.has(id)


static func color(id: String) -> Color:
	return Color(get_arena(id)["color"])

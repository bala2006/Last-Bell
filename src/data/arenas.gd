## Arena registry. Each arena is a 160x160 voxel map (built by its map script) plus a
## lighting/horizon theme. Every arena shares the same ring, rules and balance.

const ORDER := ["schoolyard", "office", "prison", "stadium"]
const DEFAULT := "schoolyard"

const ARENAS := {
	"schoolyard": {
		"name": "SCHOOLYARD", "short": "SCHOOLYARD", "icon": "school", "color": "#ffc93c",
		"desc": "Brick school, bell tower, playground, bus loop and gardens.",
		"script": "res://src/world/maps/schoolyard_map.gd",
		"theme": {
			"sun_rot": Vector3(-34, -48, 0), "sun_color": "#ffd8a6", "sun_energy": 1.85,
			"ambient": "#ffe8cc", "ambient_energy": 0.55, "exposure": 1.05,
			"zenith": "#295bb8", "horizon": "#b3dbff", "glow": "#ffbd75", "ground": "#5c754d", "clouds": 0.55,
			"fog": "#cfe2f5", "land": "#6f9a45", "hills": ["#6a9a4a", "#8fb05c"], "trees": ["#4f8a35", "#7fb04a"],
			"props": {"turf": "#88a66b", "brick": "#ca865e", "path": "#e1d2ad", "foliage": "#8fbc55", "foliage_alt": "#5f9a3c", "stone": "#cfc6b2", "metal": "#9aa3ad", "wood": "#c08e5c", "ink": "#241c2e"},
		},
	},
	"office": {
		"name": "OFFICE PARK", "short": "OFFICE", "icon": "office", "color": "#4ee6ff",
		"desc": "Glass HQ, cubicle floors, a parking garage and rooftop helipad.",
		"script": "res://src/world/maps/office_map.gd",
		"theme": {
			"sun_rot": Vector3(-50, -28, 0), "sun_color": "#fff1dc", "sun_energy": 1.75,
			"ambient": "#e4edff", "ambient_energy": 0.62, "exposure": 1.0,
			"zenith": "#2f6fd6", "horizon": "#c6e0fa", "glow": "#ffe2b8", "ground": "#666a70", "clouds": 0.45,
			"fog": "#dbe6f2", "land": "#7f8c6c", "hills": ["#7f9a6a", "#9aac7c"], "trees": ["#5a8f3e", "#82ad55"],
			"skyline": ["#8ea2b8", "#c8d5e3"],
			"props": {"turf": "#80a58a", "brick": "#b2c3d0", "path": "#dce3e4", "foliage": "#82ad55", "foliage_alt": "#5d8f42", "stone": "#b8bec6", "metal": "#8e9aa6", "wood": "#a98a6b", "ink": "#1c2430"},
		},
	},
	"prison": {
		"name": "IRON GATE PRISON", "short": "PRISON", "icon": "prison", "color": "#ff8a3d",
		"desc": "Two-tier cell blocks, guard towers, searchlights and the yard.",
		"script": "res://src/world/maps/prison_map.gd",
		"theme": {
			"sun_rot": Vector3(-17, -72, 0), "sun_color": "#ffb47a", "sun_energy": 1.55,
			"ambient": "#f2cdb0", "ambient_energy": 0.48, "exposure": 1.05,
			"zenith": "#3a4d8f", "horizon": "#f5b48a", "glow": "#ff8c4d", "ground": "#73614c", "clouds": 0.3, "stars": 0.25,
			"fog": "#e9bd98", "land": "#b49a6c", "hills": ["#a8875a", "#c9a774"],
			"props": {"turf": "#969767", "brick": "#a3937c", "path": "#c6b38e", "foliage": "#a8924f", "foliage_alt": "#7d6a37", "stone": "#c2ad86", "metal": "#7e7a72", "wood": "#8f6f4c", "ink": "#2b1f18"},
		},
	},
	"stadium": {
		"name": "LAST BELL STADIUM", "short": "STADIUM", "icon": "stadium", "color": "#3ddc84",
		"desc": "Floodlit pitch, tiered stands, tunnels and a trophy podium.",
		"script": "res://src/world/maps/stadium_map.gd",
		"theme": {
			"sun_rot": Vector3(-10, -118, 0), "sun_color": "#ffa585", "sun_energy": 0.95,
			"ambient": "#c4bdff", "ambient_energy": 0.55, "exposure": 1.12,
			"zenith": "#141a52", "horizon": "#a46fae", "glow": "#ff8a73", "ground": "#33333f", "clouds": 0.35, "stars": 0.9,
			"fog": "#6f6491", "land": "#3d5a35", "hills": ["#2f4630", "#3e5a3a"], "trees": ["#2e4a2a", "#3f5e35"],
			"skyline": ["#2a2f48", "#3d4466"],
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

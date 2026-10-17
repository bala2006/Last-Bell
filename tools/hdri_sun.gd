extends SceneTree
## Finds the sun in each arena HDRI (brightest smoothed region of the equirect image)
## and writes its direction, colour and energy to res://assets/game/sky/suns.json,
## so the shadow-casting DirectionalLight3D matches the sky it is drawn under.
##   godot --headless --path . --script res://tools/hdri_sun.gd

func _initialize() -> void:
	var result := {}
	var directory := DirAccess.open("res://assets/game/sky")
	for file in directory.get_files():
		if not file.ends_with(".hdr"): continue
		var image := Image.load_from_file(ProjectSettings.globalize_path("res://assets/game/sky/" + file))
		if image == null:
			push_error("Cannot read " + file)
			continue
		image.resize(256, 128, Image.INTERPOLATE_CUBIC)
		var best := -1.0
		var best_pixel := Vector2i.ZERO
		var total := Color(0, 0, 0)
		for y in 64:
			for x in 256:
				var c := image.get_pixel(x, y)
				total += c
				var luminance := c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722
				if luminance > best:
					best = luminance
					best_pixel = Vector2i(x, y)
		# Equirect: u = 0.5 + atan2(x, -z) / TAU, v = acos(y) / PI (Godot panorama convention).
		var u := (best_pixel.x + 0.5) / 256.0
		var v := (best_pixel.y + 0.5) / 128.0
		var phi := (u - 0.5) * TAU
		var theta := v * PI
		var direction := Vector3(sin(theta) * sin(phi), cos(theta), -sin(theta) * cos(phi)).normalized()
		var sun := image.get_pixel(best_pixel.x, best_pixel.y)
		var average := total / (256.0 * 64.0)
		var tint := Color(sun.r, sun.g, sun.b).lightened(0.0)
		var peak := maxf(tint.r, maxf(tint.g, tint.b))
		result[file.get_basename()] = {
			"direction": [direction.x, direction.y, direction.z],
			"elevation_deg": rad_to_deg(asin(clampf(direction.y, -1.0, 1.0))),
			"color": Color(tint.r / peak, tint.g / peak, tint.b / peak).to_html(false),
			"sun_luminance": best,
			"sky_luminance": average.r * 0.2126 + average.g * 0.7152 + average.b * 0.0722,
		}
		print("HDRI_SUN ", file, " ", result[file.get_basename()])
	var out := FileAccess.open("res://assets/game/sky/suns.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(result, "\t", true))
	out.close()
	quit()

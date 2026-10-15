extends SceneTree
## Renders the Android launcher icons from the in-game vector bell.
## godot --headless --path . -s res://tools/make_icons.gd

const Icon = preload("res://src/ui/icon.gd")
const OUT := "res://assets/icons/"
const NAVY := Color("#16204a")
const BLUE := Color("#2f5fd0")
const GOLD := Color("#ffc93c")


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	_save(_background(192, true), "launcher_192.png", _bell(192, 0.62))
	_save(_background(432, false), "adaptive_background_432.png")
	# Adaptive foregrounds must keep artwork inside the central 66% safe zone.
	_save(Image.create_empty(432, 432, false, Image.FORMAT_RGBA8), "adaptive_foreground_432.png", _bell(432, 0.5))
	_save(_background(512, true), "icon_512.png", _bell(512, 0.62))
	print("ICONS_WRITTEN")
	quit(0)


func _background(px: int, rounded: bool) -> Image:
	var image := Image.create_empty(px, px, false, Image.FORMAT_RGBA8)
	var r := px * 0.22
	for y in px:
		for x in px:
			var t := Vector2(x, y).distance_to(Vector2(px * 0.5, px * 0.38)) / (px * 0.8)
			var c := BLUE.lerp(NAVY, clampf(t, 0.0, 1.0))
			if rounded:
				var q := Vector2(maxf(absf(x + 0.5 - px * 0.5) - (px * 0.5 - r), 0.0), maxf(absf(y + 0.5 - px * 0.5) - (px * 0.5 - r), 0.0))
				c.a = clampf(r - q.length() + 0.5, 0.0, 1.0)
			image.set_pixel(x, y, c)
	return image


func _bell(px: int, fraction: float) -> Image:
	var size := int(px * fraction)
	var image := Icon.texture("bell", size, GOLD).get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image


func _save(base: Image, file: String, overlay: Image = null) -> void:
	if overlay != null:
		var at := (base.get_size() - overlay.get_size()) / 2
		var shadow := overlay.duplicate() as Image
		for y in shadow.get_height():
			for x in shadow.get_width():
				shadow.set_pixel(x, y, Color(0, 0, 0, shadow.get_pixel(x, y).a * 0.35))
		base.blend_rect(shadow, Rect2i(Vector2i.ZERO, shadow.get_size()), at + Vector2i(0, base.get_height() / 48))
		base.blend_rect(overlay, Rect2i(Vector2i.ZERO, overlay.get_size()), at)
	base.save_png(OUT + file)

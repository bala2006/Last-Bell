extends Node
## Player settings: graphics quality, controls, audio, haptics and touch mode.
## Persisted to user://settings.cfg and applied immediately.

signal changed

const PATH := "user://settings.cfg"
const QUALITY_NAMES := ["LOW", "MEDIUM", "HIGH", "ULTRA"]
const FPS_OPTIONS := [30, 60, 90, 120, 0]
const REMAPPABLE := {
	"move_forward": "Forward", "move_back": "Back", "move_left": "Left", "move_right": "Right",
	"jump": "Jump", "hit": "Tag / Hit", "power_1": "Power 1", "power_2": "Power 2",
}

var quality = -1 ## -1 picks automatically from the device.
var dynamic_resolution = false
var adaptive_frame_pacing = true
var fps_limit = 60
var look_sensitivity = 1.0
var touch_look_sensitivity = 1.0
var invert_y = false
var camera_shake = true
var master_volume = 0.9
var music_volume = 0.5
var sfx_volume = 0.9
var haptics = true
var touch_mode = 0 ## 0 automatic, 1 always on, 2 always off.
var show_fps = false
var _default_events: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for action: String in REMAPPABLE:
		if InputMap.has_action(action):
			_default_events[action] = InputMap.action_get_events(action).duplicate()
	load_settings()
	apply()


func is_mobile() -> bool:
	for feature in ["mobile", "android", "ios", "web_android", "web_ios"]:
		if OS.has_feature(feature):
			return true
	return false


func effective_quality() -> int:
	if quality >= 0:
		return clampi(quality, 0, QUALITY_NAMES.size() - 1)
	if is_mobile():
		return 0 if OS.get_processor_count() <= 4 else 1
	return 2


func quality_name() -> String:
	return ("AUTO (%s)" % QUALITY_NAMES[effective_quality()]) if quality < 0 else QUALITY_NAMES[quality]


## Rendering budget for the current quality level. The game applies these to the scene.
## `terrain_lit` is the big one: the voxel mesher already bakes ambient occlusion and
## face shading into the vertex colours (voxel_kernel.cpp), so an unshaded terrain is
## one texture fetch per pixel instead of full PBR plus every light and both shadow
## cascades. Low profiles read that bake instead of re-lighting it per pixel.
func quality_profile() -> Dictionary:
	return profile_for(effective_quality(), is_mobile())


func profile_for(level: int, _mobile := false) -> Dictionary:
	# Desktop rendering tiers. "level" drives shadow atlas, filter and effect quality in
	# LastBellSky; ssil/ssr/sdfgi/volumetric are Forward+ global-illumination features.
	var tiers := [
		{"shadows": true, "shadow_distance": 60.0, "ssao": false, "ssil": false, "ssr": false, "sdfgi": false, "volumetric": false, "glow": true, "taa": false, "scale": 0.8, "min_scale": 0.6, "detail": 18.0, "foliage": 45.0, "trees": 90.0, "fx": 0.6, "trails": false},
		{"shadows": true, "shadow_distance": 90.0, "ssao": true, "ssil": false, "ssr": false, "sdfgi": false, "volumetric": false, "glow": true, "taa": false, "scale": 0.9, "min_scale": 0.7, "detail": 24.0, "foliage": 65.0, "trees": 130.0, "fx": 0.8, "trails": true},
		{"shadows": true, "shadow_distance": 120.0, "ssao": true, "ssil": true, "ssr": true, "sdfgi": false, "volumetric": false, "glow": true, "taa": true, "scale": 1.0, "min_scale": 0.75, "detail": 30.0, "foliage": 85.0, "trees": 170.0, "fx": 1.0, "trails": true},
		{"shadows": true, "shadow_distance": 150.0, "ssao": true, "ssil": true, "ssr": true, "sdfgi": true, "volumetric": true, "glow": true, "taa": true, "scale": 1.0, "min_scale": 0.85, "detail": 40.0, "foliage": 110.0, "trees": 220.0, "fx": 1.0, "trails": true},
	]
	var profile: Dictionary = tiers[clampi(level, 0, 3)].duplicate()
	profile["level"] = clampi(level, 0, 3)
	profile["msaa"] = Viewport.MSAA_DISABLED
	profile["prop_distance"] = [70.0, 100.0, 140.0, 180.0][clampi(level, 0, 3)]
	profile["prop_lit"] = true
	profile["terrain_lit"] = true
	return profile


func use_touch() -> bool:
	if touch_mode == 1:
		return true
	if touch_mode == 2:
		return false
	return is_mobile()


func vibrate(milliseconds: int) -> void:
	if haptics and is_mobile():
		Input.vibrate_handheld(milliseconds)


func ensure_buses() -> void:
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			var index = AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus_name)
			AudioServer.set_bus_send(index, "Master")
			if bus_name == "SFX":
				var room = AudioEffectReverb.new()
				room.room_size = 0.32
				room.damping = 0.6
				room.wet = 0.08
				room.dry = 1.0
				AudioServer.add_bus_effect(index, room)
	if AudioServer.get_bus_effect_count(0) == 0:
		var limiter = AudioEffectHardLimiter.new()
		limiter.ceiling_db = -0.6
		AudioServer.add_bus_effect(0, limiter)


func apply() -> void:
	ensure_buses()
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master_volume, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(music_volume, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(maxf(sfx_volume, 0.0001)))
	Engine.max_fps = fps_limit
	changed.emit()


func save_settings(path := PATH) -> void:
	var config = ConfigFile.new()
	for key in ["quality", "dynamic_resolution", "adaptive_frame_pacing", "fps_limit", "look_sensitivity", "touch_look_sensitivity", "invert_y", "camera_shake", "master_volume", "music_volume", "sfx_volume", "haptics", "touch_mode", "show_fps"]:
		config.set_value("settings", key, get(key))
	for action: String in REMAPPABLE:
		if InputMap.has_action(action):
			config.set_value("controls", action, InputMap.action_get_events(action))
	config.save(path)


func load_settings(path := PATH) -> void:
	var config = ConfigFile.new()
	if config.load(path) != OK:
		return
	var keys: PackedStringArray = config.get_section_keys("settings") if config.has_section("settings") else PackedStringArray()
	for key in keys:
		var value: Variant = config.get_value("settings", key)
		if key in self and typeof(value) in [typeof(get(key)), TYPE_INT, TYPE_FLOAT]:
			set(key, value)
	quality = clampi(quality, -1, QUALITY_NAMES.size() - 1)
	dynamic_resolution = false
	for action: String in REMAPPABLE:
		var events: Array = config.get_value("controls", action, [])
		if events.is_empty() or not InputMap.has_action(action):
			continue
		InputMap.action_erase_events(action)
		for event in events:
			if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton or event is InputEventJoypadMotion:
				InputMap.action_add_event(action, event)


func commit() -> void:
	apply()
	save_settings()


func rebind(action: String, event: InputEvent) -> void:
	# Keep gamepad bindings; replace the keyboard/mouse binding.
	var kept: Array[InputEvent] = []
	for existing in InputMap.action_get_events(action):
		if existing is InputEventJoypadButton or existing is InputEventJoypadMotion:
			kept.append(existing)
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, event)
	for existing in kept:
		InputMap.action_add_event(action, existing)
	save_settings()


func reset_bindings() -> void:
	for action: String in _default_events:
		InputMap.action_erase_events(action)
		for event: InputEvent in _default_events[action]:
			InputMap.action_add_event(action, event)
	save_settings()


func binding_name(action: String) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventMouseButton:
			return ["", "LMB", "RMB", "MMB"][clampi(event.button_index, 0, 3)] if event.button_index <= 3 else "MOUSE %d" % event.button_index
		if event is InputEventKey:
			var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
			return OS.get_keycode_string(code).to_upper()
	return "-"

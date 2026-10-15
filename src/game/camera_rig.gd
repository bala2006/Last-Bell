extends LastBellCameraRig
## Logic is compiled from native/spec/camera_rig.gd.
const Actor = preload("res://src/game/actor.gd")
const SHOULDER := 0.85
const PITCH_MIN := -0.75
const PITCH_MAX := 1.25
const MOUSE_SENSITIVITY := 0.0026
const SHOWCASE := { "home": {"distance": 4.3, "height": 1.05, "offset": -1.05, "yaw": 0.35, "fov": 50.0}, "locker": {"distance": 3.3, "height": 1.0, "offset": -0.75, "yaw": 0.0, "fov": 46.0}, "shop": {"distance": 3.6, "height": 1.05, "offset": 0.95, "yaw": -0.25, "fov": 48.0}, "wide": {"distance": 9.0, "height": 3.4, "offset": 0.0, "yaw": 0.6, "fov": 55.0}, }

func _init(game: Node3D, cam: Camera3D) -> void:
	native_initialize(game, cam)

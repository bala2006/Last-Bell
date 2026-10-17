extends LastBellCameraRig
## Logic is compiled from native/spec/camera_rig.gd.
const Actor = preload("res://src/game/actor.gd")
const SHOULDER := 0.85
const PITCH_MIN := -0.75
const PITCH_MAX := 1.25
const MOUSE_SENSITIVITY := 0.0026
const SHOWCASE := { "home": {"distance": 6.8, "height": 1.2, "offset": -1.9, "yaw": 0.35, "fov": 44.0}, "locker": {"distance": 5.2, "height": 1.15, "offset": -2.05, "yaw": 0.0, "fov": 44.0}, "shop": {"distance": 6.0, "height": 1.15, "offset": -1.8, "yaw": -0.25, "fov": 46.0}, "wide": {"distance": 9.0, "height": 3.4, "offset": 0.0, "yaw": 0.6, "fov": 55.0}, }

func _init(game: Node3D, cam: Camera3D) -> void:
	native_initialize(game, cam)

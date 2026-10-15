@tool
extends Node

func _init() -> void:
	if not Engine.is_editor_hint():
		return
	var settings = EditorInterface.get_editor_settings()
	settings.set_setting("export/android/java_sdk_path", "C:/Program Files/Java/jdk-17")
	settings.set_setting("export/android/android_sdk_path", "C:/Users/balac/AppData/Local/Android/Sdk")
	settings.set_setting("export/android/debug_keystore", "C:/Users/balac/.android/debug.keystore")
	ResourceSaver.save(settings, OS.get_config_dir() + "/Godot/editor_settings-4.7.tres")
	queue_free.call_deferred()

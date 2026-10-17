@tool
extends "res://addons/godot_ai/testing/test_suite.gd"

const SettingsModel = preload("res://src/core/settings.gd")
const TEST_PATH := "res://.godot/verification/settings-controls-test.cfg"


func suite_name() -> String:
	return "last_bell_settings"


func test_saved_controls_keep_keyboard_and_analog_gamepad_movement() -> void:
	var original := InputMap.action_get_events("move_forward")
	var settings := SettingsModel.new()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	var axis := InputEventJoypadMotion.new()
	axis.axis = JOY_AXIS_LEFT_Y
	axis.axis_value = -1.0
	InputMap.action_erase_events("move_forward")
	InputMap.action_add_event("move_forward", key)
	InputMap.action_add_event("move_forward", axis)
	DirAccess.make_dir_recursive_absolute("res://.godot/verification")
	settings.save_settings(TEST_PATH)
	InputMap.action_erase_events("move_forward")
	settings.load_settings(TEST_PATH)
	var restored := InputMap.action_get_events("move_forward")
	var keyboard_present := false
	var analog_present := false
	for event in restored:
		if event is InputEventKey:
			keyboard_present = event.physical_keycode == KEY_W
		if event is InputEventJoypadMotion:
			analog_present = event.axis == JOY_AXIS_LEFT_Y and is_equal_approx(event.axis_value, -1.0)
	InputMap.action_erase_events("move_forward")
	for event in original:
		InputMap.action_add_event("move_forward", event)
	DirAccess.remove_absolute(TEST_PATH)
	settings.free()
	assert_eq(restored.size(), 2, "Reloading settings keeps both movement bindings")
	assert_true(keyboard_present, "Reloading settings keeps keyboard movement")
	assert_true(analog_present, "Reloading settings keeps analog gamepad movement")

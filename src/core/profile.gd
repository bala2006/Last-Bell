extends Node
## Save-file owner for the progression model. UI and game mutate `model`, then call commit().

signal changed

const ProfileModel = preload("res://src/core/profile_model.gd")
const PATH := "user://profile.json"

var model = ProfileModel.new()
var suppress_save = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_profile()
	model.ensure_day(today())


func today() -> String:
	return Time.get_date_string_from_system()


func load_profile() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var text = FileAccess.get_file_as_string(PATH)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		model.load_from(parsed)


func save() -> void:
	if suppress_save:
		return
	var temp = PATH + ".tmp"
	var file = FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_warning("Profile could not be saved: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(model.data))
	file.close()
	var dir = DirAccess.open("user://")
	if dir.file_exists("profile.json"):
		dir.remove("profile.json")
	dir.rename("profile.json.tmp", "profile.json")


func commit() -> void:
	save()
	changed.emit()


func reset() -> void:
	model = ProfileModel.new()
	model.ensure_day(today())
	commit()

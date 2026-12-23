class_name SaveRepository
extends RefCounted
## JSON saves. Writes to a temp file first and keeps the previous version as backup.

const SLOTS: Array[String] = ["auto", "1", "2", "3"]

var _folder: String


func _init(folder := "user://saves") -> void:
	_folder = folder
	DirAccess.make_dir_recursive_absolute(folder)


func save(slot: String, state: GameState) -> Error:
	var path := _path(slot)
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var data := state.to_dict()
	data.saved_at = Time.get_datetime_string_from_system(false, true)
	file.store_string(JSON.stringify(data, "\t"))
	var error := file.get_error()
	file.close()
	if error != OK:
		return error
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(path + ".tmp", path)


## Falls back to the backup if the main file is damaged. Null when neither works.
func load_state(slot: String) -> GameState:
	for path in [_path(slot), _path(slot) + ".bak"]:
		var raw := _read(path)
		if raw.is_empty():
			continue
		var state := GameState.from_dict(raw)
		if state:
			return state
	return null


## The main file itself can be loaded, without help from the backup.
func is_readable(slot: String) -> bool:
	return GameState.from_dict(_read(_path(slot))) != null


## {} for an empty slot, else what the menu needs to describe it.
func summary(slot: String) -> Dictionary:
	var state := load_state(slot)
	if state == null:
		return {}
	return {"name": state.trainer.name, "level": state.trainer.level, "ryo": state.ryo,
		"play_seconds": state.play_seconds, "saved_at": _read(_path(slot)).get("saved_at", "")}


func _path(slot: String) -> String:
	return "%s/partida_%s.json" % [_folder, slot]


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	return json.data

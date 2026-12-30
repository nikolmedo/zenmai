class_name UpdateInstaller
extends RefCounted
## Puts a downloaded package in the place of the running game. Neither system lets a running program be overwritten, but
## both let it be renamed: the old one steps aside as ".old" and the next start removes it.

const LEFTOVERS := [".old", ".new", ".unpacked"]

var target: String ## the .exe on Windows, the whole .app on macOS
## What to start once swapped. Read now: macOS answers with where the program is, which after the swap is ".old".
var program := OS.get_executable_path()


func _init(path := "") -> void:
	target = path
	if target == "":
		target = program
		if OS.get_name() == "macOS":
			target = target.get_base_dir().get_base_dir().get_base_dir() # Zenmai.app/Contents/MacOS/Zenmai


## macOS runs an app that was never moved out of Downloads from a read-only copy.
func is_translocated() -> bool:
	return "/AppTranslocation/" in target


func can_replace() -> bool:
	if is_translocated():
		return false
	var probe := target + ".probe"
	var file := FileAccess.open(probe, FileAccess.WRITE)
	if file == null:
		return false
	file.close()
	return DirAccess.remove_absolute(probe) == OK


## Leaves the program of the package beside the installed one. Takes a second or more: call it off the main thread.
func unpack(package: String) -> bool:
	_remove(target + ".new")
	return _unpack_app(package) if target.ends_with(".app") else _unpack_exe(package)


## Swaps the two programs. From here on the game cannot load its own resources: restart at once.
func swap() -> bool:
	_remove(target + ".old")
	if DirAccess.rename_absolute(target, target + ".old") != OK:
		return false
	if DirAccess.rename_absolute(target + ".new", target) == OK:
		return true
	DirAccess.rename_absolute(target + ".old", target)
	return false


func has_leftovers() -> bool:
	return LEFTOVERS.any(func(suffix: String) -> bool: return _exists(target + suffix))


## False while the previous program is still closing.
func remove_leftovers() -> bool:
	for suffix: String in LEFTOVERS:
		_remove(target + suffix)
	return not has_leftovers()


func _unpack_exe(package: String) -> bool:
	var zip := ZIPReader.new()
	if zip.open(package) != OK:
		return false
	var program := zip.read_file("Zenmai.exe")
	zip.close()
	if program.is_empty():
		return false
	var file := FileAccess.open(target + ".new", FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(program)
	file.close()
	return FileAccess.get_size(target + ".new") == program.size()


## ditto keeps the permissions, links and signature of the bundle; ZIPReader would lose them.
func _unpack_app(package: String) -> bool:
	var folder := target + ".unpacked"
	_remove(folder)
	var moved := false
	if OS.execute("/usr/bin/ditto", ["-x", "-k", package, folder]) == 0:
		for entry in DirAccess.get_directories_at(folder):
			if entry.ends_with(".app"):
				moved = DirAccess.rename_absolute(folder.path_join(entry), target + ".new") == OK
				break
	_remove(folder)
	return moved


func _exists(path: String) -> bool:
	return FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path)


func _remove(path: String) -> void:
	if DirAccess.dir_exists_absolute(path):
		OS.execute("/bin/rm", ["-rf", path])
	elif FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

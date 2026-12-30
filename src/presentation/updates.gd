extends Node
## Autoload. When the game opens it looks for a newer release, downloads the package of this build while the player goes
## about their business, and puts it in place when they ask. Without network, or in a build that is not a release, it
## says nothing.

signal changed

## BY_HAND: there is one, but it cannot be put in place. CUT: the download did not finish; the next start goes on with it.
enum State { NONE, DOWNLOADING, READY, INSTALLING, BY_HAND, CUT }

const FOLDER := "user://updates"
const HEADERS: PackedStringArray = ["User-Agent: Zenmai", "Accept: application/vnd.github+json"]

var state := State.NONE
var installed: String = ProjectSettings.get_setting("application/config/version", "")
var version := "" ## the one on offer
var asked := false ## the player has already been asked in this run
var progress := 0.0 ## of the download, 0-1
var _sha256 := ""
var _request: HTTPRequest
var _had := 0
var _size := 1
var _installer: UpdateInstaller


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.has_feature("template"):
		return
	_installer = UpdateInstaller.new()
	print("Updates: running ", _installer.program)
	_clean_up()
	var headless := DisplayServer.get_name() == "headless"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("update-from="): # how release.yml tries the swap on each system
			await _install(arg.trim_prefix("update-from="), ["--headless", "--quit-after", "2000"] if headless else [])
			if state == State.BY_HAND:
				get_tree().quit(1)
			return
	if not headless and not ReleaseFeed.parse_version(installed).is_empty():
		_look()


func _process(_delta: float) -> void:
	if _request:
		progress = clampf(float(_had + _request.get_downloaded_bytes()) / _size, 0.0, 1.0)


func is_translocated() -> bool:
	return _installer != null and _installer.is_translocated()


func install() -> void:
	if state != State.READY:
		return
	_become(State.INSTALLING)
	var path := ProjectSettings.globalize_path(_package())
	if await _in_background(func() -> bool: return FileAccess.get_sha256(path) == _sha256):
		_install(path, [])
		return
	# Damaged since it was downloaded: it is downloaded once more, and the player asked again.
	DirAccess.remove_absolute(path)
	version = ""
	asked = false
	_become(State.NONE)
	_look()


func open_page() -> void:
	OS.shell_open(ReleaseFeed.PAGE)


func _look() -> void:
	var package := ReleaseFeed.package_name(OS.get_name(), Engine.get_architecture_name())
	if package == "":
		return
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var releases: Variant = await _fetch_releases()
	if not releases is Array:
		_offer_downloaded()
		return
	var release := ReleaseFeed.newest(releases, package, installed)
	version = release.get("version", "")
	_sha256 = release.get("sha256", "")
	_forget_others()
	if release.is_empty():
		return
	if not _installer.can_replace():
		_become(State.BY_HAND)
	elif FileAccess.file_exists(_package()):
		_become(State.READY)
	else:
		_become(State.DOWNLOADING)
		_become(State.READY if await _download(release) else State.CUT)


func _fetch_releases() -> Variant:
	var request := HTTPRequest.new()
	request.use_threads = true
	request.timeout = 15.0
	add_child(request)
	var body: Variant = null
	if request.request(ReleaseFeed.LIST, HEADERS) == OK:
		var answer: Array = await request.request_completed
		if answer[0] == HTTPRequest.RESULT_SUCCESS and answer[1] == 200:
			body = JSON.parse_string(answer[3].get_string_from_utf8())
	request.queue_free()
	return body


## Without network, what an earlier run left ready is still good.
func _offer_downloaded() -> void:
	var pattern := RegEx.create_from_string("^(.+)-([0-9a-f]{64})\\.zip$")
	for file in DirAccess.get_files_at(FOLDER):
		var hit := pattern.search(file)
		if hit and ReleaseFeed.is_newer(hit.get_string(1), version if version else installed):
			version = hit.get_string(1)
			_sha256 = hit.get_string(2)
	if version != "":
		_become(State.READY if _installer.can_replace() else State.BY_HAND)


## Goes on from where a previous run left it, and only keeps a file that matches what GitHub says it is.
## What arrives goes to ".more" and is then joined to ".part": asked to resume into the same file, HTTPRequest empties it.
func _download(release: Dictionary) -> bool:
	var part := _package().trim_suffix("zip") + "part"
	var more := _package().trim_suffix("zip") + "more"
	await _in_background(_join.bind(part, more))
	var had := FileAccess.get_size(part) if FileAccess.file_exists(part) else 0
	if had < release.size:
		var request := HTTPRequest.new()
		request.use_threads = true
		request.download_file = more
		request.keep_partial_download = true
		add_child(request)
		_request = request
		_had = had
		_size = maxi(release.size, 1)
		var headers := HEADERS.duplicate()
		if had > 0:
			headers.append("Range: bytes=%d-" % had)
		var answer: Array = [HTTPRequest.RESULT_CANT_CONNECT, 0]
		if request.request(release.url, headers) == OK:
			answer = await request.request_completed
		_request = null
		request.queue_free()
		if answer[1] not in [0, 200, 206]: # 0 when the connection falls half way: what arrived is good
			DirAccess.remove_absolute(more)
			return false
		if answer[1] == 200 and had > 0: # the server sent it whole
			DirAccess.remove_absolute(part)
		if answer[0] != HTTPRequest.RESULT_SUCCESS:
			return false # what arrived stays for the next time
	var good: bool = await _in_background(func() -> bool: return _join(part, more) and FileAccess.get_sha256(part) == release.sha256)
	if not good:
		DirAccess.remove_absolute(part)
		return false
	return DirAccess.rename_absolute(part, _package()) == OK


## Adds `more` at the end of `part` and removes it.
func _join(part: String, more: String) -> bool:
	if not FileAccess.file_exists(more):
		return true
	if not FileAccess.file_exists(part):
		return DirAccess.rename_absolute(more, part) == OK
	var whole := FileAccess.open(part, FileAccess.READ_WRITE)
	var rest := FileAccess.open(more, FileAccess.READ)
	if whole == null or rest == null:
		return false
	whole.seek_end()
	while rest.get_position() < rest.get_length():
		whole.store_buffer(rest.get_buffer(1 << 20))
	rest.close()
	whole.close()
	return DirAccess.remove_absolute(more) == OK


func _install(package: String, arguments: PackedStringArray) -> void:
	_become(State.INSTALLING)
	var unpacked: bool = await _in_background(_installer.unpack.bind(package))
	if unpacked and _installer.swap():
		if OS.get_name() == "macOS": # Godot's own restart would start the previous program, see `program`
			OS.create_process(_installer.program, arguments)
		else:
			OS.set_restart_on_exit(true, arguments)
		get_tree().quit()
		return
	printerr("The update could not be put in place")
	_installer.remove_leftovers()
	_become(State.BY_HAND)


func _in_background(work: Callable) -> bool:
	var result := [false]
	var task := WorkerThreadPool.add_task(func() -> void: result[0] = work.call())
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	return result[0]


func _clean_up() -> void:
	if not _installer.has_leftovers():
		return
	for attempt in 40: # the previous program may take a moment to close
		if state == State.INSTALLING:
			return
		if _installer.remove_leftovers():
			print("Updated: the previous version is gone")
			return
		await get_tree().create_timer(0.5).timeout


func _package() -> String:
	return "%s/%s-%s.zip" % [FOLDER, version, _sha256]


func _forget_others() -> void:
	for file in DirAccess.get_files_at(FOLDER):
		if version == "" or not file.begins_with("%s-%s." % [version, _sha256]):
			DirAccess.remove_absolute(FOLDER.path_join(file))


func _become(next: State) -> void:
	state = next
	changed.emit()

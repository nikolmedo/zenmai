extends TestCase
## Which release a build is offered, and how the program is replaced on disk. Nothing here touches the network.

const X64 := "Zenmai-windows-x64.zip"
const FOLDER := "user://update_test"


func _release(tag: String, packages: Array, more := {}) -> Dictionary:
	return {"tag_name": tag, "draft": false, "prerelease": false, "assets": packages.map(func(package: String) -> Dictionary:
		return {"name": package, "state": "uploaded", "size": 5.0, "digest": "sha256:" + tag.sha256_text(),
			"browser_download_url": ReleaseFeed.DOWNLOADS + tag + "/" + package})}.merged(more, true)


func test_each_system_has_its_package() -> void:
	equal(ReleaseFeed.package_name("Windows", "x86_64"), X64)
	equal(ReleaseFeed.package_name("Windows", "arm64"), "Zenmai-windows-arm64.zip")
	equal(ReleaseFeed.package_name("macOS", "arm64"), "Zenmai-macos.zip")
	equal(ReleaseFeed.package_name("macOS", "x86_64"), "Zenmai-macos.zip")
	equal(ReleaseFeed.package_name("Android", "arm64"), "")
	var workflow := FileAccess.get_file_as_string("res://.github/workflows/release.yml")
	for package in [X64, "Zenmai-windows-arm64.zip", "Zenmai-macos.zip"]:
		check(workflow.contains("dist/" + package), "the release workflow does not build %s" % package)


func test_versions_compare_by_number() -> void:
	check(ReleaseFeed.is_newer("0.10.0", "0.9.9"), "ten comes after nine")
	check(ReleaseFeed.is_newer("v1.0.0", "0.9.9"), "the v is optional")
	check(ReleaseFeed.is_newer("0.5.0", "0.5.0-beta.1"), "a preview is updated to the final version")
	check(not ReleaseFeed.is_newer("0.5.0", "0.5.0"), "the same one is not newer")
	check(not ReleaseFeed.is_newer("0.4.9", "0.5.0"), "never backwards")
	check(not ReleaseFeed.is_newer("0.5.0", "dev"), "a local build is left alone")


func test_the_newest_release_with_the_package_wins() -> void:
	var releases := [
		_release("v0.7.0", ["Zenmai-macos.zip"]), # still uploading: the Windows build is not there yet
		_release("v0.8.0", [X64], {"prerelease": true}),
		_release("v0.9.0", [X64], {"draft": true}),
		_release("v0.5.0", [X64]),
		_release("v0.6.0", ["Zenmai-windows-arm64.zip", X64]),
	]
	var found := ReleaseFeed.newest(releases, X64, "0.4.0")
	equal(found.get("version"), "0.6.0")
	equal(found.get("url"), ReleaseFeed.DOWNLOADS + "v0.6.0/" + X64)
	equal(found.get("size"), 5)
	equal(found.get("sha256"), "v0.6.0".sha256_text())
	equal(ReleaseFeed.newest(releases, X64, "0.6.0"), {}, "up to date")
	equal(ReleaseFeed.newest([], X64, "0.4.0"), {}, "no releases")


func test_a_package_that_cannot_be_checked_is_not_offered() -> void:
	for change: Dictionary in [{"digest": null}, {"state": "starter"}, {"browser_download_url": "https://example.com/" + X64}]:
		var release := _release("v0.5.0", [X64])
		release.assets[0].merge(change, true)
		equal(ReleaseFeed.newest([release], X64, "0.4.0"), {}, str(change))


func test_the_program_is_replaced_and_the_old_one_removed() -> void:
	var installer := _installed("old")
	var package := _package("new")
	check(installer.can_replace(), "the folder can be written")
	check(installer.unpack(package), "unpacks")
	equal(FileAccess.get_file_as_string(installer.target), "old", "nothing changes until the swap")
	check(installer.swap(), "swaps")
	equal(FileAccess.get_file_as_string(installer.target), "new")
	check(installer.has_leftovers() and installer.remove_leftovers(), "cleans up")
	equal(DirAccess.get_files_at(FOLDER), PackedStringArray(["Game.exe", "package.zip"]))


func test_a_damaged_package_changes_nothing() -> void:
	var installer := _installed("old")
	var package := _package("new")
	FileAccess.open(package, FileAccess.WRITE).store_string("not a zip")
	check(not installer.unpack(package), "a broken package is refused")
	check(not installer.swap(), "nothing to swap in")
	equal(FileAccess.get_file_as_string(installer.target), "old", "the old one is back in place")


func _installed(content: String) -> UpdateInstaller:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	var path := ProjectSettings.globalize_path(FOLDER + "/Game.exe")
	FileAccess.open(path, FileAccess.WRITE).store_string(content)
	return UpdateInstaller.new(path)


func _package(content: String) -> String:
	var path := ProjectSettings.globalize_path(FOLDER + "/package.zip")
	var zip := ZIPPacker.new()
	zip.open(path)
	zip.start_file("Zenmai.exe")
	zip.write_file(content.to_utf8_buffer())
	zip.close_file()
	zip.close()
	return path

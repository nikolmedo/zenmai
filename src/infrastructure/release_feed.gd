class_name ReleaseFeed
extends RefCounted
## Reads the list of releases GitHub answers with and picks the one for this build. Nothing here touches the network.

const LIST := "https://api.github.com/repos/nikolmedo/zenmai/releases?per_page=20"
const PAGE := "https://github.com/nikolmedo/zenmai/releases/latest"
const DOWNLOADS := "https://github.com/nikolmedo/zenmai/releases/download/"


## The file that .github/workflows/release.yml attaches for a system. "" where the game does not update itself.
static func package_name(system: String, architecture: String) -> String:
	if system == "macOS":
		return "Zenmai-macos.zip" # one build for both kinds of Mac
	if system == "Windows":
		return {"x86_64": "Zenmai-windows-x64.zip", "arm64": "Zenmai-windows-arm64.zip"}.get(architecture, "")
	return ""


## [major, minor, patch, 1 if final or 0 if a preview], or [] for anything else, such as the "dev" of a local build.
static func parse_version(text: String) -> Array:
	var hit := RegEx.create_from_string("^v?(\\d+)\\.(\\d+)\\.(\\d+)(-[0-9A-Za-z.]+)?$").search(text)
	if hit == null:
		return []
	return [int(hit.get_string(1)), int(hit.get_string(2)), int(hit.get_string(3)), 1 if hit.get_string(4) == "" else 0]


static func is_newer(candidate: String, installed: String) -> bool:
	var theirs := parse_version(candidate)
	var ours := parse_version(installed)
	return not theirs.is_empty() and not ours.is_empty() and theirs > ours


## {version, url, size, sha256} of the newest final release that already has `package`, or {} if none is newer than
## `installed`. A release is published before its files are built, so the newest one may not have them yet.
static func newest(releases: Array, package: String, installed: String) -> Dictionary:
	var best := {}
	for release in releases:
		if not release is Dictionary or release.get("draft", false) or release.get("prerelease", false):
			continue
		var version := str(release.get("tag_name", "")).trim_prefix("v")
		if not is_newer(version, best.get("version", installed)):
			continue
		for asset: Dictionary in release.get("assets", []):
			var digest := str(asset.get("digest", ""))
			var url := str(asset.get("browser_download_url", ""))
			if asset.get("name") == package and asset.get("state") == "uploaded" and digest.begins_with("sha256:") and url.begins_with(DOWNLOADS):
				best = {"version": version, "url": url, "size": int(asset.get("size", 0)), "sha256": digest.trim_prefix("sha256:")}
	return best

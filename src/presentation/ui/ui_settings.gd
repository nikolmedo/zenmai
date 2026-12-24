class_name UiSettings
extends RefCounted
## Player options, stored apart from the saves. Other modules read them with value().

const PATH := "user://options.cfg"
const DEFAULTS := {"master": 80, "music": 70, "effects": 80, "fullscreen": false, "sharp": false, "camera_speed": 100, "invert_y": false, "text_speed": 1}
const BUSES := {"master": ["Master"], "music": ["Music", "Musica", "Music"], "effects": ["Effects", "Effects", "Sfx", "SFX"]}

## Most pixels the 3D world is drawn with when it favours smoothness. Lettering and menus always use every pixel.
const SMOOTH_PIXELS := 1750000.0
## Edges are smoothed with four samples up to the first count of drawn pixels, with two up to the second and
## not at all past it: the smaller the pixels, the less there is to smooth, and each sample is paid on all of them.
const SMOOTHED_PIXELS: Array[float] = [2500000.0, 4000000.0]

static var _values := {}


static func value(key: String) -> Variant:
	if _values.is_empty():
		_values = DEFAULTS.duplicate()
		var file := ConfigFile.new()
		if file.load(PATH) == OK:
			for name in DEFAULTS:
				_values[name] = file.get_value("options", name, DEFAULTS[name])
	return _values[key]


static func set_value(key: String, new_value: Variant) -> void:
	value(key)
	_values[key] = new_value
	var file := ConfigFile.new()
	for name in _values:
		file.set_value("options", name, _values[name])
	file.save(PATH)
	apply()


## Bus index for an option, or -1 when the audio module does not define it.
static func bus(key: String) -> int:
	for name in BUSES[key]:
		if AudioServer.get_bus_index(name) >= 0:
			return AudioServer.get_bus_index(name)
	return -1


static func apply() -> void:
	for key in BUSES:
		if bus(key) >= 0:
			AudioServer.set_bus_volume_linear(bus(key), value(key) / 100.0)
	fit_detail()
	if DisplayServer.get_name() == "headless" or OS.has_feature("mobile"):
		return
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if full != value("fullscreen"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if value("fullscreen") else DisplayServer.WINDOW_MODE_WINDOWED)


## Big screens would ask four times the work of a small window: the world is drawn smaller and stretched.
static func fit_detail() -> void:
	var window: Window = Engine.get_main_loop().root
	var fit := picture(float(window.size.x) * window.size.y, value("sharp"))
	window.scaling_3d_scale = fit.scale
	window.msaa_3d = fit.msaa
	window.mesh_lod_threshold = fit.step


## How a window of that many pixels draws the 3D world: its scale, the samples that smooth its edges (a
## Viewport.MSAA) and the size of a step between levels of detail, in pixels. A step that shows as one pixel
## on the smooth picture is the same size on the screen as `step` pixels of a denser one.
static func picture(pixels: float, sharp: bool) -> Dictionary:
	var scale := 1.0 if sharp else clampf(sqrt(SMOOTH_PIXELS / maxf(pixels, 1.0)), 0.4, 1.0)
	var drawn := pixels * scale * scale
	return {
		"scale": scale,
		"msaa": Viewport.MSAA_4X if drawn <= SMOOTHED_PIXELS[0] else Viewport.MSAA_2X if drawn <= SMOOTHED_PIXELS[1] else Viewport.MSAA_DISABLED,
		"step": maxf(1.0, sqrt(drawn / SMOOTH_PIXELS)),
	}

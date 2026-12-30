extends Node
## Autoload. Effects, 3D spatialized one-shots, ambience loops and stereo themes;
## the files are synthesized by tools/make_audio.py.

const SOUNDS: Array[String] = [
	"move", "accept", "cancel", "buy", "equip", "repair", "hit", "heavy_hit", "miss",
	"break", "wind", "guard", "skill", "victory", "defeat", "level_up", "step", "talk",
	"slash", "shot", "spark",
	"bike_bell", "pigeon_coo", "pigeon_flap", "gull", "bell_tide", "crowd_cheer",
]
const AMBIENCES: Array[String] = [
	"sea", "canal", "park", "plaza", "shrine", "bike_roll", "train", "gondola", "sweeper",
]
const THEMES: Array[String] = ["title", "city", "battle", "boss", "final", "ending"]
const MUSIC_BUS := "Musica"
const EFFECTS_BUS := "Effects"
const AMBIENCE_BUS := "Ambience"
const VOICES := 12
const VOICES_3D := 16
const SILENCE := -60.0
## Target dB per theme so town music sits warmly behind environmental audio while battles shine.
const THEME_DB := {"title": -2.0, "city": -4.5, "battle": -1.5, "boss": -1.5, "final": -1.0, "ending": -2.0}
## Random pitch spread; melodic cues stay in tune.
const WOBBLE := {
	"hit": 0.10, "heavy_hit": 0.07, "miss": 0.10, "break": 0.08, "step": 0.14, "talk": 0.14,
	"slash": 0.09, "shot": 0.09, "spark": 0.10, "move": 0.03,
	"bike_bell": 0.04, "pigeon_coo": 0.12, "pigeon_flap": 0.10, "gull": 0.14, "crowd_cheer": 0.06,
}

var theme := ""
var _sounds := {}
var _ambiences := {}
var _themes := {}
var _voices: Array[AudioStreamPlayer] = []
var _voices_3d: Array[AudioStreamPlayer3D] = []
var _decks: Array[AudioStreamPlayer] = []
var _deck := 0
var _next_voice := 0
var _next_voice_3d := 0
var _fade: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in [MUSIC_BUS, EFFECTS_BUS]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	if AudioServer.get_bus_index(AMBIENCE_BUS) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, AMBIENCE_BUS)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, EFFECTS_BUS)
	for sound in SOUNDS:
		_sounds[sound] = _load("sfx_" + sound)
	for i in VOICES:
		_voices.append(_player(EFFECTS_BUS))
	for i in VOICES_3D:
		_voices_3d.append(_player_3d(AMBIENCE_BUS))
	for i in 2:
		_decks.append(_player(MUSIC_BUS))
	set_music_volume(0.7)
	set_effects_volume(0.9)


func play(sound: String) -> void:
	var stream: AudioStream = _sounds.get(sound)
	if stream == null:
		return
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	var wobble: float = WOBBLE.get(sound, 0.0)
	voice.stream = stream
	voice.pitch_scale = randf_range(1.0 - wobble, 1.0 + wobble)
	voice.play()


## Plays a localized 3D one-shot at `at`. Skips silently when outside `max_distance` of the active camera.
func play_at(sound: String, at: Vector3, max_distance := 26.0, unit_size := 4.5, volume_db := 0.0) -> void:
	var stream: AudioStream = _sounds.get(sound)
	if stream == null:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var dist := camera.global_position.distance_to(at)
	if dist >= max_distance:
		return
	var voice := _voices_3d[_next_voice_3d]
	_next_voice_3d = (_next_voice_3d + 1) % VOICES_3D
	var wobble: float = WOBBLE.get(sound, 0.0)
	# Smooth edge roll-off near max_distance so distant sounds never pop in or out abruptly.
	var edge := 1.0 - smoothstep(max_distance * 0.65, max_distance, dist)
	voice.global_position = at
	voice.stream = stream
	voice.unit_size = unit_size
	voice.max_distance = max_distance
	voice.volume_db = volume_db + linear_to_db(maxf(edge, 0.001))
	voice.pitch_scale = randf_range(1.0 - wobble, 1.0 + wobble)
	voice.play()


## Returns a looping ambience stream (cached).
func ambience_stream(id: String) -> AudioStream:
	if not _ambiences.has(id):
		var stream := _load("amb_" + id) as AudioStreamWAV
		if stream:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		_ambiences[id] = stream
	return _ambiences[id]


## Creates a pre-configured 3D looping player for environmental audio with natural distance filtering.
func make_loop_3d(id: String, max_distance := 30.0, unit_size := 5.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = AMBIENCE_BUS
	p.stream = ambience_stream(id)
	p.unit_size = unit_size
	p.max_distance = max_distance
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.attenuation_filter_cutoff_hz = 3600.0
	p.attenuation_filter_db = -18.0
	p.volume_db = SILENCE
	return p


## Crossfades to a theme; asking for the current one changes nothing. "" fades to silence.
func music(next: String, seconds := 1.1) -> void:
	if next == theme:
		return
	theme = next
	var old := _decks[_deck]
	_deck = 1 - _deck
	var deck := _decks[_deck]
	if _fade:
		_fade.kill()
	_fade = create_tween().set_parallel()
	_fade.tween_property(old, "volume_db", SILENCE, seconds).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	deck.stop()
	if next in THEMES:
		deck.stream = _theme(next)
		deck.volume_db = SILENCE
		deck.play()
		var target_db: float = THEME_DB.get(next, -2.0)
		_fade.tween_property(deck, "volume_db", target_db, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	_fade.chain().tween_callback(old.stop)


## Volumes go from 0 to 1.
func set_music_volume(value: float) -> void:
	_set_volume(MUSIC_BUS, value)


func set_effects_volume(value: float) -> void:
	_set_volume(EFFECTS_BUS, value)


func _set_volume(bus: String, value: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(index, linear_to_db(clampf(value, 0.0001, 1.0)))
	AudioServer.set_bus_mute(index, value <= 0.001)


func _player(bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player


func _player_3d(bus: String) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.bus = bus
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	player.attenuation_filter_cutoff_hz = 4000.0
	player.attenuation_filter_db = -18.0
	add_child(player)
	return player


func _load(file: String) -> AudioStream:
	var path := "res://assets/audio/%s.wav" % file
	return load(path) if ResourceLoader.exists(path) else null


func _theme(id: String) -> AudioStream:
	if not _themes.has(id):
		var stream := _load("music_" + id) as AudioStreamWAV
		if stream:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		_themes[id] = stream
	return _themes[id]

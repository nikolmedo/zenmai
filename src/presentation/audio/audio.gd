extends Node
## Autoload. Effects and looping themes; the files are synthesised by tools/make_audio.py.

const SOUNDS: Array[String] = ["move", "accept", "cancel", "buy", "equip", "repair", "hit", "heavy_hit", "miss",
	"break", "wind", "guard", "skill", "victory", "defeat", "level_up", "step", "talk", "slash", "shot", "spark"]
const THEMES: Array[String] = ["title", "city", "battle", "boss", "final", "ending"]
const MUSIC_BUS := "Musica"
const EFFECTS_BUS := "Effects"
const VOICES := 12
const SILENCE := -60.0
## Random pitch spread; melodic cues stay in tune.
const WOBBLE := {"hit": 0.12, "heavy_hit": 0.08, "miss": 0.12, "break": 0.08, "step": 0.15, "talk": 0.18,
	"slash": 0.1, "shot": 0.1, "spark": 0.12, "move": 0.03}

var theme := ""
var _sounds := {}
var _themes := {}
var _voices: Array[AudioStreamPlayer] = []
var _decks: Array[AudioStreamPlayer] = []
var _deck := 0
var _next_voice := 0
var _fade: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in [MUSIC_BUS, EFFECTS_BUS]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	for sound in SOUNDS:
		_sounds[sound] = _load("sfx_" + sound)
	for i in VOICES:
		_voices.append(_player(EFFECTS_BUS))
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


## Crossfades to a theme; asking for the current one changes nothing. "" fades to silence.
func music(next: String, seconds := 0.9) -> void:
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
		_fade.tween_property(deck, "volume_db", 0.0, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	_fade.chain().tween_callback(old.stop)


## Volumes go from 0 to 1.
func set_music_volume(value: float) -> void:
	_set_volume(MUSIC_BUS, value)


func set_effects_volume(value: float) -> void:
	_set_volume(EFFECTS_BUS, value)


func music_volume() -> float:
	return db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(MUSIC_BUS)))


func effects_volume() -> float:
	return db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(EFFECTS_BUS)))


func _set_volume(bus: String, value: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(index, linear_to_db(clampf(value, 0.0001, 1.0)))
	AudioServer.set_bus_mute(index, value <= 0.001)


func _player(bus: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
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

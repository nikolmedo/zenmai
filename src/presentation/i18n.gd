class_name I18n
extends RefCounted
## English is the source language: the English text is the key. Spanish lives in data/i18n/es_*.json.

const LANGUAGES := {"en": "English", "es": "Español"}
const FOLDER := "res://data/i18n"
const SETTINGS := "user://language.cfg"

static var _ready_to_use := false


static func setup() -> void:
	if not _ready_to_use:
		_ready_to_use = true
		var spanish := Translation.new()
		spanish.locale = "es"
		var english := Translation.new() # the source text itself; without it the engine falls back to Spanish
		english.locale = "en"
		var messages := spanish_messages()
		for key in messages:
			spanish.add_message(key, messages[key])
			english.add_message(key, key)
		TranslationServer.add_translation(spanish)
		TranslationServer.add_translation(english)
	var config := ConfigFile.new()
	config.load(SETTINGS)
	TranslationServer.set_locale(config.get_value("game", "language", "es" if OS.get_locale_language() == "es" else "en"))


static func spanish_messages() -> Dictionary:
	var all := {}
	for file in DirAccess.get_files_at(FOLDER):
		if file.begins_with("es_") and file.ends_with(".json"):
			var part: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "/" + file))
			assert(part is Dictionary, "Invalid translation: " + file)
			all.merge(part)
	return all


static func language() -> String:
	return "es" if TranslationServer.get_locale().begins_with("es") else "en"


## Applies at once: controls refresh through NOTIFICATION_TRANSLATION_CHANGED.
static func set_language(code: String) -> void:
	assert(LANGUAGES.has(code))
	TranslationServer.set_locale(code)
	var config := ConfigFile.new()
	config.set_value("game", "language", code)
	config.save(SETTINGS)


## Translates from static code, or text built by the domain such as "Vector 2".
static func text(source: String) -> String:
	if source == "":
		return ""
	var whole := String(TranslationServer.translate(source))
	if whole != source:
		return whole
	var cut := source.rfind(" ")
	if cut > 0 and source.substr(cut + 1).is_valid_int():
		return "%s %s" % [text(source.left(cut)), source.substr(cut + 1)]
	return source

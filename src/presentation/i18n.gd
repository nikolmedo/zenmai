class_name I18n
extends RefCounted
## Spanish is the source language: the Spanish text is the key. English lives in data/i18n/en_*.json.

const LANGUAGES := {"es": "Español", "en": "English"}
const FOLDER := "res://data/i18n"
const SETTINGS := "user://language.cfg"

static var _ready_to_use := false


static func setup() -> void:
	if not _ready_to_use:
		_ready_to_use = true
		var english := Translation.new()
		english.locale = "en"
		var messages := english_messages()
		for key in messages:
			english.add_message(key, messages[key])
		TranslationServer.add_translation(english)
	var config := ConfigFile.new()
	config.load(SETTINGS)
	TranslationServer.set_locale(config.get_value("game", "language", "es" if OS.get_locale_language() == "es" else "en"))


static func english_messages() -> Dictionary:
	var all := {}
	for file in DirAccess.get_files_at(FOLDER):
		if file.begins_with("en_") and file.ends_with(".json"):
			var part: Variant = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "/" + file))
			assert(part is Dictionary, "Traducción inválida: " + file)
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

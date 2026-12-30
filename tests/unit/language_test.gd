extends TestCase
## Every visible text must exist in both languages with the same placeholders.

const KEYS := ["name", "family_name", "desc", "temper", "title", "intro", "defeat", "victory", "rematch", "objective", "pickup", "page", "prompt", "say"]
const SCENES := ["lines", "waiting", "hurry"] ## lists of [speaker, text] with an optional quest id after them


func _collect(value: Variant, found: Dictionary) -> void:
	if value is Dictionary:
		for key in value:
			if key in KEYS and value[key] is String:
				found[value[key]] = true
			elif key in SCENES:
				for line in value[key]:
					for text in (line.slice(0, 2) if line is Array else [line]):
						found[text] = true
			else:
				_collect(value[key], found)
	elif value is Array:
		for item in value:
			_collect(item, found)


func test_content_is_translated() -> void:
	var spanish := I18n.spanish_messages()
	var found := {}
	for table in [catalog.parts, catalog.kokoros, catalog.clothes, catalog.gadgets, catalog.rivals, catalog.allies, catalog.quests, Cast.HOSTS, _neighbors(),
			Tides.FISH, Tides.SPOTS, TownLife.SUBJECTS, TownLife.RIDDLES, Chronicle.ENTRIES, Chronicle.HINTS]:
		_collect(table, found)
	for phase: String in Tides.PHASE_NAMES:
		found[Tides.PHASE_NAMES[phase]] = true
	for text in found:
		check(text == "" or spanish.has(text), "no Spanish: %s" % text)


func _neighbors() -> Array:
	return Cast.NEIGHBORS.map(func(row): return {"name": row[1], "lines": row[4]})


func test_code_strings_are_translated() -> void:
	var spanish := I18n.spanish_messages()
	var pattern := RegEx.create_from_string("(?:\\btr|I18n\\.text|UiTheme\\.t)\\(\"((?:[^\"\\\\]|\\\\.)+)\"\\)")
	var files := _scripts("res://src")
	for file in files:
		for hit in pattern.search_all(FileAccess.get_file_as_string(file)):
			var text := hit.get_string(1).c_unescape()
			check(spanish.has(text), "%s has no Spanish: %s" % [file.get_file(), text])
	check(files.size() > 10, "found no scripts")


## Screens hand their words to widgets that translate them, with no `tr` to find them by: there,
## and in what is played around the tides, every literal that reads as a sentence is looked up.
func test_words_handed_to_widgets_are_translated() -> void:
	var spanish := I18n.spanish_messages()
	var pattern := RegEx.create_from_string("\"([A-Z«](?:[^\"\\\\\n]|\\\\.){2,})\"")
	var files := ["ui/discoveries.gd", "explore/pastimes.gd", "explore/camera_lens.gd", "explore/reel_line.gd", "explore/peddler.gd",
		"ui/creation_screen.gd", "ui/clinic_screen.gd", "ui/hud.gd", "ui/map_screen.gd", "ui/pause_screen.gd", "ui/prize_screen.gd",
		"ui/results_screen.gd", "ui/ui_update_note.gd"]
	var seen := 0
	for file: String in files:
		for hit in pattern.search_all(FileAccess.get_file_as_string("res://src/presentation/" + file)):
			var text := hit.get_string(1).c_unescape()
			if text.contains("res://") or text == text.to_upper() or text in CreationScreen.NAMES:
				continue
			seen += 1
			check(spanish.has(text), "%s has no Spanish: %s" % [file.get_file(), text])
	check(seen > 60, "found only %d sentences" % seen)


func test_placeholders_match() -> void:
	var pattern := RegEx.create_from_string("%[ds]|%\\.\\d+f|\\{\\w+\\}")
	var spanish := I18n.spanish_messages()
	for text in spanish:
		var source := pattern.search_all(text).map(func(m): return m.get_string())
		var target := pattern.search_all(spanish[text]).map(func(m): return m.get_string())
		equal(target, source, text)


func test_switching_language() -> void:
	I18n.setup()
	TranslationServer.set_locale("en")
	equal(I18n.text("Colossus 2"), "Colossus 2")
	TranslationServer.set_locale("es")
	equal(I18n.text("Colossus 2"), "Coloso 2")
	equal(I18n.text("What Beats at Pier 7"), "Lo que late en el Muelle 7")


func _scripts(folder: String) -> Array[String]:
	var list: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			list.append(folder + "/" + file)
	for child in DirAccess.get_directories_at(folder):
		list.append_array(_scripts(folder + "/" + child))
	return list

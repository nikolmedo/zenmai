extends TestCase
## What the screens say about duel feats, defeats and Aya's notebook.

const SAVES := "user://test_saves_feats"
const FEATS := [{"kind": "breaks", "value": 1}, {"kind": "breaks", "value": 3}, {"kind": "intact"}, {"kind": "turns", "value": 7}, {"kind": "team"}, {"kind": "gentle"}]
const TIPS := [{"kind": "repair"}, {"kind": "element", "element": "strike", "family": "Kamado"}, {"kind": "level", "level": 9}, {"kind": "aim"}, {}]


func _start() -> GameSession:
	TranslationServer.set_locale("en")
	Game.catalog = catalog
	Game.saves = SaveRepository.new(SAVES)
	Game.session = session("tsubame", "ember")
	return Game.session


func _words(node: Node) -> String:
	var all := ""
	for child in node.get_children():
		if child is Label or child is RichTextLabel:
			all += child.text + "\n"
		all += _words(child)
	return all


func test_feats_and_tips_have_their_own_words_in_both_languages() -> void:
	_start()
	I18n.setup()
	var seen := {}
	for language in I18n.LANGUAGES:
		TranslationServer.set_locale(language)
		for text: String in FEATS.map(BattleUi.challenge_text) + TIPS.map(ResultsScreen.tip_text):
			check(text != "" and not seen.has(text) and not "%" in text, "%s: %s" % [language, text])
			seen[text] = true
	TranslationServer.set_locale("en")
	equal(BattleUi.challenge_text({}), "")


func test_results_show_what_the_duel_earned_and_what_to_try() -> void:
	_start()
	var results := ResultsScreen.new()
	results.open({"won": true, "xp": 100, "ryo": 50, "parts": [], "kokoros": [], "levels": {}, "first": true, "tip": {},
		"challenge": {"kind": "intact", "met": false}})
	var words := _words(results)
	check("First win over this rival" in words and "+50 %" in words, "first win is not shown")
	check("Challenge: win without losing a part" in words and "+30 %" not in words, "a feat that was missed pays nothing")
	results.open({"won": false, "xp": 10, "ryo": 0, "parts": [], "kokoros": [], "levels": {}, "first": false, "tip": {"kind": "level", "level": 9}})
	check("level 9" in _words(results), "a defeat does not say what to try")
	results.free()


func test_journal_keeps_progress_feats_and_ayas_pages() -> void:
	var game := _start()
	game.state.quests["missing_photo"] = {"step": 2, "done": false}
	game.state.quests["first_beat"] = {"step": 2, "done": true}
	var journal := JournalScreen.new()
	journal.prepare()
	var seen := {}
	for tab in 2:
		journal.tabs.select(tab)
		for entry: Dictionary in journal._items():
			journal._show_entry(entry)
			seen[entry.key] = _words(journal.detail)
	check("Progress: 0 of 1" in seen.get("missing_photo", ""), "duels owed are not counted: %s" % [seen.keys()])
	check("Aya's page" in seen.get("first_beat", ""), "a finished story does not show its page")
	journal.free()


func test_ayas_pages_are_read_in_pieces_that_fit_the_box() -> void:
	I18n.setup()
	for language in I18n.LANGUAGES:
		TranslationServer.set_locale(language)
		for id: String in catalog.quests:
			var page: String = I18n.text(catalog.quests[id].get("page", ""))
			var read := ExploreScene.pieces(page)
			equal(" ".join(read), page, "%s loses words" % id)
			check(read.all(func(piece: String) -> bool: return piece.length() <= 140), "%s (%s): a piece is too long for the box" % [id, language])
	TranslationServer.set_locale("en")


func test_story_lines_fit_the_dialogue_box() -> void:
	I18n.setup()
	TranslationServer.set_locale("es")
	for id: String in catalog.quests:
		for step: Dictionary in catalog.quests[id].steps:
			check(I18n.text(step.objective).length() <= 64, "%s: the HUD has no room for «%s»" % [id, I18n.text(step.objective)])
			for scene in ["lines", "waiting", "hurry"]:
				for line: Array in step.get(scene, []):
					check(maxi(line[1].length(), I18n.text(line[1]).length()) <= 140, "%s: too long to read in one box: %s" % [id, line[1]])
	TranslationServer.set_locale("en")
